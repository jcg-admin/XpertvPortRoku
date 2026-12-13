"""Contrasta el recurso CLR y las entradas reales del build declarativo."""
import argparse
import ast
import hashlib
import io
import json
import struct
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET
import zipfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / 'inc-0009'))
from build_recipe import BASE, CHANNEL, ManagedImage, blob, identity, sha
import stage_sdk

LOGICAL_NAME = 'XuperTV-v3-fixed.zip'
INTEGRATED = '6815806fabc30afd7ca6c1588b4521e9b872d566'


def resource_row(data):
    """Lee la tabla ManifestResource (0x28), no una búsqueda de bytes."""
    image = ManagedImage(data)
    table, table_size = image.streams['#~']
    heap = data[table + 6]
    rows = image.rows
    ix = lambda t: 4 if rows.get(t, 0) >= 65536 else 2
    coded = lambda bits, ts: (4 if max(rows.get(t, 0) for t in ts)
                               >= (1 << (16 - bits)) else 2)
    s, g, b = image.str_size, 4 if heap & 2 else 2, 4 if heap & 4 else 2
    td = coded(2, [2, 1, 27])
    impl = coded(2, [38, 35, 39])
    sizes = {0: 2+s+3*g, 1: coded(2,[0,26,35,1])+2*s,
             2: 4+2*s+td+ix(4)+ix(6), 3: ix(4), 4: 2+s+b,
             5: ix(6), 6: 8+s+b+ix(8), 7: ix(8), 8: 4+s,
             9: ix(2)+td, 10: coded(3,[2,1,26,6,27])+s+b,
             11: 2+coded(2,[4,8,23])+b,
             12: coded(5,[6,4,1,2,8,9,10,0,14,23,20,17,26,27,32,35,38,39,40,42,44,43])+coded(3,[6,10])+b,
             13: coded(1,[4,8])+b, 14: 2+coded(2,[2,6,32])+b,
             15: 6+ix(2), 16: 4+ix(4), 17: b, 18: ix(2)+ix(20),
             19: ix(20), 20: 2+s+td, 21: ix(2)+ix(23), 22: ix(23),
             23: 2+s+b, 24: 2+ix(6)+coded(1,[20,23]),
             25: ix(2)+2*coded(1,[6,10]), 26: s, 27: b,
             28: 2+coded(1,[4,6])+s+ix(26), 29: 4+ix(4),
             30: 8, 31: 4, 32: 16+b+2*s, 33: 4, 34: 12,
             35: 12+2*b+2*s, 36: 4+ix(35), 37: 12+ix(35),
             38: 4+s+b, 39: 8+2*s+impl, 40: 8+s+impl}
    if rows.get(40) != 1:
        raise ValueError('Se requiere exactamente un ManifestResource')
    pos = table + 24 + 4 * len(rows)
    pos += sum(rows[t] * sizes[t] for t in rows if t < 40)
    if pos + sizes[40] > table + table_size:
        raise ValueError('Fila fuera de tabla')
    offset, flags = struct.unpack_from('<II', data, pos)
    name_ix = int.from_bytes(data[pos+8:pos+8+s], 'little')
    implementation = int.from_bytes(data[pos+8+s:pos+8+s+impl], 'little')
    start, length = image.streams['#Strings']
    if not 0 < name_ix < length:
        raise ValueError('Índice de nombre inválido')
    name = data[start+name_ix:data.index(0,start+name_ix,start+length)].decode('utf-8')
    if name != LOGICAL_NAME or implementation != 0:
        raise ValueError('Recurso lógico distinto o externo')
    rva, length = image.resources
    if offset + 4 > length:
        raise ValueError('Offset del recurso fuera de directorio')
    prefix = image.offset(rva + offset)
    size = image.u32(prefix)
    if size <= 0 or offset + 4 + size > length or prefix + 4 + size > len(data):
        raise ValueError('Longitud de recurso inválida')
    if image.offset(rva + offset + 3 + size) != prefix + 3 + size:
        raise ValueError('Recurso no contiguo')
    payload = data[prefix+4:prefix+4+size]
    return {'token': '28000001', 'row_file_offset': pos, 'name': name,
            'flags': flags, 'implementation': implementation,
            'offset': offset, 'directory_rva': rva, 'directory_bytes': length,
            'length_prefix_file_offset': prefix, 'payload_file_offset': prefix+4,
            **identity(payload)}, payload


def check_output(exe, channel):
    row, payload = resource_row(exe)
    if payload != channel:
        raise ValueError('Bytes del recurso distintos del Channel.zip')
    return row


