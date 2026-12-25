"""Revalida contratos de perfiles y la cadena documental, sin promoción."""
import copy
import hashlib
import io
import json
from pathlib import Path
import subprocess
import sys
import tarfile
import unittest
from unittest.mock import patch
import zipfile


root, originals = map(Path, sys.argv[1:3])
root, originals = root.resolve(), originals.resolve()
sys.path[:0] = [str(root / "build/toolchain"), str(root / ".agents/tools"), str(root / ".agents/tools/tests")]
import offline_provision
import project_management_audio
import project_management_reconciliation
import test_node_environment
import test_node_restore
import test_offline_custody
import test_project_management_audio


def sha_file(path):
    with path.open("rb") as handle:
        return hashlib.file_digest(handle, "sha256").hexdigest()


class ProfileAdmissionTests(unittest.TestCase):
    def test_operational_admission_pins_both_probes(self):
        profile = offline_provision.OP_NODE
        approval = {"hosts": {"brs": {
            "profile_id": profile,
            "profile_contract_sha256": offline_provision.PROFILE_CONTRACT_SHA256,
        }}}
        with patch.object(offline_provision, "require_version") as probe:
            self.assertEqual(offline_provision.admit_profile("brs", approval, profile), profile)
        self.assertEqual([call.args for call in probe.call_args_list], [
            (["node", "--version"], "v22.16.0"),
            (["npm", "--version"], "10.9.2"),
        ])

    def test_operational_admission_rejects_historical_npm_with_correct_node(self):
        profile = offline_provision.OP_NODE
        approval = {"hosts": {"bsc": {
            "profile_id": profile,
            "profile_contract_sha256": offline_provision.PROFILE_CONTRACT_SHA256,
        }}}
        with patch.object(offline_provision, "run", side_effect=["v22.16.0", "11.19.1"]):
            with self.assertRaises(ValueError):
                offline_provision.admit_profile("bsc", approval, profile)

    def test_scope_does_not_inherit_operational_node_admission(self):
        with patch.object(offline_provision, "require_version") as probe:
            with self.assertRaises(ValueError):
                offline_provision.admit_profile("dotnet_and_net48", {}, offline_provision.OP_NODE)
        probe.assert_not_called()


receipt_path = ".agents/workspace/product-characterization/runs/coord-execution-populations/receipt.json"
receipt = json.loads((root / receipt_path).read_bytes())
observed = {name: sha_file(originals / name) for name in receipt["inputs"]}
if observed != receipt["inputs"]:
    raise ValueError("Distribuciones originales incorrectas")
compiler_refs = {}
with tarfile.open(originals / "dotnet-sdk-8.0.428-linux-x64.tar.gz", "r|gz") as archive:
    names = {}
    equivalents = {
        "csc.dll", "Microsoft.CodeAnalysis.CSharp.dll"
    }
    for entry in archive:
        path = Path(entry.name)
        if len(path.parts) >= 5 and "/".join(path.parts[-5:-1]) == "sdk/8.0.428/Roslyn/bincore" and path.name in equivalents:
            if not entry.isfile() or path.name in names:
                raise ValueError(entry.name)
            names[path.name] = hashlib.file_digest(io.BytesIO(archive.extractfile(entry).read()), "sha256").hexdigest()
    locks = (root / "build/toolchain/compiler.sha256").read_text().splitlines()
    compiler_refs = {Path(row.split(maxsplit=1)[1]).name: row.split()[0] for row in locks if row.strip()}
    compiler_refs = {name: digest for name, digest in compiler_refs.items() if name in equivalents}
    if names != compiler_refs or len(names) != 2:
        raise ValueError("Roslyn no coincide con su lock")
offline_provision.verify_net48(originals / "microsoft.netframework.referenceassemblies.net48.1.0.3.nupkg")
with zipfile.ZipFile(originals / "ilspycmd.9.1.0.7988.nupkg") as archive:
    from xml.etree import ElementTree
    nuspecs = [name for name in archive.namelist() if name.lower().endswith(".nuspec")]
    if len(nuspecs) != 1:
        raise ValueError("ILSpy nuspec ambiguity")
    metadata = ElementTree.fromstring(archive.read(nuspecs[0])).find("{*}metadata")
    if metadata.findtext("{*}version") != receipt["profile"]["ilspy"]:
        raise ValueError("ILSpy version mismatch")
actual = project_management_reconciliation.read(root, project_management_audio.CONTROL)
document = project_management_audio.verify(root, actual)
invalid = copy.deepcopy(actual)
invalid["later"][1]["identity"]["sha256"] = "0" * 64
try:
    project_management_audio.verify(root, invalid)
except ValueError as error:
    if "lineage identity differs" not in str(error):
        raise
else:
    raise ValueError("El control no rechazó una falsa identidad de audio")
suite = unittest.TestSuite()
for source in [test_node_environment, test_node_restore, test_offline_custody,
               test_project_management_audio, sys.modules[__name__]]:
    suite.addTests(unittest.defaultTestLoader.loadTestsFromModule(source))
result = unittest.TextTestRunner(stream=sys.stderr, verbosity=2).run(suite)
if not result.wasSuccessful():
    raise SystemExit(1)
print(json.dumps({
    "base": subprocess.check_output(["git", "-C", str(root), "rev-parse", "HEAD"], text=True).strip(),
    "authority": "doc/project-management/planning/backlog/direct-obligations.json",
    "profile_receipt": receipt_path,
    "publication_tooling": {
        "synthetic_contract_cases_passed": result.testsRun - 1,
        "scoped_audio_cases_passed": 2,
        "matched_original_distributions": observed,
        "matched_compiler_binaries_in_archive": compiler_refs,
        "ilspy_package_version_verified": receipt["profile"]["ilspy"],
        "net48_required_reference_present": True,
        "native_execution": "NOT_RUN",
        "original_consumers_executed": False,
        "npm_installation_performed": False
    },
    "audio": {**document, "rename": actual["rename"], "anchor": actual["anchor"], "later": actual["later"]}
}, indent=2, sort_keys=True))
