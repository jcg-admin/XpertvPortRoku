"""Genera ZIP sintéticos reproducibles para las fronteras raw DEFLATE."""

import argparse
import hashlib
import random
import struct
import zlib
from pathlib import Path

MANIFEST = b"title=Fixture\nbuild_version=12345\n"


def compress_raw(payload, strategy=zlib.Z_DEFAULT_STRATEGY):
    """Comprime sin encabezado zlib ni trailer de checksum."""
    compressor = zlib.compressobj(6, zlib.DEFLATED, -15, 8, strategy)
    return compressor.compress(payload) + compressor.flush()


def stored_block(payload, final=True):
    """Construye un bloque almacenado con LEN/NLEN y BFINAL explícitos."""
    return (
        bytes([int(final)])
        + struct.pack("<HH", len(payload), len(payload) ^ 65535)
        + payload
    )


def build_archive(raw, content, declared_length=None):
    """Crea ZIP sin extras; desacopla longitud declarada de la real."""
    local_records, central_records = bytearray(), bytearray()
    members = (
        (b"manifest", 0, MANIFEST, MANIFEST),
        (b"content.bin", 8, raw, content),
    )
    for name, method, compressed, expanded in members:
        size = len(expanded)
        if declared_length is not None and method == 8:
            size = declared_length
        crc = zlib.crc32(expanded)
        offset = len(local_records)
        local_header = struct.pack(
            "<I5H3I2H", 0x04034B50, 20, 0, method, 0, 0,
            crc, len(compressed), size, len(name), 0,
        )
        central_header = struct.pack(
            "<I6H3I5H2I", 0x02014B50, 20, 20, 0, method, 0, 0,
            crc, len(compressed), size, len(name), 0, 0, 0, 0, 0, offset,
        )
        local_records.extend(local_header + name + compressed)
        central_records.extend(central_header + name)
    end = struct.pack(
        "<I4H2IH", 0x06054B50, 0, 0, 2, 2, len(central_records),
        len(local_records), 0,
    )
    return local_records + central_records + end


def build_cases():
    """Devuelve entradas discriminantes válidas e inválidas."""
    generator = random.Random(42)
    dynamic = bytes(generator.choices(range(16), weights=range(1, 17),
                                      k=4096))
    raw_dynamic = compress_raw(dynamic)
    assert (raw_dynamic[0] >> 1) & 3 == 2
    fixed = b"hello DEFLATE " * 8
    raw_fixed = compress_raw(fixed, strategy=zlib.Z_FIXED)
    assert (raw_fixed[0] >> 1) & 3 == 1
    return [
        ("raw-stored-final", stored_block(b"abc"), b"abc", True, None),
        ("raw-fixed-final", raw_fixed, fixed, True, None),
        ("raw-dynamic-final", raw_dynamic, dynamic, True, None),
        ("raw-mixed-blocks", stored_block(b"abc", False) + raw_fixed,
         b"abc" + fixed, True, None),
        ("raw-empty-padding", bytes.fromhex("03fc"), b"", True, None),
        ("raw-stored-padding", bytes([249]) + stored_block(b"abc")[1:],
         b"abc", True, None),
        ("raw-empty-stored", stored_block(b""), b"", True, None),
        ("raw-stored-incomplete", stored_block(b"abc")[:-1],
         b"abc", False, None),
        ("raw-stored-complement", b"\x01\x03\x00\x00\x00abc",
         b"abc", False, None),
        ("raw-nonfinal", stored_block(b"abc", False), b"abc", False, None),
        ("raw-reserved-block", b"\x07", b"", False, None),
        ("raw-fixed-truncated", raw_fixed[:-1], fixed, False, None),
        ("raw-dynamic-truncated", raw_dynamic[:-1], dynamic, False, None),
        ("raw-dynamic-trailing", raw_dynamic + b"\x00", dynamic, False, None),
        ("raw-empty-concatenated", bytes.fromhex("03000300"),
         b"", False, None),
        ("raw-size-understated", raw_fixed, fixed, False, len(fixed) - 1),
        ("raw-size-overstated", raw_fixed, fixed, False, len(fixed) + 1),
        ("raw-empty-without-eob", b"\x03", b"", False, None),
        ("raw-distance-without-history", bytes.fromhex("030200"),
         b"aaa", False, None),
    ]


def main():
    """Escribe en una carpeta nueva sin modificar los fixtures originales."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("destination", type=Path)
    destination = parser.parse_args().destination
    destination.mkdir(parents=True, exist_ok=False)
    for name, raw, content, expected, declared_length in build_cases():
        if expected:
            decoder = zlib.decompressobj(-15)
            assert decoder.decompress(raw) == content, name
            assert decoder.eof and not decoder.unused_data, name
        archive = build_archive(raw, content, declared_length)
        target = destination / (name + ".zip")
        target.write_bytes(archive)
        print(hashlib.sha256(archive).hexdigest(), target.name)


if __name__ == "__main__":
    main()
