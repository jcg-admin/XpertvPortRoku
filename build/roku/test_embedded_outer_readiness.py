"""Coteja composición del anfitrión con entradas y ZIP interno sintéticos."""
from hashlib import sha256
from io import BytesIO
import json
from pathlib import Path
import shutil
import subprocess
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch
from zipfile import ZipFile

import embedded_outer_readiness as target
import test_embedded_phase_contract as phase_fixture
from embedded_library import LIBRARY_MEMBER, LIBRARY_URI
from embedded_source_assembly import inventory_bytes
from embedded_source_preflight import bind_preflight
from library_provider import MANIFEST_PATH, ROOT_PATH


class EmbeddedOuterReadinessTest(unittest.TestCase):
    def setUp(self):
        phase = phase_fixture.EmbeddedPhaseContractTest()
        phase.setUp()
        self.revision = phase.revision
        self.evidence = phase.evidence
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.archive = Path(temp.name) / "library.zip"
        self.receipt = Path(temp.name) / "library.json"
        manifest = b"major_version=2\nminor_version=0\nbuild_version=57\n"
        self.host = dict.fromkeys(target.HOST_MEMBERS, b"fixture")
        self.host["manifest"] = manifest
        self.host["components/BootstrapScene/BootstrapScene.brs"] = (
            b'    m.libraryLoader.uri = "pkg:/lib/xupertv-lib.zip"\n')
        self.library = {
            "manifest": manifest + b"rsg_version=1.3\nsg_component_libs_provided=XuperTVLib\n",
            "components/LibraryRoot.xml": b'<component name="LibraryRoot" extends="Group"/>',
            "components/MainScene.brs": b"synthetic library lifecycle",
        }
        self.recipe = b"synthetic recipe identity"
        self.source_plan = phase.source_plan
        self.contract = dict(phase.outer, recipe_sha256=sha256(self.recipe).hexdigest())
        self.update_plan()
        self.write_library(self.library)

    def update_plan(self):
        plan = self.source_plan
        app = inventory_bytes(self.host)
        lib = inventory_bytes(self.library)
        plan["planned_source_inventories"] = {"xupertv-app": app, "xupertv-lib": lib}
        plan["planned_library_provider_files"] = {
            MANIFEST_PATH: lib["manifest"]["sha256"],
            ROOT_PATH: lib["components/LibraryRoot.xml"]["sha256"],
        }
        preflight = plan["source_preflight"]
        host = dict(preflight["host_compile"], manifest_sha256=app["manifest"]["sha256"],
                    tracked_main_sha256=app["source/Main.brs"]["sha256"],
                    compiled_main_sha256=app["source/Main.brs"]["sha256"])
        library = dict(preflight["library_compile"], manifest_sha256=lib["manifest"]["sha256"],
                       library_root_sha256=lib["components/LibraryRoot.xml"]["sha256"])
        provider = dict(preflight["provider_source"], files=plan["planned_library_provider_files"])
        plan["source_preflight"] = bind_preflight(
            self.revision, provider, host, library, bootstrap_identity=True)
        self.plan_bytes = json.dumps(plan).encode()
        self.contract["source_plan_sha256"] = sha256(self.plan_bytes).hexdigest()

    def write_library(self, members):
        stream = BytesIO()
        with ZipFile(stream, "w") as archive:
            for name, data in reversed(tuple(members.items())):
                archive.writestr(name, data)
        self.archive.write_bytes(stream.getvalue())
        digest = sha256(stream.getvalue()).hexdigest()
        self.contract["library_sha256"] = digest
        raw = dict(scope="roku_private_inner_library_build", role="xupertv-lib",
                   revision=self.revision, recipe_revision="3" * 40, version="2.0.57",
                   sha256=digest, bytes=len(stream.getvalue()), members=len(members),
                   recipe_sha256="4" * 64, contract_sha256="5" * 64,
                   source_plan_sha256=self.contract["source_plan_sha256"],
                   archive_verified=True, authorization="ADJUDICATED_INNER_ONLY",
                   runtime="NOT_RUN", host_package_generated=False, published=False)
        self.receipt.write_text(json.dumps(raw), encoding="utf-8")

    def inspect(self, contract=None, *, extra_entries=()):
        entries = [(f"xupertv-app/src/{name}", b"100644", b"blob") for name in self.host]
        entries += list(extra_entries)
        with patch.object(target, "require_local_commit"), patch.object(
                target, "tracked_recipe", return_value=self.recipe), patch.object(
                target, "runtime_entries", return_value=(target.COMPOSED_ROOTS, entries)), patch.object(
                target, "blob", side_effect=lambda _rev, name: self.host[name.split("/", 2)[2]]):
            return target.verify_outer_readiness(
                self.revision, json.dumps(self.contract if contract is None else contract).encode(),
                self.plan_bytes, self.evidence, self.archive, self.receipt)

    def test_uses_the_same_library_bytes_and_returns_only_composition_evidence(self):
        with patch("embedded_phase_contract.require_roku_gate") as gate:
            report = self.inspect()
        self.assertEqual(report["local_library_uri"], LIBRARY_URI)
        self.assertEqual(report["app_inventory"], inventory_bytes(
            {**self.host, LIBRARY_MEMBER: self.archive.read_bytes()}))
        self.assertEqual(report["library_sha256"], self.contract["library_sha256"])
        self.assertFalse(report["package_generated"])
        self.assertEqual(report["authorization"], "NOT_CONFERRED")
        self.assertEqual(report["runtime"], "NOT_RUN")
        self.assertEqual(set(self.archive.parent.iterdir()), {self.archive, self.receipt})
        gate.assert_called_once_with(self.evidence, self.revision,
                                     sha256(json.dumps(self.contract).encode()).hexdigest())

    def test_denial_and_wrong_phase_precede_project_or_archive_reads(self):
        with patch("embedded_phase_contract.require_roku_gate", side_effect=ValueError("Denied")), \
                patch.object(target, "project_host_members") as project:
            self.archive.unlink()
            with self.assertRaisesRegex(ValueError, "Denied"):
                self.inspect()
            invalid = {key: value for key, value in self.contract.items()
                       if key not in {"library_slot", "library_sha256"}} | {"phase": "inner"}
            with self.assertRaisesRegex(ValueError, "phase"):
                self.inspect(invalid)
            project.assert_not_called()

    def test_rejects_source_drift_slot_collision_and_wrong_local_uri(self):
        with patch("embedded_phase_contract.require_roku_gate"):
            with self.assertRaisesRegex(ValueError, "slot|host"):
                self.inspect(extra_entries=(("xupertv-app/src/Lib/xupertv-lib.zip",
                                              b"100644", b"blob"),))
            self.host["source/Main.brs"] = b"changed"
            with self.assertRaisesRegex(ValueError, "inventory"):
                self.inspect()
            self.host["components/BootstrapScene/BootstrapScene.brs"] += (
                b'    m.libraryLoader.uri = "https://example.invalid/lib.zip"\n')
            self.update_plan()
            with self.assertRaisesRegex(ValueError, "local library URI"):
                self.inspect()

    def test_library_digest_alone_cannot_substitute_for_exact_inventory(self):
        self.write_library({**self.library, "components/MainScene.brs": b"different lifecycle"})
        with patch("embedded_phase_contract.require_roku_gate"):
            with self.assertRaisesRegex(ValueError, "inventory"):
                self.inspect()

    def test_refuses_wrong_inner_receipt_and_count_without_repacking(self):
        receipt = json.loads(self.receipt.read_text(encoding="utf-8"))
        for key, value in (("source_plan_sha256", "d" * 64), ("recipe_revision", "0" * 40),
                           ("archive_verified", False), ("members", 9), ("bytes", True),
                           ("contract_sha256", sha256(json.dumps(self.contract).encode()).hexdigest())):
            with self.subTest(key=key), patch("embedded_phase_contract.require_roku_gate"):
                self.receipt.write_text(json.dumps(receipt | {key: value}), encoding="utf-8")
                with self.assertRaisesRegex(ValueError, "receipt"):
                    self.inspect()

    @unittest.skipUnless(shutil.which("sh") and shutil.which("git"), "requires POSIX and Git")
    def test_posix_review_obeys_the_existing_gate_in_a_synthetic_checkout(self):
        root = self.archive.parent / "fixture checkout"
        source = Path(__file__).resolve().parents[2]
        paths = (
            "build/ci/embedded_outer_readiness.sh", "build/roku/embedded_outer_readiness.py",
            "build/roku/embedded_archive_guard.py", "build/roku/embedded_library.py",
            "build/roku/embedded_phase_contract.py", "build/roku/embedded_phase_inputs.py",
            "build/roku/embedded_source_assembly.py", "build/roku/embedded_source_preflight.py",
            "build/roku/library_provider.py", "build/roku/prepare_sources.py",
            "build/roku/bind_source_proof.py", "build/roku/verify_qualification_gate.py",
            "build/roku-only/build_candidate.py", "build/roku-only/qualification_gate.json",
            "build/ci/python_path.sh", "build/declarative/package_channel.py",
            ".agents/tools/packages.py", ".agents/tools/roku_channel_root.py",
        )
        for name in paths:
            target_path = root / name
            target_path.parent.mkdir(parents=True, exist_ok=True)
            # La fixture versiona texto LF aunque el checkout anfitrión tenga CRLF.
            target_path.write_bytes((source / name).read_bytes().replace(b"\r\n", b"\n"))
        for project, members in (("xupertv-app", self.host), ("xupertv-lib", self.library)):
            for name, data in members.items():
                destination = root / project / "src" / name
                destination.parent.mkdir(parents=True, exist_ok=True)
                destination.write_bytes(data)

        def git(*args):
            return subprocess.check_output(
                ["git", "-c", "core.hooksPath=.git/hooks", "-c", "core.autocrlf=false",
                 "-c", "user.name=Fixture", "-c", "user.email=fixture@example.invalid", *args],
                cwd=root, text=True).strip()

        git("init", "-q")
        git("add", "-A")
        git("commit", "-qm", "Record synthetic sources")
        self.revision = git("rev-parse", "HEAD")
        self.contract["revision"] = self.revision
        self.contract["recipe_sha256"] = sha256((root / paths[1]).read_bytes()).hexdigest()
        self.source_plan["source_revision"] = self.revision
        for role in ("host_compile", "library_compile", "provider_source"):
            self.source_plan["source_preflight"][role]["source_revision"] = self.revision
        self.update_plan()
        self.write_library(self.library)
        base = self.archive.parent
        evidence = base / "gate evidence.json"
        observed = base / "source plan.json"
        contract = base / "outer contract.json"
        observed.write_bytes(self.plan_bytes)
        contract.write_bytes(json.dumps(self.contract).encode())
        policy_file = root / "build/roku-only/qualification_gate.json"
        policy = json.loads(policy_file.read_bytes())
        # Autorización sólo del doble aislado, nunca del árbol XPR ni de un ZIP real.
        records, approved = {}, {}
        for criterion, kind in policy["exit"].items():
            file = base / criterion
            file.write_text(f"Synthetic {criterion}", encoding="utf-8")
            digest = sha256(file.read_bytes()).hexdigest()
            records[criterion] = dict(kind=kind, status="PASS", revision=self.revision,
                                      sha256=digest, path=file.name)
            approved[criterion] = digest
        evidence.write_text(json.dumps(dict(baseline=policy["baseline"], revision=self.revision,
                                            evidence=records)), encoding="utf-8")
        command = ["sh", str(root / paths[0]), self.revision, str(contract), str(observed),
                   str(evidence), str(self.archive), str(self.receipt)]
        denied = subprocess.run(command, cwd=base, capture_output=True, text=True, timeout=20)
        self.assertNotEqual(denied.returncode, 0)
        self.assertIn("Quality Gate denied packaging", denied.stderr)
        self.assertEqual(denied.stdout, "")
        policy["admission"] = dict(
            revision=self.revision, direction_reference="synthetic fixture only",
            authorized_actions=["packaging"], functional_scope="synthetic verification",
            evidence=approved, package_authorization_sha256=sha256(contract.read_bytes()).hexdigest(),
        )
        policy_file.write_text(json.dumps(policy), encoding="utf-8")
        # Modela checkout CRLF sin cambiar la huella de los bytes Git.
        script = root / paths[1]
        script.write_bytes(script.read_bytes().replace(b"\n", b"\r\n"))
        files = {path.relative_to(base) for path in base.rglob("*")}
        checked = subprocess.run(command, cwd=base, capture_output=True, text=True, timeout=20)
        self.assertEqual(checked.returncode, 0, checked.stderr)
        measured = json.loads(checked.stdout)
        self.assertFalse(measured["package_generated"])
        self.assertEqual(measured["authorization"], "NOT_CONFERRED")
        self.assertEqual(measured["app_inventory"][LIBRARY_MEMBER]["sha256"],
                         self.contract["library_sha256"])
        self.assertEqual({path.relative_to(base) for path in base.rglob("*")}, files)
        # Normalizar saltos no debe aceptar cambios de contenido en la receta.
        script.write_bytes(script.read_bytes() + b"# altered recipe\r\n")
        changed = subprocess.run(command, cwd=base, capture_output=True, text=True, timeout=20)
        self.assertNotEqual(changed.returncode, 0)
        self.assertIn("Outer verification recipe differs from the checkout", changed.stderr)
        self.assertEqual(changed.stdout, "")
