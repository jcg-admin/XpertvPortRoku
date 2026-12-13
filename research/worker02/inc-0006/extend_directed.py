"""Extiende BridgeDirected existente sólo con la frontera léxica cruda."""
import argparse
import base64
import hashlib
import importlib.util
import json
from pathlib import Path
import re

HERE = Path(__file__).resolve().parent


def sha(data):
    return hashlib.sha256(data).hexdigest()


def generate(output, corpus):
    raw_corpus = corpus.read_bytes()
    assert sha(raw_corpus) == '23ed1e98338c14338e7b0359bed555c68a7663306da8422a0a547b343f3e61b8'
    old = HERE.parent/'inc-0003/prepare_directed.py'
    spec = importlib.util.spec_from_file_location('prior_directed', old)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    result = mod.generate(output)
    source = json.loads(raw_corpus)['canonicalization'][0]['raw_json']
    cases = json.loads((HERE.parent/'inc-0005/lexical-vectors.json').read_text())['cases']
    inputs = []
    for c in cases:
        value = re.sub(r'("startSec"\s*:\s*)0(?=\s*[,}])',lambda m:m[1]+c['token'],source,count=1)
        assert value != source or c['token']=='0'
        key, expected = next(iter(c['expected'].items()))
        inputs.append((c['id'], value.encode(), f'{key}:{expected}'))
    invalid = source.encode().replace(b'Caf',b'\xffaf',1)
    assert invalid != source.encode()
    inputs.append(('LX-13',invalid,'reject:invalid_utf8'))
    duplicate = source.replace('"startSec":0','"startSec":0,"startSec":1',1)
    if duplicate == source:
        duplicate = re.sub(r'("startSec"\s*:\s*)0',r'\g<1>0,"startSec":1',source,count=1)
    assert duplicate != source
    inputs.append(('DUP-STARTSEC',duplicate.encode(),'reject:duplicate_key'))
    p = output/'BridgeDirected.cs'
    before = p.read_text()
    point = '    void DirectAudio(string fixture, string audioFixture) {'
    assert before.count(point)==1
    calls = '\n'.join(f'        RawProbe("{id}", "{base64.b64encode(raw).decode()}", "{expected}");' for id,raw,expected in inputs)
    extension = (HERE/'raw_cases.cs.txt').read_text()+'\n    void DirectRaw() {\n'+calls+'\n    }\n'
    extended = before.replace(point,extension+point).replace('            DirectAudio(fixture, audioFixture);','            DirectRaw();\n            DirectAudio(fixture, audioFixture);',1)
    assert extended.count('DirectRaw();')==1
    p.write_text(extended)
    return {'base':result,'extended_sha256':sha(p.read_bytes()),'inputs':[{'id':id,'sha256':sha(raw),'expected':expected} for id,raw,expected in inputs],'scope':'actual ReadHttpRequest extracted + test-only lexical oracle; not product validation, compiler absent; no session execution', 'compiled':False,'executed':False}


if __name__=='__main__':
    parser=argparse.ArgumentParser(); parser.add_argument('--output',type=Path,required=True); parser.add_argument('--corpus',type=Path,required=True)
    args=parser.parse_args(); print(json.dumps(generate(args.output,args.corpus),indent=2))
