"""Genera dos fuentes adaptadas y registra las sustituciones; no ejecuta C#."""
import argparse
import hashlib
import json
import subprocess
import sys
import zipfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path.insert(0, str(HERE.parent / 'inc-0011'))
from prepare_listener import SOURCE, OLD, NEW

INSTALLER = 'XuperTV Roku vmanguangua fixed/installer/XuperTvInstaller.cs'
QUEUE = b'ThreadPool.QueueUserWorkItem(_ => HandleClient(client));'
OBSERVE = b'NativeCallbackProbe.Dispatch(_ => HandleClient(client), client, this);'
SHOWN = b'this.Shown += (s, e) => CheckGitHubUpdate(false);'
CONTROL = b'this.Shown += (s, e) => NativeEntryProbe.OnShown(this);'
LOAD = b'LoadSavedConfig();'
SKIP_LOAD = '/* fixture: no lectura de configuración local */'.encode('utf-8')


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def prepare(revision, dest):
    dest.mkdir(parents=True, exist_ok=False)
    result = {'revision':revision, 'compiled':False, 'executed':False,
              'runtime':'Windows net48 STA, usuario descartable, red aislada; watchdog externo por proceso',
              'limits':['No equivalencia de identidad generada histórica por nombre/token.',
                        'Sin OTA, lectura de configuración, acción de dispositivo o binding productivo.',
                        'Control de callback adaptado; no acredita dispatch sin instrumentación.'], 'products':{}}
    for filename, path, replacements, harness in [
        ('XuperTvBridge.cs', SOURCE, [(OLD,NEW),(QUEUE,OBSERVE)], 'NativeCallbackProbe.cs'),
        ('XuperTvInstaller.cs', INSTALLER, [(LOAD,SKIP_LOAD),(SHOWN,CONTROL)], 'NativeEntryProbe.cs')]:
        raw = subprocess.check_output(['git','-C',str(ROOT),'show',revision+':'+path])
        adapted = raw
        for old,new in replacements:
            if adapted.count(old) != 1:
                raise ValueError('Preimagen no coincide: '+path)
            adapted = adapted.replace(old,new)
        (dest/filename).write_bytes(adapted)
        harness_raw = (HERE/harness).read_bytes()
        (dest/harness).write_bytes(harness_raw)
        result['products'][filename] = {'path':path, 'preimage_sha256':sha(raw),
            'adapted_sha256':sha(adapted),'harness':harness,'harness_sha256':sha(harness_raw),
            'substitutions': [[a.decode(),b.decode()] for a,b in replacements]}
    resource = dest / "Channel.zip"
    with zipfile.ZipFile(resource, "w", compression=zipfile.ZIP_STORED) as archive:
        info = zipfile.ZipInfo("manifest", (1980, 1, 1, 0, 0, 0))
        archive.writestr(info, b"build_version=50\n")
    result["fixture_resource"] = {"logical_name":"XuperTV-v3-fixed.zip",
        "sha256":sha(resource.read_bytes()), "bytes":resource.stat().st_size,
        "purpose":"STA synthetic resource only; not an authorized channel build"}
    return result


if __name__ == '__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('revision'); parser.add_argument('dest',type=Path)
    args=parser.parse_args()
    print(json.dumps(prepare(args.revision,args.dest),indent=2,sort_keys=True,ensure_ascii=False))
