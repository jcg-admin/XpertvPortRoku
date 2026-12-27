"""Verifica el límite entre recepción offline y adquisición por lote."""
import hashlib
from pathlib import Path
import shutil
import subprocess
from tempfile import TemporaryDirectory
import unittest


BUILD = Path(__file__).resolve().parents[2] / "build"
SDK = "dotnet-sdk-8.0.428-win-x64.zip"
REFS = "net48.nupkg"


@unittest.skipUnless(shutil.which("bash"), "Bash is required for the provision dispatcher")
class ProvisionProfileTests(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory(prefix="xpr provision spaces ")
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.build = self.root / "offline build"
        tools = self.build / "toolchain"
        tools.mkdir(parents=True)
        shutil.copyfile(BUILD / "provision.sh", self.build / "provision.sh")
        for name in ("intake_archives.py", "acquire_x02.py", "verify_archive.py"):
            shutil.copyfile(BUILD / "toolchain" / name, tools / name)
        self.staging = self.root / "staging archives"
        self.staging.mkdir()
        self.cache = self.root / "local custody"
        self.payloads = {SDK: b"Windows SDK\r\n\0", REFS: b"net48 references\r\n\0"}
        for name, algorithm in ((SDK, "sha512"), (REFS, "sha256")):
            data = self.payloads[name]
            (self.staging / name).write_bytes(data)
            (tools / f"downloads.{algorithm}").write_bytes(
                f"{hashlib.new(algorithm, data).hexdigest()}  {name}\r\n".encode())

    def run_shell(self, *args):
        return subprocess.run(
            ["bash", self.build / "provision.sh", *args], cwd=self.root,
            capture_output=True, timeout=15,
        )

    def test_dispatches_only_explicit_offline_profile(self):
        args = ("--intake-profile", "windows-x64", "--staging", self.staging,
                "--cache", self.cache)
        first = self.run_shell(*args)
        self.assertEqual(first.returncode, 0, first.stderr)
        self.assertEqual(first.stdout.count(b"stored"), 2)
        shutil.rmtree(self.staging)
        replay = self.run_shell(*args)
        self.assertEqual(replay.returncode, 0, replay.stderr)
        self.assertEqual(replay.stdout.count(b"reused"), 2)
        for name, data in self.payloads.items():
            self.assertEqual((self.cache / name).read_bytes(), data)

    def test_windows_profile_is_not_an_acquisition_or_installation_lot(self):
        for mode in ("--acquire-lot", "--install-lot", "--offline-lot", "--verify-lot"):
            with self.subTest(mode=mode):
                result = self.run_shell(mode, "windows-x64", self.staging, "--report",
                                        self.root / "unexpected.json")
                self.assertEqual(result.returncode, 2)
                self.assertFalse(self.cache.exists())
                self.assertFalse((self.root / "unexpected.json").exists())
