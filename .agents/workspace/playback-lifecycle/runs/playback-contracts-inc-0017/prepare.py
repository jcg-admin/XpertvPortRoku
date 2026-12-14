"""Materializa variantes nuevas a partir de rutinas del padre auténtico."""
import hashlib
import importlib.util
import json
from pathlib import Path
import sys
import tempfile

HERE = Path(__file__).resolve().parent
PARENT = '879f411af34c5d1b4499fae82e9bdba234f2c174'
OLD = HERE.parent / 'inc-0016'


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def build(repo, dest):
    spec = importlib.util.spec_from_file_location('previous', OLD/'prepare.py')
    prev = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(prev)
    prev.PARENT = PARENT
    dest.mkdir(parents=True, exist_ok=False)
    with tempfile.TemporaryDirectory() as tmp:
        base = Path(tmp)/'base'
        prev.build(repo, base)
        manifest = json.loads((base/'manifest.json').read_text())
        for name in ('seek', 'task', 'barrier', 'transport'):
            raw = (base/(name+'.brs')).read_bytes()
            fixture = (HERE/(name+'-main.brs.txt')).read_bytes()
            if name == 'barrier':
                raw = raw.replace(prev.MEDIA.routine(raw,'ReadIndexAtBarrier'), b'')
            if name == 'transport':
                arrays = b''.join(prev.MEDIA.array(n,(HERE.parent/p).read_bytes()[:564]).encode() for n,p in [('forward','inc-0011/audio-originals/forward.ts'),('reverse','inc-0011/audio-originals/reverse.ts'),('remaining','inc-0012/audio-originals/remaining.ts')])
                fixture = fixture.replace(b'    FIXTURE_ARRAYS',arrays)
                raw = raw.replace(prev.MEDIA.routine(raw,'writeObserved'),(HERE/'send.brs.txt').read_bytes())
                raw = raw.replace(b'partial as Boolean',b'failAt as Integer').replace(b'partial:partial',b'failAt:failAt')
                raw = raw.replace(b'id:"end",consumed:',b'id:"end",failAt:failAt,consumed:')
            oldmain = prev.MEDIA.routine(raw,'Main')
            raw = raw.replace(oldmain, fixture)
            (dest/(name+'.brs')).write_bytes(raw.rstrip(b'\r\n')+b'\n')
        manifest['programs'] = {p.name:sha(p.read_bytes()) for p in sorted(dest.glob('*.brs'))}
        manifest['new_substitutions'] = ['Main new scenarios only', 'barrier: injected ABA/index change/retirement, no native scheduling claim', 'transport: failure on selected send call, no actual network']
        manifest['new_fixtures'] = {p.name:sha(p.read_bytes()) for p in sorted(HERE.glob('*.brs.txt'))}
        (dest/'manifest.json').write_text(json.dumps(manifest,indent=2,sort_keys=True)+'\n')


if __name__ == '__main__':
    build(Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve())
