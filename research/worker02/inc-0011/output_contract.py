"""Admisión estática de PE32 emitidos; no ejecuta ni publica ensamblados."""
import argparse
import json
import struct
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'inc-0010'))
from resource_contract import ManagedImage, check_output as read_output, identity


def managed(data):
    try:
        return ManagedImage(data)
    except (AssertionError, IndexError, struct.error, UnicodeError, KeyError) as exc:
        raise ValueError('Imagen PE/CLR no admitida') from exc


def check_directory(image):
    rva, length = image.resources
    if not rva or length < 4 or rva + length > 0x100000000:
        raise ValueError('Límites del directorio CLR inválidos')
    # Exigir el directorio completo dentro de una sola sección respaldada.
    for _, va, raw_size, raw in image.sections:
        if va <= rva and rva + length <= va + raw_size:
            if raw + rva - va + length <= len(image.data):
                return
    raise ValueError('Límites del directorio CLR fuera de archivo o sección')


def check_output(exe, channel):
    image = managed(exe)
    check_directory(image)
    try:
        row = read_output(exe, channel)
    except (AssertionError, IndexError, struct.error, UnicodeError, KeyError) as exc:
        raise ValueError('Metadatos de recurso no admitidos') from exc
    if row['flags'] != 1:
        raise ValueError('ManifestResource flags debe ser exactamente 1')
    return row


def check_bridge(exe):
    image = managed(exe)
    # Perfil candidato sin recursos administrados. No se impone a otros perfiles.
    count = image.rows.get(40, 0)
    if count or image.resources != (0, 0):
        raise ValueError('Bridge contiene recurso administrado o directorio inesperado')
    return {'manifest_resources': count, 'directory': list(image.resources),
            'image': identity(exe)}


def check_pair(installer, bridge, channel, authorization, revision, profile):
    """La autoridad se recibe de forma independiente; no se deriva de la salida."""
    if (authorization['revision'], authorization['profile']) != (revision, profile):
        raise ValueError('Revisión o perfil no autorizado')
    if identity(channel) != authorization['channel']:
        raise ValueError('Identidad de Channel.zip no autorizada')
    return {'revision': revision, 'profile': profile,
            'installer': identity(installer), 'channel': identity(channel),
            'resource': check_output(installer, channel), 'bridge': check_bridge(bridge)}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    for arg in ('installer', 'bridge', 'channel', 'authorization'):
        parser.add_argument('--'+arg, required=True, type=Path)
    parser.add_argument('--revision', required=True)
    parser.add_argument('--profile', required=True)
    args = parser.parse_args()
    print(json.dumps(check_pair(args.installer.read_bytes(), args.bridge.read_bytes(),
                                args.channel.read_bytes(),
                                json.loads(args.authorization.read_text()),
                                args.revision, args.profile), indent=2, sort_keys=True))
