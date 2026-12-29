"""Ejercita la receta Linux cruzada con herramientas sintéticas."""

import os
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
import unittest


SCRIPT = Path(__file__).with_name("build_arm_linux_ffmpeg.sh").resolve()


class ArmLinuxBuildTest(unittest.TestCase):
    def run_fixture(self, target, *, static=False, **overrides):
        with TemporaryDirectory(prefix="generic linux arm fixture ") as directory:
            root = Path(directory)
            tools = root / "toolchain/usr/bin"
            tools.mkdir(parents=True)
            ffmpeg = root / "ffmpeg source"
            x264 = root / "x264 source"
            for source in (ffmpeg, x264):
                source.mkdir()
                expected = "--disable-opencl" if source == x264 else "--extra-ldflags=-static"
                self.executable(source / "configure", f'''
case " $* " in *" {expected} "*) actual=1 ;; *) actual=0 ;; esac
[ "$actual" = "$EXPECT_STATIC" ]
''')
            self.executable(tools / "make", '''
if [ "${2:-}" = ffmpeg ] && [ "${3:-}" = ffprobe ]; then
    printf '%s' fixture > ffmpeg
    printf '%s' fixture > ffprobe
fi
''')
            self.executable(tools / "readelf", '''
case "$1" in
    -hW|-h)
        printf '  Class: %s\n  Machine: %s\n  Flags: %s\n' "$CLASS" "$MACHINE" "$FLAGS" ;;
    -lW)
        if [ -n "$INTERPRETER" ]; then printf ' [Requesting program interpreter: %s]\n' "$INTERPRETER"; fi ;;
    -dW)
        if [ -n "$NEEDED" ]; then printf ' 0x00000001 (NEEDED) Shared library: [%s]\n' "$NEEDED"; fi ;;
    *) exit 7 ;;
esac
''')
            qemu = '''
if [ "$EXPECT_STATIC" = 1 ]; then
    [ "$#" -eq 2 ] && [ "$2" = -version ] && [ "$1" != -L ]
    tool=${1##*/}
else
    [ "$1" = -L ]
    tool=${3##*/}
fi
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
            environment["EXPECT_STATIC"] = "1" if static else "0"
            environment["NEEDED"] = "" if static else "libc.so.6"
            if static:
                environment["INTERPRETER"] = ""
            environment.update(overrides)
            extra = ["--static"] if static else []
            return subprocess.run(
                ["sh", SCRIPT, root / "toolchain", ffmpeg, x264, root / "output", target, *extra],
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

    def test_static_linux_disables_opencl_and_uses_no_loader(self):
        for target in ("arm-linux-gnueabihf", "aarch64-linux-gnu"):
            with self.subTest(target=target):
                result = self.run_fixture(target, static=True)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(result.stdout.count("interpreter=none"), 2)
                self.assertNotIn("needed=", result.stdout)
                self.assertIn("full_static=PASS hardware=NOT_RUN", result.stdout)

    def test_static_linux_refuses_interpreter_or_needed_entries(self):
        for overrides in ({"INTERPRETER": "/lib/ld-linux-aarch64.so.1"}, {"NEEDED": "libc.so.6"}):
            with self.subTest(**overrides):
                result = self.run_fixture("aarch64-linux-gnu", static=True, **overrides)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("Linux static ELF has dynamic linkage", result.stderr)
