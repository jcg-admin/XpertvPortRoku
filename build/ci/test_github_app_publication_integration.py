"""Reproduce el carril completo con un portador Git sintético y sin red."""
import os
import sys
import subprocess
import json
import hashlib
import io
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from contextlib import contextmanager, redirect_stdout
from unittest.mock import patch
from reviewed_workflow_contract import GIT_ENV
import github_app_publication_entry as entry
import github_app_publication as orchestration
import reviewed_workflow_contract as contract

def sha(raw): return hashlib.sha256(raw).hexdigest()
def g(repo,*args, data=None):
    return subprocess.check_output(["git","-C",str(repo),*args],input=data,stderr=subprocess.DEVNULL,
        env=dict(GIT_ENV, GIT_AUTHOR_NAME="Nestor Monroy",
                 GIT_AUTHOR_EMAIL="46802445+NestorMonroy@users.noreply.github.com",
                 GIT_COMMITTER_NAME="jcg-admin", GIT_COMMITTER_EMAIL="169318663+jcg-admin@users.noreply.github.com")).decode().strip()

@unittest.skipUnless(sys.platform.startswith("linux"), "Linux protected publisher only")
class FullPublicationTest(unittest.TestCase):
    def test_local_carrier_admission_publish_and_retry(self):
        with TemporaryDirectory() as temp:
            p=Path(temp); author=p/"author"; author.mkdir()
            g(author,"init","-q")
            g(author,"config","user.name","Nestor Monroy")
            g(author,"config","user.email","46802445+NestorMonroy@users.noreply.github.com")
            g(author,"commit","--allow-empty","-qm","Create anchor","-m","Local synthetic input.")
            anchor=g(author,"rev-parse","HEAD")
            g(author,"branch",entry.ANCHOR_REF.removeprefix("refs/heads/"))
            g(author,"checkout","-qb",contract.TARGET.removeprefix("refs/heads/"))
            path=".github/workflows/reviewed-candidate-fixture.yml"
            workflow=author/path; workflow.parent.mkdir(parents=True)
            raw=json.dumps({"on":{"push":{"branches":[contract.TARGET.removeprefix("refs/heads/")]}},"permissions":{},"jobs":{"verify":{"runs-on":"ubuntu-24.04","steps":[]}}}).encode()
            workflow.write_bytes(raw)
            g(author,"add",path); g(author,"commit","-qm","Add synthetic workflow","-m","Exercise reviewed admission.")
            head=g(author,"rev-parse","HEAD")
            bundle=p/"reviewed-workflow.bundle"
            g(author,"bundle","create",str(bundle),contract.TARGET,"^"+anchor)
            manifest=p/"reviewed-workflow.json"
            manifest.write_text(json.dumps(dict(version=1,base=anchor,head=head,source_ref=contract.TARGET,target_ref=contract.TARGET,bundle_sha256=sha(bundle.read_bytes()),commits=[dict(oid=head,parent=anchor,changes=[dict(path=path,status="A",old="0"*40,new=g(author,"rev-parse","HEAD:"+path),mode="100644",size=len(raw),sha256=sha(raw))])])))
            carrier_ref="refs/heads/intake/dot/reviewed-workflow-carrier-fixture"
            carrier_repo=p/"carrier"; carrier_repo.mkdir(); g(carrier_repo,"init","-q")
            g(carrier_repo,"config","user.name","Fixture"); g(carrier_repo,"config","user.email","fixture@example.invalid")
            for member in (bundle,manifest): (carrier_repo/member.name).write_bytes(member.read_bytes())
            g(carrier_repo,"add",".");g(carrier_repo,"commit","-qm","Carry local fixture"); carrier=g(carrier_repo,"rev-parse","HEAD")
            g(carrier_repo,"branch",carrier_ref.removeprefix("refs/heads/"))
            controller=p/"controller"; controller.mkdir()
            g(controller,"init","-q"); g(controller,"commit","--allow-empty","-qm","Create controller")
            pin=g(controller,"rev-parse","HEAD")
            env=dict(GITHUB_REPOSITORY=orchestration.REPOSITORY,GITHUB_REF=orchestration.CONTROLLER_REF,GITHUB_EVENT_NAME="push",GITHUB_SHA=pin,XPR_WORKFLOW_PUBLISHER_SHA=pin,
                     XPR_REVIEWED_WORKFLOW_CARRIER_REF=carrier_ref,XPR_REVIEWED_WORKFLOW_CARRIER_SHA=carrier,XPR_REVIEWED_WORKFLOW_ANCHOR=anchor,
                     XPR_REVIEWED_WORKFLOW_MANIFEST_SHA=sha(manifest.read_bytes()),XPR_REVIEWED_WORKFLOW_PATH=path)
            original=entry.git; remote_target=None; events=[]
            def fake_git(repo,*args):
                if args[0]=="ls-remote":
                    assert entry.URL in args
                    lines=f"{carrier}\t{carrier_ref}\n{anchor}\t{entry.ANCHOR_REF}\n"
                    if remote_target: lines+=f"{remote_target}\t{entry.TARGET}\n"
                    return lines.encode()
                if args[0]=="fetch":
                    assert args[2]==entry.URL
                    local=carrier_repo if args[3]==carrier_ref else author
                    return subprocess.check_output(["git","-C",str(repo),"fetch","--no-tags",str(local),args[3]],stderr=subprocess.DEVNULL,env=dict(GIT_ENV, GIT_ALLOW_PROTOCOL="file"))
                return original(repo,*args)
            @contextmanager
            def broker(*args):
                assert orchestration.PRIVATE_KEY not in os.environ
                events.append("mint")
                try: yield "synthetic_token"
                finally: events.append("revoke")
            @contextmanager
            def transport(token, expected):
                assert token=="synthetic_token" and expected==head
                def invoke(cwd,args):
                    nonlocal remote_target
                    assert entry.URL in args
                    if "ls-remote" in args:
                        lines=f"{anchor}\t{entry.ANCHOR_REF}\n"
                        if remote_target: lines+=f"{remote_target}\t{entry.TARGET}\n"
                        return lines.encode()
                    assert args[-1]==head+":"+entry.TARGET
                    if "--dry-run" in args: events.append("dry-run")
                    else: events.append("push-stub"); remote_target=head
                    return b""
                yield invoke
            def execute(phase):
                output = io.StringIO()
                previous_umask = os.umask(0o077)
                try:
                    with patch("trusted_workflow_transport.trusted_git_transport", transport), \
                            patch.object(sys, "argv", ["github_app_publication_entry.py", phase]), \
                            redirect_stdout(output):
                        entry.main()
                finally:
                    os.umask(previous_umask)
                return output.getvalue().strip()

            def populate():
                os.environ.update({orchestration.PRIVATE_KEY:"synthetic_key",orchestration.CLIENT:"Iv1.fixture",orchestration.INSTALLATION:"14",orchestration.EXPECTED:receipt})
            original_cwd = Path.cwd()
            self.addCleanup(os.chdir, original_cwd)
            os.chdir(controller)
            with patch.dict(os.environ,env,clear=True), patch.object(entry,"CONTROLLER_ROOT",controller), patch.object(entry,"git",fake_git), patch.object(orchestration,"installation_token",broker):
                receipt = execute("verify")
                populate()
                self.assertEqual(execute("stage"), receipt)
                self.assertEqual(events, ["mint", "dry-run", "push-stub", "revoke"])
                populate(); events.clear()
                self.assertEqual(execute("stage"), receipt)
                self.assertEqual(events, [])
            os.chdir(original_cwd)

