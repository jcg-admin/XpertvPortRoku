"""Extiende la generación anterior con el consumidor OTA aislado en loopback."""
import argparse
import hashlib
import importlib.util
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
SOURCE = ROOT / 'XuperTV Roku vmanguangua fixed/installer/XuperTvInstaller.cs'


def sha(data):
    return hashlib.sha256(data).hexdigest()


def generate(out):
    previous = HERE.parent / 'inc-0003/prepare_directed.py'
    spec = importlib.util.spec_from_file_location('directed', previous)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    result = mod.generate(out)
    source = SOURCE.read_text()
    before = source[source.index('        private long packageEpoch;'):
                    source.index('        private void BtnScan_Click(')]
    body = before
    edits = {'ThreadPool.QueueUserWorkItem(_ =>': 'RunWorker(() =>',
             'Path.Combine(Path.GetTempPath(), "XuperTV-GitHub-v"':
             'Path.Combine(fixtureRoot, "XuperTV-GitHub-v"'}
    for old, new in edits.items():
        assert body.count(old) == 1, old
        body = body.replace(old, new)
    code = ('using System; using System.Collections.Generic; using System.IO;\n'
            'using System.Net; using System.Text; using System.Text.RegularExpressions;\n'
            'class InstallerUpdateDirected {\n' + body +
            (HERE / 'installer_update_cases.cs.txt').read_text())
    (out/'InstallerUpdateDirected.cs').write_text(code)
    result['InstallerUpdateDirected'] = {
        'source_sha256': sha(SOURCE.read_bytes()),
        'preimage_sha256': sha(before.encode()),
        'generated_sha256': sha(code.encode()), 'edits': edits,
        'compiled': False, 'executed': False,
        'boundary': 'real method bodies, loopback endpoints, synchronous worker shim, queued owner; not WinForms'}
    return result


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('output', type=Path)
    print(json.dumps(generate(parser.parse_args().output), indent=2))
