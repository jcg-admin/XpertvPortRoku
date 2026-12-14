"""Conciliar D desde objetos Git, sin ejecutar sus binarios ni sus scripts."""
from collections import Counter
import contextlib
import io
import json
import os
from pathlib import Path
import subprocess
import tempfile
from unittest.mock import patch
import zipfile

import dnfile
from dncil.cil.body.reader import read_method_body_from_bytes

import decompile
from decompile import PRIVATE, require, sha
from managed import FILES, ROOT, inspect, compare, digest, Metadata
from packages import inventory, summary, CHANNEL, REFERENCES
from rebuild import compile_view

D = '3c40d67900dc63969b6144611c33dfb6d30b9a0f'
C = '8d59c27ed385af220010ad872e6efe502d9154a1'
RUNS = ROOT / 'research/runs'


def git(*args):
    return subprocess.check_output(['git', *args], cwd=ROOT)


def blob(name, revision=D):
    return git('show', revision + ':' + name)


def delta(before, after):
    return dict(removed=sorted(before.keys() - after.keys()),
                added=sorted(after.keys() - before.keys()),
                changed=sorted(k for k in before.keys() & after.keys() if before[k] != after[k]))


def contract(model):
    return dict(types=model['types'], constants=model['constants'], resources=model['resources'],
                fields={n + '::' + f: True for n, t in model['types'].items() for f in t['fields']},
                properties=Counter(model['properties']), events=Counter(model['events']),
                references=Counter(model['clr']['references']),
                calls={name: m['calls'] for name, m in model['methods'].items() if m['calls']})


def relative(model, target):
    a, b = contract(model), contract(target)
    changes = compare(model, target)
    return dict(input=model['sha256'], methods=changes, counts=Counter(changes['shared'].values()),
                **{k: delta(a[k], b[k]) for k in a})


def strings(path, application=False):
    model = Metadata(dnfile.dnPE(str(path)))
    return Counter(model.resolve(op.operand)
                   for method in model.t.MethodDef if method.Rva
                   if not application or not model.name(method).startswith('<>f__AnonymousType')
                   for op in read_method_body_from_bytes(model.pe.get_data(method.Rva)).instructions
                   if op.mnemonic == 'ldstr'
                   if not application or model.resolve(op.operand) != digest(b''))


def signatures(model):
    return {m: True for m in model['methods'] if '<' not in m.split('(')[0]}


def api(model):
    calls = Counter()
    for m in model['methods'].values():
        for _, target, n in m['calls']:
            if target.startswith('System.'):
                calls[target] += n
    return calls


def compile_source(work, key, target, revision):
    name = 'XuperTv' + key + '.cs'
    source = CHANNEL.name + '/installer/' + name
    (work / name).write_bytes(blob(source, revision))
    compiler = Path(os.environ['DOTNET_ROOT']) / 'sdk/8.0.428/Roslyn/bincore/csc.dll'
    args = ['-nologo', '-noconfig', '-nostdlib+', '-target:winexe', '-platform:anycpu',
            '-deterministic+', '-debug-', '-langversion:5', '-optimize+']
    with zipfile.ZipFile(os.environ['XPR_NET48']) as refs:
        for ref in target['clr']['references']:
            lib = ref.split('@')[0] + '.dll'
            (work / lib).write_bytes(refs.read('build/.NETFramework/v4.8/' + lib))
            args.append('-r:' + lib)
    if key == 'Installer':
        args.append('-resource:' + REFERENCES[0] + ',' + REFERENCES[0])
    out = work / 'roslyn' / FILES[key]
    out.parent.mkdir(exist_ok=True)
    args.extend(['-out:roslyn/' + out.name, name])
    run = compile_view(work, compiler, args, key)
    require(run['exit'] == 0, str(run))
    built = inspect(out)
    return dict(source=sha(work / name), compiler=sha(compiler), args=args, **run,
                to_D=relative(built, target), api=delta(api(built), api(target)),
                strings=delta(strings(out), strings(work / FILES[key])),
                signatures=delta(signatures(built), signatures(target)),
                nonempty_application_strings=delta(strings(out, True), strings(work / FILES[key], True)))


