"""Genera pruebas de métodos mantenibles; sin invocar modelos Python."""
import argparse
import hashlib
import importlib.util
import json
from pathlib import Path
import re

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
SOURCE = ROOT / 'XuperTV Roku vmanguangua fixed/installer'


def digest(data):
    return hashlib.sha256(data).hexdigest()


def generate(out):
    out.mkdir(parents=True, exist_ok=True)
    prior = HERE.parent / 'inc-0002/prepare_bridge_probe.py'
    spec = importlib.util.spec_from_file_location('prior_probe', prior)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    source = (SOURCE / 'XuperTvBridge.cs').read_text()
    body = source[source.index('        private sealed class AudioTrack'):
                  source.index('        private void BtnFirewall_Click(')]
    header = mod.HEADER[:mod.HEADER.index('    void BeforeResponse()')]
    edits = {
        'long owner = KillActiveStream();':
            'BeforeAdmission(title); long owner = KillActiveStream();',
        'SendJson(ns, 200, okJson);':
            'BeforeResponse(title); SendJson(ns, 200, okJson);',
        'Path.Combine(Path.GetTempPath(), "XuperTvBridge")': 'fixtureRoot',
    }
    for old, new in edits.items():
        assert body.count(old) == 1, old
        body = body.replace(old, new)
    bridge = header + body + (HERE / 'bridge_cases.cs.txt').read_text()
    installer = (SOURCE / 'XuperTvInstaller.cs').read_text()
    methods = []
    for name in ('PostPluginInstall', 'BuildDigestHeader', 'ParseDigestParam', 'Md5Hex'):
        start = re.search(r'^        private \S+ ' + name + r'\(', installer, re.M).start()
        end = installer.index('\n        }', start) + len('\n        }')
        methods.append(installer[start:end])
    inst = ('using System; using System.IO; using System.Net; using System.Text;\n'
            'using System.Text.RegularExpressions; using System.Security.Cryptography;\n'
            'class LocalInstaller {\n' + '\n'.join(methods) + '\n' +
            (HERE / 'installer_cases.cs.txt').read_text())
    result = {}
    for name, text, source_name in [('BridgeDirected', bridge, 'XuperTvBridge.cs'),
                                    ('InstallerDirected', inst, 'XuperTvInstaller.cs')]:
        (out / (name + '.cs')).write_text(text)
        result[name] = {'source_sha256': digest((SOURCE / source_name).read_bytes()),
                        'generated_sha256': digest(text.encode()), 'compiled': False,
                        'executed': False}
    result['boundary'] = 'actual extracted methods; CoreCLR serializer/UI shims; not native Windows; only loopback'
    result['bridge_edits'] = edits
    return result


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    print(json.dumps(generate(args.output), ensure_ascii=False, indent=2))