def build_channel(root, revision, target):
    """Ejecuta exclusivamente staging y empaquetado de la receta integrada."""
    source = blob(revision, 'build/candidates.py', root).decode()
    tree = ast.parse(source)
    names = {'require', 'run', 'sha', 'describe', 'stage'}
    selected = ast.Module(body=[n for n in tree.body
                               if isinstance(n, ast.FunctionDef) and n.name in names], type_ignores=[])
    profile = json.loads(blob(revision, 'build/profile.json', root))
    scope = {'ROOT': root, 'CHANNEL': root / CHANNEL, 'PROFILE': profile,
             'hashlib': hashlib, 'subprocess': subprocess}
    exec(compile(selected, '<staging integrado>', 'exec'), scope)
    app = target.parent / 'app'
    scope['stage'](app, revision)
    pack_tree = ast.parse(blob(revision, 'research/packages.py', root).decode())
    functions = ast.Module(body=[n for n in pack_tree.body
                                if isinstance(n, ast.FunctionDef) and n.name in {'members','build'}],
                           type_ignores=[])
    pack = {'zipfile': zipfile}
    exec(compile(functions, '<empaquetado integrado>', 'exec'), pack)
    pack['build'](app, target)
    return profile


def verify(root, report_path):
    report = json.loads(report_path.read_text())
    records = [b for b in report['builds'] if b['revision'] == INTEGRATED and b['kind'] == 'integrated']
    if len(records) != 1:
        raise ValueError('Se requiere la identidad experimental integrada')
    expected = records[0]['package']
    original = blob(BASE, 'XuperTV-Instalador.exe')
    historical = {n: blob(BASE,n) for n in ('XuperTV-v3-fixed.zip','XuperTV-vManguangua-fixed.zip')}
    row = check_output(original, historical['XuperTV-vManguangua-fixed.zip'])
    assert row['payload_file_offset'] == 13284
    for name, data in historical.items():
        assert identity(data) == {k: report['originals'][name][k] for k in ('bytes','sha256')}
        assert {'count': original.count(data), 'offset': original.find(data)} == report['embedded_byte_search'][name]
    stages = {}
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp)
        channel = folder/'Channel.zip'
        profile = build_channel(root, INTEGRATED, channel)
        raw = channel.read_bytes()
        assert identity(raw) == {k: expected[k] for k in ('bytes','sha256')}
        # La revisión común no es un ancestro del padre W02. Se usa sólo
        # para leer los blobs; no se mezcla ni cambia la genealogía local.
        old_blob = stage_sdk.blob
        try:
            stage_sdk.blob = lambda rev, path: blob(rev, path, root)
            for config in profile['profiles']:
                out = folder/config
                manifest = stage_sdk.stage(INTEGRATED, config, out, channel, expected['sha256'])
                project = ET.parse(out/'Installer'/'Installer.csproj')
                item, = project.findall('./ItemGroup/EmbeddedResource')
                assert item.attrib == {'Include':'Channel.zip'}
                assert item.findtext('LogicalName') == LOGICAL_NAME
                assert (out/'Installer'/item.attrib['Include']).read_bytes() == raw
                assert manifest['channel'] == identity(raw)
                assert not (out/'Bridge'/'Channel.zip').exists()
                assert not ET.parse(out/'Bridge'/'Bridge.csproj').findall('./ItemGroup/EmbeddedResource')
                stages[config] = {'logical_name': LOGICAL_NAME, 'channel': identity(raw),
                                  'project': identity((out/'Installer'/'Installer.csproj').read_bytes()),
                                  'state': 'input_verified_not_compiled'}
            for name, data in historical.items():
                wrong = folder/name
                wrong.write_bytes(data)
                try:
                    stage_sdk.stage(INTEGRATED, 'optimized', folder/'reject', wrong, expected['sha256'])
                except ValueError as exc:
                    assert 'Identidad ZIP' in str(exc)
                else:
                    raise AssertionError('ZIP histórico admitido')
        finally:
            stage_sdk.blob = old_blob
    return {'worker01_package_results': identity(report_path.read_bytes()),
            'integrated_revision': INTEGRATED, 'historical_resource': row,
            'historical_zip_identities': {n: identity(v) for n,v in historical.items()},
            'experimental_channel': {k: expected[k] for k in ('bytes','sha256')},
            'experimental_stages': stages, 'compiled_candidate': 'not executed',
            'operational_profile': 'not admitted or qualified'}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--integrated-root', type=Path, required=True)
    parser.add_argument('--package-results', type=Path, required=True)
    args = parser.parse_args()
    print(json.dumps(verify(args.integrated_root, args.package_results), indent=2, sort_keys=True))
