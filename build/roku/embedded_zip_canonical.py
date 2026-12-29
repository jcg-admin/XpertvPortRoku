"""Comprueba la representación ZIP_STORED canónica sin generar un paquete."""

from io import BytesIO
from struct import Struct
from zipfile import BadZipFile, ZipFile

from embedded_archive_guard import MAX_ARCHIVE_BYTES, scan_members


LOCAL_HEADER = Struct("<4s5H3I2H")
CENTRAL_HEADER = Struct("<4s6H3I5H2I")
DIRECTORY_END = Struct("<4s4H2IH")
ZIP_VERSION = 20
UNIX_VERSION = (3 << 8) | ZIP_VERSION
UNIX_FILE_MODE = 0o100644 << 16
DOS_EPOCH = 33  # 1980-01-01
UTF8_NAMES = 1 << 11


def _match(raw, offset, expected, structure):
    if raw[offset:offset + len(expected)] != expected:
        raise ValueError("Noncanonical embedded ZIP " + structure)
    return offset + len(expected)


def _verify_layout(raw, members):
    """Compara metadatos y límites físicos; ZipFile conserva la lectura ZIP."""
    names = list(members)
    if not names or names != sorted(names):
        raise ValueError("Expected nonempty canonical embedded ZIP member order")
    offset = 0
    central_records = []
    for name, entry in members.items():
        encoded = name.encode("utf-8")
        flags = 0 if name.isascii() else UTF8_NAMES
        data = (ZIP_VERSION, flags, 0, 0, DOS_EPOCH, entry.CRC,
                entry.file_size, entry.file_size, len(encoded), 0)
        central_records.append(CENTRAL_HEADER.pack(
            b"PK\x01\x02", UNIX_VERSION, *data, 0, 0, 0, UNIX_FILE_MODE, offset,
        ) + encoded)
        offset = _match(raw, offset, LOCAL_HEADER.pack(b"PK\x03\x04", *data) + encoded, "local header")
        offset += entry.file_size

    directory_offset = offset
    for record in central_records:
        offset = _match(raw, offset, record, "central directory")
    count = len(names)
    end = DIRECTORY_END.pack(b"PK\x05\x06", 0, 0, count, count, offset - directory_offset, directory_offset, 0)
    if _match(raw, offset, end, "directory end") != len(raw):
        raise ValueError("Unexpected bytes after canonical embedded ZIP directory")


def verify_canonical_zip(raw):
    """Valida sólo la representación, no procedencia, autorización ni ejecución."""
    if not isinstance(raw, bytes) or not 0 < len(raw) <= MAX_ARCHIVE_BYTES:
        raise ValueError("Invalid size or type for canonical embedded ZIP")
    try:
        with ZipFile(BytesIO(raw)) as archive:
            members = scan_members(archive)
            _verify_layout(raw, members)
            if archive.testzip() is not None:
                raise ValueError("Invalid canonical embedded ZIP member CRC")
    except (BadZipFile, UnicodeError) as error:
        raise ValueError("Invalid canonical embedded ZIP structure or CRC") from error
    return len(members)
