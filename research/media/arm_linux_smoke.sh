#!/bin/sh
# Compila y ejecuta un control inocuo de Linux ARM con herramientas privadas.
set -eu
[ "$#" -eq 1 ] || { echo "Usage: sh arm_linux_smoke.sh ABSOLUTE_TOOL_ROOT" >&2; exit 2; }
case "$1" in /*) ;; *) exit 2 ;; esac
root=$1
bin=$root/usr/bin
repo=$(CDPATH='' cd "$(dirname "$0")" && pwd -P)
work=$(mktemp -d "${TMPDIR:-/tmp}/xpr-arm-linux-smoke.XXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
export LC_ALL=C

for entry in arm-linux-gnueabihf aarch64-linux-gnu; do
    asm="$work/start.s"
    if [ "$entry" = aarch64-linux-gnu ]; then
        emulator=qemu-aarch64
        expected_machine=AArch64
        cat >"$asm" <<'ASM'
.text
.global _start
_start:
    bl probe
    mov x8, #93
    svc #0
.section .note.GNU-stack,"",%progbits
ASM
    else
        emulator=qemu-arm
        expected_machine=ARM
        cat >"$asm" <<'ASM'
.syntax unified
.text
.arm
.global _start
_start:
    bl probe
    mov r7, #1
    svc #0
.section .note.GNU-stack,"",%progbits
ASM
    fi
    "$bin/$entry-gcc-14" -S -O2 -ffreestanding -fno-stack-protector \
        "$repo/arm_linux_probe.c" -o "$work/probe.s"
    LD_LIBRARY_PATH="$root/usr/lib/x86_64-linux-gnu${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
        "$bin/$entry-as" "$work/probe.s" -o "$work/probe.o"
    LD_LIBRARY_PATH="$root/usr/lib/x86_64-linux-gnu${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
        "$bin/$entry-as" "$asm" -o "$work/start.o"
    LD_LIBRARY_PATH="$root/usr/lib/x86_64-linux-gnu${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
        "$bin/$entry-ld" --entry=_start "$work/start.o" "$work/probe.o" -o "$work/probe"
    readelf -h "$work/probe" | grep -Eq "Machine:[[:space:]]+$expected_machine[[:space:]]*$"
    "$bin/$emulator" "$work/probe"
    printf 'PASS generic-linux %s %s\n' "$entry" "$emulator"
done
