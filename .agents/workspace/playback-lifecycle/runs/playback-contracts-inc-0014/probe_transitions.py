"""Ejecuta rutinas existentes de transporte y menú con dobles delimitados."""
import argparse
import hashlib
import importlib.util
import json
from pathlib import Path
import re
import subprocess

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
CHANNEL = 'XuperTV Roku vmanguangua fixed/'
SPEC = importlib.util.spec_from_file_location(
    'media', HERE.parent / 'inc-0010/prepare_media_probes.py')
MEDIA = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MEDIA)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def git(repo, *args):
    return subprocess.check_output(['git', '-C', str(repo), *args])


def source(repo, path, revision):
    return (repo / path).read_bytes() if revision == 'worktree' else git(
        repo, 'show', revision + ':' + path)


def extract(raw, names):
    return b'\n\n'.join(MEDIA.routine(raw, n) for n in names)


def prepare(repo, revision, out):
    out.mkdir(parents=True, exist_ok=False)
    paths = [CHANNEL + 'components/5ac93.brs',
             CHANNEL + 'components/Tasks/TsAudioProxy.brs',
             CHANNEL + 'source/d29a3.brs', CHANNEL + 'source/b540f.brs']
    player, proxy, util, misc = [source(repo, p, revision) for p in paths]
    # Reutilizar las rutinas del parser y el arnés de transporte ts_proxy.py.
    proxy_names = ('StreamAndPatch', 'SendBytesNonBlocking', 'ScanAndPatchChunk',
                   'ParsePatPmtPid', 'PatchPmtPacket', 'ValidDescriptors',
                   'IsAudioEs', 'ExtractIso639Lang', 'ProxyAudioPenalty',
                   'BuildMpeg2CrcTable', 'ComputeMpeg2Crc32', 'LongToInt')
    transport = extract(proxy, proxy_names).replace(
        b'workBuf = CreateObject("roByteArray")', b'workBuf = []')
    old = (repo / 'research/ts_proxy.py').read_text()
    helpers = old.split('MOCK = """', 1)[1].split('sub Main()', 1)[0]
    # Send se sustituye para observar la frontera real de cada bloque.
    helpers = helpers[:helpers.index('function writeChunk(')]
    helpers += (HERE / 'transport-harness.brs.txt').read_text()
    fixtures = {'forward': HERE.parent / 'inc-0011/audio-originals/forward.ts',
                'reverse': HERE.parent / 'inc-0011/audio-originals/reverse.ts',
                'remaining': HERE.parent / 'inc-0012/audio-originals/remaining.ts'}
    raw = {n: p.read_bytes()[:564] for n, p in fixtures.items()}
    arrays = ''.join(MEDIA.array(n, data) for n, data in raw.items())
    transport += b'\n\n' + helpers.replace('FIXTURE_ARRAYS', arrays).encode()
    (out / 'transport.brs').write_bytes(transport)
    names = ('GetAudioChoices', 'ApplyAudioChoice', 'OnTsProxyTracks',
             'OnAvailableAudioTracks', 'AutoSelectSpanishAudio',
             'GetActiveAudioTrackId', 'VodVariantAudioTokens',
             'AudioTokenPenalty', 'CurPos', 'LangName', 'SingleLangName',
             'VodVariantLabel', 'RenderPlayerMenu', 'HandleMenuKey',
             'ApplySubItemChoice', 'GetSubListForMode', 'QuickCycleRow',
             'BuildPlayerMenuRows', 'ActiveLabelOf', 'GetSubChoices',
             'GetQualityChoices', 'VodQualityShort', 'VodQualityOptionLabel',
             'VodTrackHeight', 'VodTrackNumber', 'GetSubCfgChoices',
             'ScreenFormats', 'SubSizeConfigs', 'ClosePlayerMenu')
    # Algunas utilidades se definen en el script común.
    bodies = []
    for name in (*names, 'SafeStr', 'Tern', 'AudioMenuKey', 'AudioKeyPart'):
        for src in (player, util, misc):
            try:
                bodies.append(MEDIA.routine(src, name))
                break
            except ValueError:
                continue
        else:
            if name not in ('AudioMenuKey', 'AudioKeyPart'):
                raise ValueError(name)
    # Los dobles originales de nodo/evento y las muestras de inventario se conservan.
    prior = (HERE.parent / 'inc-0012/programs/audio-choice.brs').read_bytes()
    for name in ('ForwardJson', 'ReverseJson', 'RemainingJson'):
        bodies.append(MEDIA.routine(prior, name))
    old_harness = (HERE.parent / 'inc-0012/player-harness.brs.txt').read_text()
    old_harness = old_harness[:old_harness.index('sub ShowCase(')]
    old_harness = re.sub(r'(?ms)^sub RenderPlayerMenu\(\).*?^end sub\n', '', old_harness)
    # El nodo visual y sus operaciones son dobles; la construcción de listas,
    # cursor, renderizado y aplicación son las rutinas productivas.
    menu = b'\n\n'.join(bodies) + b'\n' + old_harness.encode() + b'\n'
    menu += (HERE / 'menu-harness.brs.txt').read_bytes()
    (out / 'menu.brs').write_bytes(menu)
    manifest = {'revision': revision, 'sources': {p: sha(b) for p, b in zip(paths, (player, proxy, util, misc))},
                'programs': {n: sha((out / n).read_bytes()) for n in ('transport.brs', 'menu.brs')},
                'fixtures': {n: {'sha256': sha(p.read_bytes()), 'prefix_sha256': sha(raw[n])} for n,p in fixtures.items()}}
    (out / 'manifest.json').write_text(json.dumps(manifest, indent=2, sort_keys=True)+'\n')


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('repo', type=Path)
    p.add_argument('revision')
    p.add_argument('output', type=Path)
    args = p.parse_args()
    prepare(args.repo, args.revision, args.output)


if __name__ == '__main__':
    main()