def package(path):
    entries = inventory(path)
    with zipfile.ZipFile(path) as z:
        versions = dict(line.split('=', 1) for line in z.read('manifest').decode('utf-8-sig').splitlines()
                        if '_version=' in line)
        layout = {i.filename: [i.compress_type, i.compress_size, i.date_time, i.external_attr,
                               i.flag_bits, i.create_system] for i in z.infolist()}
    return dict(**summary(path, entries), versions=versions, layout=layout, order=list(layout),
                content={n: v for n, v in entries.items() if not n.endswith('/')})


def packages(work):
    prefix = CHANNEL.name + '/'
    members = git('ls-tree', '-rz', '--name-only', D, '--', CHANNEL.name).decode().split('\0')
    tree = {}
    for member in members:
        n = member[len(prefix):]
        if n == 'manifest' or n.startswith(('source/', 'components/', 'images/', 'rsc/')):
            data = blob(member)
            tree[n] = (len(data), digest(data))
    results = {}
    for name in REFERENCES:
        old, new = package(ROOT / name), package(work / name)
        results[name] = dict(B=old['sha256'], D=new, B_versions=old['versions'],
                             B_layout=delta(old['layout'], new['layout']),
                             same_order=old['order'] == new['order'],
                             B_content=delta(old['content'], new['content']),
                             D_tree_to_zip=delta(tree, new['content']))
    return results


def main():
    os.umask(0o077)
    PRIVATE.mkdir(exist_ok=True)
    require(sha(Path(os.environ['XPR_NET48'])) == decompile.EXPECTED, 'net48')
    baseline = json.loads((RUNS / 'managed.json').read_text())['historical']
    rebuilt = json.loads((RUNS / 'exec04/rebuild.json').read_text())
    candidate = ROOT / 'dist/experimental' / (C + '-optimized')
    manifest = json.loads((ROOT / 'build/manifests' / candidate.name / 'build-manifest.json').read_text())
    result = dict(external=D, candidate=C, assemblies={})
    with tempfile.TemporaryDirectory(dir=PRIVATE) as folder:
        work = Path(folder)
        for name in (*FILES.values(), *REFERENCES):
            (work / name).write_bytes(blob(name))
        result['packages'] = packages(work)
        models = {k: inspect(work / n) for k, n in FILES.items()}
        registry = work / 'research/runs/managed.json'
        registry.parent.mkdir(parents=True)
        registry.write_text(json.dumps(dict(historical=models)))
        for key, name in FILES.items():
            model = models[key]
            require(sha(ROOT / name) == baseline[key]['sha256'], 'B ' + name)
            src = CHANNEL.name + '/installer/XuperTv' + key + '.cs'
            exe = key + '.exe'
            require(sha(candidate / exe) == manifest['artifacts'][exe]['sha256'], 'C ' + exe)
            require(digest(blob(src, C)) == manifest['sources'][src]['sha256'], 'C ' + src)
            with patch.object(decompile, 'ROOT', work), contextlib.redirect_stdout(io.StringIO()) as log:
                decompile.recover(key)
            br_hash = rebuilt[key]['12-optimized']['sha256']
            br = next(p for p in PRIVATE.glob('rebuild-*/' + key + '/12-optimized/' + name)
                      if sha(p) == br_hash)
            result['assemblies'][key] = dict(
                inventory=model, recovery=json.loads(log.getvalue()),
                B=relative(baseline[key], model), BR=relative(inspect(br), model),
                C=relative(inspect(candidate / (key + '.exe')), model),
                C_source=digest(blob(src, C)),
                D_source=compile_source(work, key, model, D))
        result['aliases'] = sha(work / REFERENCES[0]) == sha(work / REFERENCES[1])
        result['embedded'] = {n: models['Installer']['resources'][REFERENCES[0]][1] == sha(work / n)
                              for n in REFERENCES}
    require(result['aliases'] and all(result['embedded'].values()), 'ZIP D')
    for package_info in result['packages'].values():
        require(not any(package_info['D_tree_to_zip'].values()), 'árbol D')
    for key, entry in result['assemblies'].items():
        bodies = entry['inventory']['metrics']['bodies']
        require(entry['B']['counts'] == {'same_bytes': bodies}, 'CIL ' + key)
        require(sum(m['represented'] for m in entry['recovery']['methods'].values()) == bodies,
                'ILSpy ' + key)
        for test in ('signatures', 'nonempty_application_strings'):
            require(not any(entry['D_source'][test].values()), test + ' ' + key)
    print(json.dumps(result, sort_keys=True, indent=2))


if __name__ == '__main__':
    main()
