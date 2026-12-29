"""Prueba la receta privada con un repositorio y decisiones sintéticas."""

from hashlib import sha256
import json
import os
from pathlib import Path
import shutil
import subprocess
from tempfile import TemporaryDirectory
from types import SimpleNamespace
import unittest
from unittest.mock import patch

from embedded_library_build import custody_path
from embedded_source_assembly import inventory_bytes
from test_embedded_archive_guard import LIBRARY_MANIFEST, ROOT_XML
import test_embedded_phase_contract
from verify_qualification_gate import REQUIRED


ROOT = Path(__file__).resolve().parents[2]
SHELL = "build/ci/embedded_library_build.sh"
INPUT_FILES = (
    SHELL, "build/ci/python_path.sh", ".agents/tools/packages.py", ".agents/tools/roku_channel_root.py",
    "build/declarative/package_channel.py", "build/roku-only/build_candidate.py",
    *(f"build/roku/{name}.py" for name in (
        "bind_source_proof", "embedded_archive_guard", "embedded_library", "embedded_library_build",
        "embedded_phase_contract", "embedded_phase_inputs", "embedded_source_assembly",
        "embedded_source_preflight", "embedded_zip_simulation", "library_provider",
        "prepare_sources", "verify_qualification_gate",
    )),
)


def digest(raw):
    return sha256(raw).hexdigest()


@unittest.skipUnless(os.name == "posix" and shutil.which("sh") and shutil.which("git"),
                     "Requires POSIX fixture Git")
