"""Coteja composición del anfitrión con entradas y ZIP interno sintéticos."""
from hashlib import sha256
from io import BytesIO
import json
from pathlib import Path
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
        self.receipt.write_text(json.dumps(dict(role="xupertv-lib", revision=self.revision,
                                               version="2.0.57", sha256=digest)), encoding="utf-8")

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
