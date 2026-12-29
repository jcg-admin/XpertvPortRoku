"""Ejercita la receta Linux cruzada con herramientas sintéticas."""

import os
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
import unittest


SCRIPT = Path(__file__).with_name("build_arm_linux_ffmpeg.sh").resolve()


class ArmLinuxBuildTest(unittest.TestCase):
    def run_fixture(self, target, **overrides):
        with TemporaryDirectory(prefix="generic linux arm fixture ") as directory:
            root = Path(directory)
            tools = root / "toolchain/usr/bin"
            tools.mkdir(parents=True)
            ffmpeg = root / "ffmpeg source"
            x264 = root / "x264 source"
            for source in (ffmpeg, x264):
                source.mkdir()
                self.executable(source / "configure", "exit 0")
            self.executable(tools / "make", '''
if [ "$*" = "-j4 ffmpeg ffprobe" ]; then
    printf '%s' fixture > ffmpeg
    printf '%s' fixture > ffprobe
fi
''')
            self.executable(tools / "readelf", '''
case "$1" in
    -hW|-h)
        printf '  Class: %s\n  Machine: %s\n  Flags: %s\n' "$CLASS" "$MACHINE" "$FLAGS" ;;
    -lW) printf ' [Requesting program interpreter: %s]\n' "$INTERPRETER" ;;
    -dW) printf ' 0x00000001 (NEEDED) Shared library: [libc.so.6]\n' ;;
    *) exit 7 ;;
esac
''')
            qemu = '''
tool=${3##*/}
if [ "$tool" != "${SILENT_TOOL:-none}" ]; then printf '%s version fixture\n' "$tool"; fi
if [ "$tool" = "${FAIL_TOOL:-none}" ]; then exit 19; fi
'''
            self.executable(tools / "qemu-arm", qemu)
            self.executable(tools / "qemu-aarch64", qemu)
            arm = target == "arm-linux-gnueabihf"
            environment = dict(os.environ, CLASS="ELF32" if arm else "ELF64",
                               MACHINE="ARM" if arm else "AArch64",
                               FLAGS="0x5000400, Version5 EABI, hard-float ABI" if arm else "0x0",
                               INTERPRETER="/lib/ld-linux-armhf.so.3" if arm else "/lib/ld-linux-aarch64.so.1")
            environment.update(overrides)
            return subprocess.run(
                ["sh", SCRIPT, root / "toolchain", ffmpeg, x264, root / "output", target],
                env=environment, capture_output=True, text=True, timeout=10,
            )

    def executable(self, path, script):
        path.write_text("#!/bin/sh\nset -eu\n" + script, encoding="utf-8")
        path.chmod(0o755)

    def test_qemu_nonzero_cannot_be_hidden_by_valid_stdout(self):
        for tool in ("ffmpeg", "ffprobe"):
            with self.subTest(tool=tool):
                result = self.run_fixture("arm-linux-gnueabihf", FAIL_TOOL=tool)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn(f"QEMU execution failed for {tool}", result.stderr)

    def test_qemu_zero_without_version_is_not_a_success(self):
        result = self.run_fixture("aarch64-linux-gnu", SILENT_TOOL="ffprobe")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Missing QEMU version marker for ffprobe", result.stderr)
        self.assertNotIn("scope=generic_linux_user_emulation", result.stdout)

    def test_wrong_elf_machine_class_or_loader_is_not_a_success(self):
        for overrides in ({"MACHINE": "AArch64"}, {"CLASS": "ELF64"}, {"FLAGS": "0x0"},
                          {"INTERPRETER": "/lib/ld-linux-aarch64.so.1"}):
            with self.subTest(**overrides):
                result = self.run_fixture("arm-linux-gnueabihf", **overrides)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("Linux ELF ABI differs", result.stderr)

    def test_two_linux_targets_report_exact_binary_identifiers_and_dependencies(self):
        for triplet in ("arm-linux-gnueabihf", "aarch64-linux-gnu"):
            with self.subTest(triplet=triplet):
                result = self.run_fixture(triplet)
                self.assertEqual(result.returncode, 0, result.stderr)
                for binary in ("ffmpeg", "ffprobe"):
                    self.assertIn(f"binary={binary} target={triplet} bytes=7 sha256=", result.stdout)
                    self.assertIn(f"binary={binary} needed=libc.so.6", result.stdout)
                self.assertIn("full_static=NOT_RUN hardware=NOT_RUN", result.stdout)