class WorkflowTemplateTest(unittest.TestCase):
    def test_template_protects_credential_boundary(self):
        template = Path(__file__).with_name("github_app_publication.template.yml").read_text()
        verify, stage = template.split("\n  stage:\n")
        self.assertNotIn("secrets.", verify)
        self.assertNotIn("XPR_WORKFLOW_APP_PRIVATE_KEY", verify)
        self.assertIn("environment: workflow-publication", stage)
        self.assertEqual(template.count("if: github.repository =="), 2)
        self.assertEqual(template.count("persist-credentials: false"), 2)
        self.assertEqual(template.count("python3 -I -B build/ci/github_app_publication_entry.py"), 2)
        self.assertNotIn("shell: bash", template)
        self.assertLess(verify.index("Check external controller pin"), verify.index("actions/checkout@"))
        self.assertLess(stage.index("Check checked-out controller"), stage.index("secrets.XPR_WORKFLOW_APP_PRIVATE_KEY"))
        self.assertIn("shell: sh", stage)

    @unittest.skipUnless(sys.platform.startswith("linux"), "Linux protected publisher only")
    def test_import_time_key_never_reaches_git_child(self):
        source = """
import os, sys, subprocess
sys.path.insert(0, sys.argv[1])
import reviewed_workflow_contract as contract
original_run = subprocess.run
def inspected(argv, **kwargs):
    assert argv[0] == '/usr/bin/git'
    child = original_run([sys.executable, '-I', '-c',
        'import os; assert "XPR_WORKFLOW_APP_PRIVATE_KEY" not in os.environ; '
        'assert "XPR_UNEXPECTED_MARKER" not in os.environ'],
        env=kwargs['env'], capture_output=True)
    assert child.returncode == 0
    return original_run(argv, **kwargs)
contract.subprocess.run = inspected
contract.git('.', '--version')
"""
        env = dict(os.environ, XPR_WORKFLOW_APP_PRIVATE_KEY="fixture-only",
                   XPR_UNEXPECTED_MARKER="fixture-only")
        result = subprocess.run([sys.executable, "-I", "-B", "-c", source,
                                 str(Path(__file__).resolve().parent)],
                                env=env, capture_output=True)
        self.assertEqual(result.returncode, 0, "Unexpected Git child environment")
