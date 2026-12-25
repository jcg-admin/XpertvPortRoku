"""Genera una PAT válida sintética con PMT PID 4097 y CRC MPEG-2."""
import pathlib
import sys

section = [0, 176, 13, 0, 1, 195, 0, 0, 0, 1, 240, 1]
crc = 0xFFFFFFFF
for byte in section:
    crc ^= byte << 24
    for _ in range(8):
        crc = ((crc << 1) ^ (0x04C11DB7 if crc & 0x80000000 else 0)) & 0xFFFFFFFF
packet = [71, 64, 0, 16, 0] + section + list(crc.to_bytes(4, "big"))
template, destination = map(pathlib.Path, sys.argv[1:])
destination.write_text(template.read_text().replace("__PAT__", str(packet)), encoding="utf-8")