class EmbeddedLibraryBuildTest(unittest.TestCase):
    def setUp(self):
        work = TemporaryDirectory(prefix="embedded fixture ")
        self.addCleanup(work.cleanup)
        self.work = Path(work.name)
        self.repo = self.work / "fixture checkout"
        self.repo.mkdir()
        self.git("init", "-q")
        for path in INPUT_FILES:
            source = ROOT / path
            self.write(self.repo / path, source.read_bytes() if source.exists() else b"")
        self.members = {"manifest": LIBRARY_MANIFEST, "components/LibraryRoot.xml": ROOT_XML,
                        "components/MainScene.brs": b"' Synthetic shared lifecycle\n"}
        for name, data in {**self.members, "components/MainScene.xml":
                           b'<component name="MainScene" extends="Scene"/>'}.items():
            self.write(self.repo / "xupertv-lib/src" / name, data)
        self.write(self.repo / "xupertv-app/src/manifest", LIBRARY_MANIFEST)
        self.commit("Fixture source")
        self.revision = self.git("rev-parse", "HEAD").stdout.strip()
        self.policy_record = dict(schema="xpr_roku_qualification_gate_v1", baseline="fixture", exit=REQUIRED)
        self.policy = self.repo / "build/roku-only/qualification_gate.json"
        self.write_json(self.policy, self.policy_record)
        self.commit("Fixture policy")
        self.output = self.work / "custody" / "xupertv-lib.zip"
        self.output.parent.mkdir(mode=0o700)

    def write(self, path, raw):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(raw)

    def write_json(self, path, data):
        self.write(path, json.dumps(data).encode())

    def git(self, *args):
        return subprocess.run(["git", "-c", "user.name=Fixture", "-c", "user.email=fixture@example.invalid",
                               "-c", "core.hooksPath=/dev/null", *args], cwd=self.repo,
                              check=True, stdout=subprocess.PIPE, text=True, timeout=20)

    def commit(self, subject):
        self.git("add", ".")
        self.git("commit", "-qm", subject)

    def invoke(self, *args, lane="private"):
        return subprocess.run(["sh", SHELL, *map(str, args)], cwd=self.repo, capture_output=True,
                              env=dict(os.environ, XPR_EXECUTION_LANE=lane), timeout=25)

    def admit_fixture(self, *, wrong_pin=False, wrong_inventory=False, supervised=True, host=None):
        fixture = test_embedded_phase_contract.EmbeddedPhaseContractTest()
        fixture.setUp()
        plan = fixture.source_plan
        plan["source_revision"] = self.revision
        preflight = plan["source_preflight"]
        preflight["source_revision"] = self.revision
        inventory = inventory_bytes(self.members)
        preflight["provider_source"]["files"] = {
            "xupertv-lib/src/manifest": inventory["manifest"]["sha256"],
            "xupertv-lib/src/components/LibraryRoot.xml": inventory["components/LibraryRoot.xml"]["sha256"],
        }
        for key in ("provider_source", "host_compile", "library_compile"):
            preflight[key]["source_revision"] = self.revision
        preflight["library_compile"]["manifest_sha256"] = inventory["manifest"]["sha256"]
        preflight["library_compile"]["library_root_sha256"] = inventory["components/LibraryRoot.xml"]["sha256"]
        plan["planned_source_inventories"]["xupertv-lib"] = (
            inventory_bytes({**self.members, "components/MainScene.brs": b"diff"}) if wrong_inventory else inventory)
        plan["planned_library_provider_files"] = preflight["provider_source"]["files"]
        if host is not None:
            inventory = inventory_bytes(host)
            plan["planned_source_inventories"]["xupertv-app"] = inventory
            preflight["host_compile"].update(
                manifest_sha256=inventory["manifest"]["sha256"],
                tracked_main_sha256=inventory["source/Main.brs"]["sha256"],
                compiled_main_sha256=inventory["source/Main.brs"]["sha256"],
            )
        self.plan = self.work / "source plan.json"
        self.write_json(self.plan, plan)
        recipe = self.invoke("recipe")
        self.assertEqual(recipe.returncode, 0, recipe.stderr)
        self.assertTrue(recipe.stdout, recipe.stderr)
        contract = dict(fixture.inner, revision=self.revision, source_plan_sha256=digest(self.plan.read_bytes()),
                        recipe_sha256=("7" * 64 if wrong_pin else digest(recipe.stdout)))
        self.contract = self.work / "inner contract.json"
        self.write_json(self.contract, contract)
        rows = {}
        for name, kind in REQUIRED.items():
            file = self.work / f"{name}.log"
            self.write(file, f"Only synthetic test evidence: {name}\n".encode())
            rows[name] = dict(kind=kind, status="PASS", path=file.name,
                              sha256=digest(file.read_bytes()), revision=self.revision)
        self.evidence = self.work / "evidence.json"
        self.write_json(self.evidence, dict(baseline="fixture", revision=self.revision, evidence=rows))
        self.policy_record["admission"] = dict(
            revision=self.revision, direction_reference="SYNTHETIC TEST ONLY",
            authorized_actions=["packaging"] + (["supervised_lab"] if supervised else []),
            functional_scope="Fixture only",
            package_authorization_sha256=digest(self.contract.read_bytes()),
            evidence={name: row["sha256"] for name, row in rows.items()},
        )
        self.write_json(self.policy, self.policy_record)
        self.commit("Fixture decision")

    def build(self, output=None, lane="private"):
        return self.invoke("build", self.revision, self.evidence, self.contract, self.plan,
                           output or self.output, lane=lane)

    def test_builds_and_reads_back_only_an_adjudicated_synthetic_inner(self):
        self.admit_fixture()
        result = self.build()
        self.assertEqual(result.returncode, 0, result.stderr)
        receipt = json.loads(result.stdout)
        self.assertEqual(receipt["sha256"], digest(self.output.read_bytes()))
        self.assertEqual(receipt["members"], 3)
        self.assertEqual(receipt["role"], "xupertv-lib")
        self.assertEqual(receipt["runtime"], "NOT_RUN")
        copy = self.output.parent / "second"
        copy.mkdir(mode=0o700)
        self.assertEqual(self.build(copy / self.output.name).returncode, 0)
        self.assertEqual((copy / self.output.name).read_bytes(), self.output.read_bytes())
        old = self.output.read_bytes()
        self.assertNotEqual(self.build().returncode, 0)
        self.assertEqual(self.output.read_bytes(), old)

    def test_rejects_wrong_recipe_or_git_inventory_without_opening_destination(self):
        for wrong_pin, wrong_inventory, message in (
            (True, False, b"Observed recipe pin differs"),
            (False, True, b"Projected library source inventory differs"),
        ):
            with self.subTest(message=message):
                self.admit_fixture(wrong_pin=wrong_pin, wrong_inventory=wrong_inventory)
                result = self.build()
                self.assertNotEqual(result.returncode, 0)
                self.assertIn(message, result.stderr)
                self.assertFalse(self.output.exists())

    def test_rejects_public_lane_indirect_paths_and_unapproved_contract(self):
        self.admit_fixture()
        link = self.work / "symlink"
        link.symlink_to(self.output.parent, target_is_directory=True)
        for target, lane in ((self.output, "public"), (link / self.output.name, "private"),
                             (self.repo / self.output.name, "private"), (Path(self.output.name), "private")):
            with self.subTest(target=target, lane=lane):
                self.assertNotEqual(self.build(target, lane).returncode, 0)
                self.assertFalse(target.is_absolute() and target.exists())
        self.contract.write_bytes(self.contract.read_bytes() + b"\n")
        result = self.build()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(b"package_authorization_not_adjudicated", result.stderr)
        self.assertFalse(self.output.exists())

    def test_packaging_permission_alone_is_not_supervised_custody(self):
        self.admit_fixture(supervised=False)
        result = self.build()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(b"action_not_authorized", result.stderr)
        self.assertFalse(self.output.exists())

    def test_rejects_custody_without_native_permission_verification(self):
        with patch("embedded_library_build.os", SimpleNamespace(name="nt")):
            with self.assertRaisesRegex(ValueError, "Verified POSIX custody"):
                custody_path(self.output)
        self.assertFalse(self.output.exists())
