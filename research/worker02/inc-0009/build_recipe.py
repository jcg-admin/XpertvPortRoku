"""Contrasta recetas y metadatos PE sin ejecutar los originales."""
import argparse
import hashlib
import io
import json
import struct
import subprocess
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from inspect_pe import ManagedImage

BASE = '1c03939ffd9e06398843fd80c1218ef7a98b277f'
FILES = {'Installer': 'XuperTV-Instalador.exe',
         'Bridge': 'XuperTV-Puente-PC.exe'}
CHANNEL = 'XuperTV Roku vmanguangua fixed'


def sha(data):
    return hashlib.sha256(data).hexdigest()


def git(*args, root=ROOT):
    return subprocess.check_output(['git', '-C', str(root), *args])


def blob(revision, path, root=ROOT):
    return git('show', revision + ':' + path, root=root)


def identity(data):
    return {'bytes': len(data), 'sha256': sha(data)}


def inspect(data):
    """Lee sólo encabezados y tablas ya interpretadas por ManagedImage."""
    image = ManagedImage(data)
    pe = image.pe
    opt = pe + 24
    directory = lambda i: [image.u32(opt + 96 + i * 8),
                           image.u32(opt + 100 + i * 8)]
    clr = image.offset(directory(14)[0])
    meta = image.offset(image.u32(clr + 8))
    sections = {}
    start = opt + image.u16(pe + 20)
    for i, (_, _, size, offset) in enumerate(image.sections):
        name = data[start + 40*i:start + 40*i + 8].rstrip(b'\0').decode()
        sections[name] = sha(data[offset:offset + size])
    entry = image.u32(clr + 20)
    # El nombre del punto de entrada se obtiene del registro MethodDef;
    # no se recorre ni se vuelve a cualificar la población de cuerpos CIL.
    rid = entry & 0xffffff
    assert entry >> 24 == 6 and 1 <= rid <= image.rows[6]
    row = image.method_start + (rid-1)*image.method_size
    name_ix = int.from_bytes(data[row+8:row+8+image.str_size], 'little')
    strings, size = image.streams['#Strings']
    assert name_ix < size
    name = data[strings+name_ix:data.index(0, strings+name_ix)].decode()
    return {**identity(data), 'machine': image.u16(pe + 4),
            'coff_flags': image.u16(pe + 22), 'timestamp': image.u32(pe + 8),
            'magic': image.u16(opt), 'linker': list(data[opt+2:opt+4]),
            'subsystem': image.u16(opt + 68), 'dll_flags': image.u16(opt + 70),
            'certificate_bytes': directory(4)[1], 'debug_directory': directory(6),
            'clr_flags': image.u32(clr + 16), 'entry_token': f'{entry:08x}',
            'entry_name': name, 'runtime': data[meta+16:meta+16+image.u32(meta+12)].rstrip(b'\0').decode(),
            'methods': image.rows[6], 'assembly_refs': image.rows.get(35, 0),
            'manifest_resources': image.rows.get(40, 0),
            'clr_resource_directory': list(image.resources), 'sections': sections}


def report(revision, reference_root, reference_revision):
    profile = json.loads(blob(revision, 'build/profile.json'))
    historical = json.loads(blob(BASE, 'research/runs/exec04/rebuild.json'))
    comparisons = json.loads(blob(BASE, 'research/runs/exec05/optimized.json'))
    result = {'baseline': BASE, 'input_revision': revision,
              'integrated_revision': reference_revision, 'artifacts': {},
              'experimental_profile': profile,
              'historical_qualification': comparisons['id'],
              'input_parity': {}, 'limits': [
                  'PE headers and entry metadata read from original bytes, no executable loaded',
                  'assembly identity, references and CIL evidence reused from EXEC04',
                  'compiler exact version, original flags and projects not established',
                  'experimental recipe not historical; no new build or N4/N5']}
    for path in ['build/profile.json', 'build/candidates.py', 'global.json',
                 *[f'{CHANNEL}/installer/XuperTv{k}.cs' for k in FILES]]:
        left = blob(revision, path)
        right = blob(reference_revision, path, reference_root)
        result['input_parity'][path] = {'local': identity(left), 'integrated': identity(right),
                                         'identical': left == right}
    for key, filename in FILES.items():
        data = blob(BASE, filename)
        # Comparar identidad con el blob histórico y su informe ya preservado.
        pe = inspect(data)
        old = historical[key]['historical']
        assert pe['sha256'] == old['sha256']
        for current, prior in [('machine', 'machine'), ('coff_flags', 'flags'),
                               ('magic', 'magic'), ('timestamp', 'timestamp'),
                               ('subsystem', 'subsystem'), ('certificate_bytes', 'certificate_bytes'),
                               ('sections', 'sections')]:
            assert pe[current] == old['pe'][prior], (key, current)
        assert pe['clr_flags'] == old['clr']['flags']
        assert pe['runtime'] == old['clr']['runtime']
        assert pe['methods'] == old['metrics']['methods']
        assert pe['assembly_refs'] == len(old['clr']['references'])
        assert pe['manifest_resources'] == len(old['resources'])
        resource = None
        if pe['manifest_resources']:
            payload = ManagedImage(data).single_resource()
            names = ['XuperTV-v3-fixed.zip', 'XuperTV-vManguangua-fixed.zip']
            matches = {n: payload == blob(BASE, n) for n in names}
            assert matches == {names[0]: False, names[1]: True}
            with zipfile.ZipFile(io.BytesIO(payload)) as zf:
                assert zf.testzip() is None
                fields = dict(line.split('=', 1) for line in
                              zf.read('manifest').decode().splitlines() if '=' in line)
            resource = {**identity(payload), 'equal_originals': matches,
                        'logical_name_recorded': list(old['resources']),
                        'version': '.'.join(fields[k+'_version'] for k in ('major', 'minor', 'build'))}
        refs = profile['shared'] + profile[key]
        observed_refs = [r.split('@')[0] for r in old['clr']['references']]
        result['artifacts'][key] = {'original': filename,
            'original_git_blob': git('rev-parse', BASE+':'+filename).decode().strip(),
            'direct_metadata': pe, 'recorded_assembly': old['clr']['assembly'],
            'recorded_mvid': old['clr']['mvid'], 'recorded_entry': old['clr']['entry'],
            'recorded_refs': old['clr']['references'], 'recorded_cil_metrics': old['metrics'],
            'resource': resource, 'experimental': {
                'assembly': key, 'version': profile['version']+'.0',
                'explicit_references': refs,
                'explicit_not_observed_in_original': sorted(set(refs)-set(observed_refs)),
                'options': profile['options'], 'optimization': profile['profiles'],
                'historical_build_recipe_unknown': True}}
    return result


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--revision', required=True)
    parser.add_argument('--reference-root', type=Path, required=True)
    parser.add_argument('--reference-revision', required=True)
    args = parser.parse_args()
    print(json.dumps(report(args.revision, args.reference_root,
                            args.reference_revision), indent=2, ensure_ascii=False))
