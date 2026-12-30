import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "build/ci"))
from reviewed_workflow_contract import admit, check_workflow, TARGET, publish_reviewed, URL


class WorkflowContractTest(unittest.TestCase):
    def test_permissions_are_checked(self):
        valid = dict(on={"push": {"branches": [TARGET.removeprefix("refs/heads/")]}},
                     permissions={"contents": "read"},
                     jobs={"verify": {"runs-on": "ubuntu-24.04",
                                      "steps": [{"uses": "actions/checkout@" + "1"*40}]}})
        serialize = lambda value: json.dumps(value).encode()
        check_workflow(serialize(valid))
        cases = [
            {"on": "push"},
            {"on": {"push": {"branches": ["**"]}}},
            {"on": {"pull_request_target": {"branches": ["feature/experimental-media-engine"]}}},
            {"permissions": {"contents": "write"}},
            {"jobs": {"verify": {"runs-on": "self-hosted", "steps": []}}},
            {"jobs": {"verify": {"runs-on": "${{ inputs.runner }}", "steps": []}}},
            {"jobs": {"verify": {"runs-on": "ubuntu-24.04", "steps": [{"uses": "actions/checkout@v4"}]}}},
            {"jobs": {"verify": {"uses": "other/project/.github/workflows/check.yml@" + "1"*40}}},
            {"jobs": {"verify": {"runs-on": "ubuntu-24.04", "environment": "production", "steps": []}}},
        ]
        for patch in cases:
            with self.subTest(patch=patch), self.assertRaises(ValueError):
                check_workflow(serialize({**valid, **patch}))
        for raw in (b"on: push", serialize(valid).replace(b'"permissions":', b'"permissions": {}, "permissions":')):
            with self.assertRaises(ValueError):
                check_workflow(raw)

    @unittest.skipUnless(sys.platform.startswith("linux"), "Linux protected publisher only; NOT_RUN")
    def test_pinned_bundle_admission(self):
        with TemporaryDirectory() as temp:
            p = Path(temp)
            repo = p / "trusted"
            repo.mkdir()
            def git(*args):
                return subprocess.check_output(["git", "-C", str(repo), *args]).decode().strip()
            git("init", "-q")
            git("config", "user.email", "46802445+NestorMonroy@users.noreply.github.com")
            git("config", "user.name", "Nestor Monroy")
            git("commit", "--allow-empty", "-qm", "Anchor")
            anchor = git("rev-parse", "HEAD")
            git("checkout", "-qb", TARGET.removeprefix("refs/heads/"))
            file = ".github/workflows/reviewed-candidate-check.yml"
            path = repo / file
            path.parent.mkdir(parents=True)
            content = json.dumps(dict(on={"push": {"branches": [TARGET.removeprefix("refs/heads/")]}},
                permissions={}, jobs={"verify": {"runs-on": "ubuntu-24.04", "steps": []}})).encode()
            path.write_bytes(content)
            git("add", file)
            subprocess.run(["git", "-C", str(repo), "commit", "-qm", "Review fixture workflow",
                            "-m", "Exercise the reviewed public admission."], check=True,
                           env={**__import__("os").environ, "GIT_COMMITTER_NAME": "jcg-admin",
                                "GIT_COMMITTER_EMAIL": "169318663+jcg-admin@users.noreply.github.com"})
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
            class Transport:
                def __init__(self, drift=False, already=False):
                    self.drift = drift
                    self.target = head if already else None
                    self.pushes = []
                    self.anchor = anchor
                def __call__(self, cwd, args):
                    self.assert_path = cwd
                    if "ls-remote" in args:
                        result = f"{self.anchor}\trefs/heads/feature/experimental-media-engine\n"
                        if self.target is not None:
                            result += f"{self.target}\t{TARGET}\n"
                        return result.encode()
                    assert args[-2] == URL and args[-1] == head + ":" + TARGET
                    self.pushes.append("--dry-run" in args)
                    if "--dry-run" in args:
                        if self.drift:
                            self.anchor = head
                    else:
                        self.target = head
                    return b""
            for drift, already, expected in ((False, False, [True, False]),
                                                (False, True, []), (True, False, [True])):
                transport = Transport(drift, already)
                def callback(path, receipt):
                    publish_reviewed(path, receipt, transport)
                if drift:
                    with self.assertRaises(ValueError):
                        run(publisher=callback)
                else:
                    run(publisher=callback)
                self.assertEqual(transport.pushes, expected)
                self.assertFalse(transport.assert_path.exists())
            original = json.loads(manifest.read_text())
            self.assertEqual(git("for-each-ref", "refs/xpr/"), "")
            for change, pattern in (
                ({"sha256": "0" * 64}, "blob audit differs"),
                ({"path": ".github/workflows/workflow-publication.yml"}, "Unapproved"),
                ({"path": "build/ci/reviewed_workflow_contract.py"}, "Unapproved"),
            ):
                changed = json.loads(json.dumps(original))
                changed["commits"][0]["changes"][0].update(change)
                manifest.write_text(json.dumps(changed))
                with self.subTest(change=change), self.assertRaisesRegex(ValueError, pattern):
                    run(pin=sha(manifest.read_bytes()), allowed_paths={file, change.get("path", file)})
            manifest.write_text(json.dumps(original))
            subprocess.run(
                ["git", "-C", str(repo), "commit", "--amend", "--reset-author", "-qm",
                 "Wrong fixture author", "-m", "Exercise a rejected identity."],
                check=True, env={**os.environ, "GIT_AUTHOR_NAME": "Wrong Fixture",
                                 "GIT_AUTHOR_EMAIL": "fixture@example.invalid",
                                 "GIT_COMMITTER_NAME": "jcg-admin",
                                 "GIT_COMMITTER_EMAIL": "169318663+jcg-admin@users.noreply.github.com"})
            self.assertEqual(git("show", "-s", "--format=%ae", "HEAD"), "fixture@example.invalid")
            wrong = git("rev-parse", "HEAD")
            bundle.unlink()
            git("bundle", "create", str(bundle), TARGET, "^" + anchor)
            changed = json.loads(json.dumps(original))
            changed["head"] = changed["commits"][0]["oid"] = wrong
            changed["bundle_sha256"] = sha(bundle.read_bytes())
            manifest.write_text(json.dumps(changed))
            with self.assertRaisesRegex(ValueError, "Git Gate"):
                run(pin=sha(manifest.read_bytes()))
            bundle.write_bytes(bundle.read_bytes()+b"changed")
            with self.assertRaises(ValueError):
                run()
