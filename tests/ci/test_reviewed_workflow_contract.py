import hashlib
import json
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "build/ci"))
from reviewed_workflow_contract import admit, check_workflow, TARGET


class WorkflowContractTest(unittest.TestCase):
    def test_permissions_are_checked(self):
        valid = b"on: push\npermissions: {contents: read}\njobs: {verify: {runs-on: ubuntu-latest, steps: []}}\n"
        check_workflow(valid)
        for raw in (valid.replace(b"contents: read", b"contents: write"),
                    valid.replace(b"on: push", b"on: pull_request_target"),
                    valid.replace(b"jobs:", b"permissions: {}\njobs:")):
            with self.assertRaises(ValueError):
                check_workflow(raw)

    def test_pinned_bundle_admission(self):
        with TemporaryDirectory() as temp:
            p = Path(temp)
            repo = p / "trusted"
            repo.mkdir()
            def git(*args):
                return subprocess.check_output(["git", "-C", str(repo), *args]).decode().strip()
            git("init", "-q")
            git("config", "user.email", "fixture@example.invalid")
            git("config", "user.name", "Fixture")
            git("commit", "--allow-empty", "-qm", "Anchor")
            anchor = git("rev-parse", "HEAD")
            git("checkout", "-qb", TARGET.removeprefix("refs/heads/"))
            file = ".github/workflows/reviewed-candidate-check.yml"
            path = repo / file
            path.parent.mkdir(parents=True)
            content = b"on: push\npermissions: {}\njobs: {verify: {runs-on: ubuntu-latest, steps: []}}\n"
            path.write_bytes(content)
            git("add", file)
            git("commit", "-qm", "Review fixture workflow")
            head = git("rev-parse", "HEAD")
            bundle = p / "incoming.bundle"
            git("bundle", "create", str(bundle), TARGET, "^" + anchor)
            sha = lambda data: hashlib.sha256(data).hexdigest()
            manifest = p / "approved.json"
            manifest.write_text(json.dumps(dict(version=1, base=anchor, head=head,
                source_ref=TARGET, target_ref=TARGET, bundle_sha256=sha(bundle.read_bytes()),
                commits=[dict(oid=head, parent=anchor, changes=[dict(path=file, status="A",
                    old="0"*40, new=git("rev-parse", f"HEAD:{file}"), mode="100644",
                    sha256=sha(content), size=len(content))])])))
            pin = sha(manifest.read_bytes())
            def run(**overrides):
                return admit(repo, manifest, bundle, **({"pin": pin, "anchor": anchor,
                    "allowed_paths": {file}, "observed_target": None} | overrides))
            self.assertEqual(run()["action"], "would_publish")
            self.assertEqual(run(observed_target=head)["action"], "already_present")
            for overrides in ({"pin": "0"*64}, {"anchor": head},
                              {"allowed_paths": set()}, {"observed_target": anchor}):
                with self.subTest(overrides=overrides), self.assertRaises(ValueError):
                    run(**overrides)
            bundle.write_bytes(bundle.read_bytes()+b"changed")
            with self.assertRaises(ValueError):
                run()
