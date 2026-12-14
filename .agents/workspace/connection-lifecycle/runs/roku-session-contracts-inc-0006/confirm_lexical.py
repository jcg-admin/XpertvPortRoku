"""Contrasta el corpus adjudicado sin modificar los fixtures históricos."""
import hashlib
import importlib.util
import json
from pathlib import Path
import re
import subprocess
import sys


ROOT = Path(__file__).resolve().parents[3]
CORPUS = ROOT / 'research/worker01/inc-0005/wire-vectors.json'
CORPUS_SHA = '23ed1e98338c14338e7b0359bed555c68a7663306da8422a0a547b343f3e61b8'
LEXICAL_SHA = '96d1ec259122099a3d1f4ea7998a85c5cc65d8d5dd9c8fbc0d3aaa69db1e38ff'
INTEGRATED = '5226f7086dcd326a97fde60db22d563aedbdc8da'


def load_module(path):
    spec = importlib.util.spec_from_file_location('historical', path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def main(reference):
    assert subprocess.check_output(['git', '-C', str(reference), 'rev-parse',
                                    'HEAD'], text=True).strip() == INTEGRATED
    directory = reference / 'research/worker02/inc-0005'
    lexical = directory / 'lexical-vectors.json'
    corpus = CORPUS.read_bytes()
    assert hashlib.sha256(corpus).hexdigest() == CORPUS_SHA
    assert hashlib.sha256(lexical.read_bytes()).hexdigest() == LEXICAL_SHA
    # Reutilizar exactamente el verificador W02, no crear otro codec.
    print(subprocess.check_output(
        [sys.executable, '-B', str(directory / 'check_lexical_vectors.py'),
         str(CORPUS)], text=True), end='')
    # El verificador previo W01 pierde el signo de -0 al deserializar.
    historical = load_module(CORPUS.with_name('verify_wire_vectors.py'))
    source = json.loads(corpus)['canonicalization'][0]['raw_json']
    raw = re.sub(r'("startSec"\s*:\s*)0(?=\s*[,}])',
                 lambda m: m[1] + '-0', source, count=1)
    parsed = historical.strict_load(raw)
    historical.validate_payload(parsed)
    assert parsed['startSec'] == 0
    assert historical.canonical_fixture(parsed) == historical.canonical_fixture(
        historical.strict_load(source))
    print('LX-09 historical W01 accepted as 0; lexical gate required')
    # La observación de Node demuestra pérdida de forma léxica, no Roku.
    out = subprocess.check_output(['node', '-e',
        'console.log(JSON.stringify(["0","-0","1","1.0","1e0"].map('
        's=>[s,JSON.stringify(JSON.parse(s))])))'], text=True)
    actual = json.loads(out)
    assert actual == [["0", "0"], ["-0", "0"], ["1", "1"],
                      ["1.0", "1"], ["1e0", "1"]]
    print('Node parse/stringify:', json.dumps(actual))
    print('Reference confirmation only; no production codec executed.')


if __name__ == '__main__':
    main(Path(sys.argv[1]).resolve())
