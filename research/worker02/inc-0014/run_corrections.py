"""Reutiliza los cuerpos y contratos dirigidos con sustituciones de fixture explícitas."""
import argparse
import functools
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import random
import re
import struct
import subprocess
import sys
import tempfile
import threading
import warnings
import zipfile
import io
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer, SimpleHTTPRequestHandler

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
PREVIOUS = HERE.parent
SOURCE = ROOT / 'XuperTV Roku vmanguangua fixed/installer'
PARENT = 'e32b756f287a3418198478d5692a74daa140474e'


def digest(data):
    return hashlib.sha256(data).hexdigest()


def load(path, name):
    sys.path.insert(0, str(path.parent))
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def prior(name):
    path = (SOURCE / name).relative_to(ROOT)
    return subprocess.check_output(['git', '-C', str(ROOT), 'show', PARENT + ':' + path.as_posix()]).decode()


def extract(text, start, end):
    return text[text.index(start):text.index(end)]


def replace_once(text, old, new):
    if text.count(old) != 1:
        raise ValueError('Preimagen inesperada: ' + old)
    return text.replace(old, new, 1)


def generate_bridge(root, stage, corpus):
    # El generador anterior aporta cabecera, controles y extensión léxica.
    # Se recupera su preimagen en un directorio descartable, no se modifica Git.
    old = load(PREVIOUS/'inc-0002/prepare_bridge_probe.py', 'probe_header_14')
    original = prior('XuperTvBridge.cs')
    text = original if stage == 'red' else (SOURCE/'XuperTvBridge.cs').read_text()
    body = extract(text, '        private sealed class AudioTrack', '        private void BtnFirewall_Click(')
    marker = ('long owner = KillActiveStream();' if stage == 'red' else
              'long owner = KillActiveStream(null, null, admissionEpoch);')
    body = replace_once(body, marker, 'BeforeAdmission(title); ' + marker)
    body = replace_once(body, 'SendJson(ns, 200, okJson);', 'BeforeResponse(title); SendJson(ns, 200, okJson);')
    body = replace_once(body, 'Path.Combine(Path.GetTempPath(), "XuperTvBridge")', 'fixtureRoot')
    cases = (PREVIOUS/'inc-0003/bridge_cases.cs.txt').read_text()
    cases = replace_once(cases, 'var successor = Snapshot(); admit.Set();',
        'var successor = Snapshot(); long successorEpoch; lock(procLock) successorEpoch = sessionEpoch; admit.Set();')
    cases = replace_once(cases, 'var current = Snapshot();',
        'var current = Snapshot(); long currentEpoch; lock(procLock) currentEpoch = sessionEpoch;')
    cases = replace_once(cases, 'Retired(current);', '''Retired(current);
            Check(delayed == 409 && current.sid == successor.sid && current.dir == successor.dir &&
                  current.pid == successor.pid && currentEpoch == successorEpoch,
                  "CONTRACT F04: predecesor alteró sucesor o época");
            Pass("BR-F04");
            // Una cancelación explícita del productor vigente invalida la admisión retenida.
            admission.Reset(); admit.Reset();
            Check(Status(Finish(Begin(listener, "/session", Body(fixture,"base")))) == 200,
                  "FIXTURE: productor base");
            var baseOwner = Snapshot();
            var pending = Begin(listener, "/session", Body(fixture,"predecessor"));
            oldClient = pending.Item1; oldTask = pending.Item2;
            Check(admission.Wait(30000), "FIXTURE: barrera después de base");
            Check(Status(Finish(Begin(listener,"/stop","",baseOwner.sid))) == 200,
                  "CONTRACT: cancelación de propietario base");
            Retired(baseOwner);
            long stoppedEpoch; lock(procLock) stoppedEpoch = sessionEpoch;
            admit.Set(); int stoppedStatus = Status(Finish(pending)); oldClient = null;
            lock(procLock) Check(stoppedStatus == 409 && activeSid == null && activeDir == null &&
                activeFfmpeg == null && sessionEpoch == stoppedEpoch,
                "CONTRACT: admisión retenida revivió productor cancelado");
            Pass("BR-F04-STOP");''')
    # Las 14 entradas léxicas se reconstruyen del corpus original por el mecanismo anterior.
    import base64
    raw = corpus.read_bytes()
    if digest(raw) != '23ed1e98338c14338e7b0359bed555c68a7663306da8422a0a547b343f3e61b8':
        raise ValueError('Corpus léxico distinto')
    source = json.loads(raw)['canonicalization'][0]['raw_json']
    calls = []
    for c in json.loads((PREVIOUS/'inc-0005/lexical-vectors.json').read_text())['cases']:
        value = re.sub(r'("startSec"\s*:\s*)0(?=\s*[,}])', lambda m:m[1]+c['token'], source, count=1)
        key, expected = next(iter(c['expected'].items()))
        calls.append((c['id'],value.encode(),f'{key}:{expected}'))
    calls.append(('LX-13',source.encode().replace(b'Caf',b'\xffaf',1),'reject:invalid_utf8'))
    duplicate = re.sub(r'("startSec"\s*:\s*)0',r'\g<1>0,"startSec":1',source,count=1)
    calls.append(('DUP-STARTSEC',duplicate.encode(),'reject:duplicate_key'))
    extension = (PREVIOUS/'inc-0006/raw_cases.cs.txt').read_text()+'\n    void DirectRaw() {\n'
    extension += '\n'.join(f'        RawProbe("{i}", "{base64.b64encode(b).decode()}", "{e}");' for i,b,e in calls)+'\n    }\n'
    cases = replace_once(cases,'    void DirectAudio(string fixture, string audioFixture) {',extension+'    void DirectAudio(string fixture, string audioFixture) {')
    cases = replace_once(cases,'            DirectAudio(fixture, audioFixture);','            DirectRaw();\n            DirectAudio(fixture, audioFixture);')
    header = old.HEADER[:old.HEADER.index('    void BeforeResponse()')]
    code = header + body + cases
    path = root/'BridgeDirected.cs'; path.write_text(code)
    return {'source_sha256':digest(text.encode()),'generated_sha256':digest(code.encode()),
            'boundary':'CoreCLR serializer/UI shims, barriers before admission and response; local loopback'}


def generate_update(root, stage):
    text = prior('XuperTvInstaller.cs') if stage == 'red' else (SOURCE/'XuperTvInstaller.cs').read_text()
    body = extract(text,'        private long packageEpoch;','        private void BtnScan_Click(')
    body = replace_once(body,'ThreadPool.QueueUserWorkItem(_ =>','RunWorker(() =>')
    body = replace_once(body,'Path.Combine(Path.GetTempPath(), "XuperTV-GitHub-v"','Path.Combine(fixtureRoot, "XuperTV-GitHub-v"')
    cases = (PREVIOUS/'inc-0008/installer_update_cases.cs.txt').read_text()
    if stage != 'red':
        # Solo los dobles admiten HTTP loopback, no se cambia la política productiva.
        body = replace_once(body,'uri.Scheme == Uri.UriSchemeHttps &&',
            'uri.Scheme == Uri.UriSchemeHttp && uri.Host == "127.0.0.1" &&')
        body = replace_once(body,'private static readonly AdmissionLimits UpdateLimits',
            'private static AdmissionLimits UpdateLimits')
        cases = replace_once(cases,'const int EmbeddedBuildVersion = 49, SuccessGreen = 1;',
            'static int EmbeddedBuildVersion = 49; const int SuccessGreen = 1;')
        cases = replace_once(cases,'void RunWorker(Action action) { action(); }',
            'Action pendingWorker; bool holdWorker;\n    void RunWorker(Action action) { if (holdWorker) pendingWorker=action; else action(); }')
        cases = replace_once(cases,'        probe.CheckGitHubUpdate(true);','''        EmbeddedBuildVersion = int.Parse(args[10]);
        if (args[4] == "fixture") UpdateLimits = new AdmissionLimits(250000,300000,16,180000,64,65536);
        if (args[5] != "missing") {
            probe.updateAuthority = new UpdateAuthority(int.Parse(args[6]),int.Parse(args[7]),args[8],
                args[9],probe.GitHubManifestUrl,args[5] == "source" ? args[0]+"/wrong" : probe.GitHubZipUrls[0]);
        }
        probe.holdWorker = args[3] == "pre-stale";
        long originalEpoch = probe.packageEpoch;
        probe.CheckGitHubUpdate(true);
        Check(probe.packageEpoch == originalEpoch, "request changed selection epoch");
        if (probe.holdWorker) { probe.packageEpoch++; if(probe.pendingWorker != null) probe.pendingWorker(); }
        if (args[5] == "revoked") probe.updateAuthority = null;''')
        cases = replace_once(cases,'        probe.Pump();','        long beforePump = probe.packageEpoch;\n        probe.Pump();')
        cases = replace_once(cases,'bool expected = args[2] == "accept" && args[3] != "stale";',
            'bool expected = args[2] == "accept" && args[3] == "current";\n        Check(probe.packageEpoch == beforePump + (expected ? 1 : 0), "selection epoch changed on rejection");')
    header = ('using System; using System.Collections.Generic; using System.IO;\n'
              'using System.IO.Compression; using System.Security.Cryptography; using System.Threading;\n'
              'using System.Net; using System.Text; using System.Text.RegularExpressions;\n'
              'class InstallerUpdateDirected {\n')
    code=header+body+cases; (root/'InstallerUpdateDirected.cs').write_text(code)
    return {'source_sha256':digest(text.encode()),'generated_sha256':digest(code.encode()),
            'boundary':'loopback HTTPS predicate adapted only in harness, injected isolated authority and fixture budget; existing synchronous worker/owner queue'}


def zip_bytes(entries, method=zipfile.ZIP_STORED):
    out=io.BytesIO()
    with warnings.catch_warnings():
        warnings.simplefilter('ignore',UserWarning)
        with zipfile.ZipFile(out,'w') as z:
            for name, data in entries:
                item=zipfile.ZipInfo(name,(2020,1,1,0,0,0)); item.compress_type=method
                z.writestr(item,data)
    return out.getvalue()


def candidate_cases(known):
    manifest=b'build_version=50\n'; max_member=2*1024*1024; cap=8*1024*1024
    base=lambda *extra, method=zipfile.ZIP_STORED:zip_bytes([('manifest',manifest),*extra],method)
    valid=base(('f',b'x'*110000))
    cases=[]
    def add(name, data, ok, **kw):
        cases.append(dict(name=name,data=data,ok=ok,profile='candidate',**kw))
    add('candidate-valid', valid, True)
    add('candidate-count-at',base(*[(f'f{i}',b'x') for i in range(127)]),True)
    add('candidate-count-over',base(*[(f'f{i}',b'x') for i in range(128)]),False)
    add('candidate-member-at',base(('member',b'x'*max_member)),True)
    add('candidate-member-over',base(('member',b'x'*(max_member+1))),False)
    # Cuatro miembros y una carga que deja el contenedor exactamente en el límite.
    entries=[('manifest',manifest),('a',b'a'*max_member),('b',b'b'*max_member),('c',b'c'*max_member),('d',b'')]
    initial=zip_bytes(entries); rem=cap-len(initial)
    at=zip_bytes(entries[:-1]+[('d',b'd'*rem)])
    over=zip_bytes(entries[:-1]+[('d',b'd'*(rem+1))])
    assert len(at)==cap and len(over)==cap+1
    add('candidate-container-at',at,True)
    add('candidate-container-over',over,False,auth_size=cap)
    add('candidate-stream-over',over,False,auth_size=cap,chunked=True)
    # Datos moderadamente compresibles; se evita alcanzar antes el límite del contenedor o ratio.
    rng=random.Random(12014); piece=b''.join((block+block) for block in (rng.randbytes(8192) for _ in range(max_member//16384)))
    at_exp=[('manifest',manifest),('a',piece),('b',piece),('c',piece),('d',piece[:-len(manifest)])]
    over_exp=at_exp[:-1]+[('d',piece[:max_member-len(manifest)+1])]
    add('candidate-expanded-at',zip_bytes(at_exp,zipfile.ZIP_DEFLATED),True)
    add('candidate-expanded-over',zip_bytes(over_exp,zipfile.ZIP_DEFLATED),False)
    # Razón exactamente 64, y un byte expandido adicional con igual tamaño comprimido.
    import zlib
    for size,ok in [(65536,True),(65537,False)]:
        found=None
        for n in range(700,1200):
            data=random.Random(14).randbytes(n)+b'x'*(size-n)
            obj=zlib.compressobj(6,zlib.DEFLATED,-15); compressed=obj.compress(data)+obj.flush()
            if len(compressed)==1024:
                found=data;break
        if found is None: raise ValueError('No se construyó frontera de ratio')
        raw=base(('ratio',found),method=zipfile.ZIP_DEFLATED)
        with zipfile.ZipFile(io.BytesIO(raw)) as z: assert z.getinfo('ratio').compress_size==1024
        add('candidate-ratio-at' if ok else 'candidate-ratio-over',raw,ok)
    add('candidate-manifest-at',zip_bytes([('manifest',manifest+b'#'*(65536-len(manifest))),('f',b'x')]),True)
    add('candidate-manifest-over',zip_bytes([('manifest',manifest+b'#'*(65537-len(manifest))),('f',b'x')]),False)
    add('duplicate-manifest',base(('manifest',manifest)),False)
    add('duplicate-manifest-large',base(('manifest',manifest),('f',b'x'*110000)),False)
    add('ambiguous-version',zip_bytes([('manifest',manifest+b'build_version=50\n'),('f',b'x'*110000)]),False)
    add('missing-manifest',zip_bytes([('f',b'x'*110000)]),False)
    add('implicit-path-collision',base(('A/f',b'x'),('a/g',b'y')),False)
    add('wrong-local-size',bytes(bytearray(valid[:18])+struct.pack('<I',1)+valid[22:]),False)
    # Símbolo de enlace y cifrado en metadatos; ninguna extracción física.
    with zipfile.ZipFile(io.BytesIO(valid)) as z:
        central=z.start_dir
    b=bytearray(valid);struct.pack_into('<I',b,central+38,0xa1ff0000);add('symlink',bytes(b),False)
    b=bytearray(valid);struct.pack_into('<H',b,6,1);struct.pack_into('<H',b,central+8,1);add('encrypted',bytes(b),False)
    b=bytearray(valid);struct.pack_into('<H',b,8,12);struct.pack_into('<H',b,central+10,12);add('unsupported-method',bytes(b),False)
    add('missing-authority',valid,False,authority='missing',requests=[])
    add('wrong-authority-digest',valid,False,auth_digest='0'*64)
    add('wrong-authority-size',valid,False,auth_size=len(valid)+1)
    add('wrong-authority-version',valid,False,auth_version=51,requests=['/manifest'])
    add('wrong-authority-origin',valid,False,authority='source',requests=[])
    add('invalid-authority-revision',valid,False,revision='unadjudicated',requests=[])
    add('revoked-authority-before-publication',valid,False,authority='revoked')
    add('stale-before-worker',valid,False,mode='pre-stale',requests=[])
    add('duplicate-remote-version',valid,False,remote=manifest+manifest,requests=['/manifest'])
    add('truncated-http',valid,False,truncated=True)
    add('http-503',valid,False,http_status=503)
    add('http-503-truncated',valid,False,http_status=503,truncated=True)
    # Los archivos conocidos se usan para estructura, con la versión real en la autoridad de prueba.
    for name,path,version in known:
        add(name,path.read_bytes(),True,auth_version=version,remote=f'build_version={version}\n'.encode(),embedded=version-1)
    return cases


def compile_probe(root,name,sdk,env):
    compiler=sdk/'sdk/8.0.428/Roslyn/bincore/csc.dll'
    refs=sorted((sdk/'packs/Microsoft.NETCore.App.Ref').glob('8.*/ref/net8.0/*.dll'))
    path=root/(name+'.dll')
    cmd=[str(sdk/'dotnet'),str(compiler),'-nologo','-out:'+str(path),*('-r:'+str(p) for p in refs),str(root/(name+'.cs'))]
    p=subprocess.run(cmd,capture_output=True,timeout=60,env=env)
    (root/(name+'-compile.log')).write_bytes(p.stdout+p.stderr)
    if p.returncode: raise RuntimeError((p.stdout+p.stderr).decode())
    (root/(name+'.runtimeconfig.json')).write_text(json.dumps({'runtimeOptions':{'tfm':'net8.0','framework':{'name':'Microsoft.NETCore.App','version':'8.0.0'}}}))
    return {'assembly_sha256':digest(path.read_bytes()),'runtimeconfig_sha256':digest((root/(name+'.runtimeconfig.json')).read_bytes()),'command':cmd}


def run_bridge(root,sdk,env,media):
    class MediaHandler(SimpleHTTPRequestHandler):
        def copyfile(self, source, outputfile):
            try: super().copyfile(source, outputfile)
            except (BrokenPipeError, ConnectionResetError):
                # FFmpeg/probe puede cerrar la conexión tras leer la información requerida.
                self.server.disconnects += 1
    handler=functools.partial(MediaHandler,directory=media)
    server=ThreadingHTTPServer(('127.0.0.1',0),handler);server.disconnects=0
    t=threading.Thread(target=server.serve_forever,daemon=True);t.start()
    try:
        url=f'http://127.0.0.1:{server.server_port}/fixture.mkv'
        p=subprocess.run([str(sdk/'dotnet'),str(root/'BridgeDirected.dll'),url,str(root/'sessions'),url],env=env,capture_output=True,text=True,timeout=180)
        return dict(exit=p.returncode,stdout=p.stdout,stderr=p.stderr,fixture_disconnects=server.disconnects)
    finally:server.shutdown();server.server_close();t.join(3)


def run_update(root,sdk,env,case,stage):
    data=case['data'];name=case['name'];mode=case.get('mode','current');auth=case.get('authority','current'); remote=case.get('remote',b'build_version=50\n')
    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            route=self.path.split('?')[0]
            if route not in ('/manifest','/package'):
                self.send_error(404);return
            self.server.requests.append(route)
            raw=remote if route=='/manifest' else data
            self.send_response(case.get('http_status',200) if route=='/package' else 200)
            if not(case.get('chunked') and route=='/package'):
                self.send_header('Content-Length',str(len(raw)))
            if case.get('truncated') and route=='/package':raw=raw[:-40]
            self.send_header('Connection','close');self.end_headers()
            try:self.wfile.write(raw)
            except (BrokenPipeError,ConnectionResetError):pass
        def log_message(self,*args):pass
    server=ThreadingHTTPServer(('127.0.0.1',0),Handler);server.requests=[]
    t=threading.Thread(target=server.serve_forever,daemon=True);t.start()
    try:
        with tempfile.TemporaryDirectory(dir=root) as tmp:
            cmd=[str(sdk/'dotnet'),str(root/'InstallerUpdateDirected.dll'),f'http://127.0.0.1:{server.server_port}',tmp,'accept' if case['ok'] else 'reject',mode]
            if stage!='red':cmd += [case['profile'],auth,str(case.get('auth_version',50)),str(case.get('auth_size',len(data))),case.get('auth_digest',digest(data)),case.get('revision','1'*40),str(case.get('embedded',49))]
            p=subprocess.run(cmd,env=env,capture_output=True,text=True,timeout=60)
            expected_requests=case.get('requests',['/manifest','/package'])
            state='pass' if p.returncode==0 and 'PASS UPDATE' in p.stdout and server.requests==expected_requests else ('contract_failure' if 'CONTRACT ' in p.stdout+p.stderr else 'inconclusive')
            return dict(case=name,sha256=digest(data),bytes=len(data),expected=case['ok'],profile=case['profile'],mode=mode,authority=auth,exit=p.returncode,stdout=p.stdout,stderr=p.stderr,requests=server.requests,expected_requests=expected_requests,state=state)
    finally:server.shutdown();server.server_close();t.join(3)


def main():
    ap=argparse.ArgumentParser();ap.add_argument('--stage',choices=['red','green','refactor'],required=True);ap.add_argument('--work',type=Path,required=True);ap.add_argument('--sdk',type=Path,required=True);ap.add_argument('--corpus',type=Path,required=True);ap.add_argument('--media',type=Path,required=True);ap.add_argument('--known-dir',type=Path);ap.add_argument('--channel',type=Path);ap.add_argument('--only',choices=['bridge','update','both'],default='both');args=ap.parse_args()
    root=args.work;root.mkdir(parents=True,exist_ok=False); env=dict(os.environ,NO_PROXY='127.0.0.1,localhost',no_proxy='127.0.0.1,localhost',DOTNET_ROOT=str(args.sdk))
    result={'stage':args.stage,'generated':{},'compilation':{},'results':{}}
    def save():(root/'results.json').write_text(json.dumps(result,indent=2)+'\n')
    if args.only in ('bridge','both'):
        result['generated']['bridge']=generate_bridge(root,args.stage,args.corpus)
        result['compilation']['bridge']=compile_probe(root,'BridgeDirected',args.sdk,env)
        if not args.media.exists():
            args.media.mkdir();fixture=load(PREVIOUS/'inc-0003/run_directed.py','old_run').fixture(args.media);(args.media/'fixture.json').write_text(json.dumps(fixture,indent=2)+'\n')
        result['results']['bridge']=run_bridge(root,args.sdk,env,args.media);save();print('bridge',result['results']['bridge']['exit'],flush=True)
    if args.only in ('update','both'):
        result['generated']['update']=generate_update(root,args.stage)
        result['compilation']['update']=compile_probe(root,'InstallerUpdateDirected',args.sdk,env)
        old=load(PREVIOUS/'inc-0008/package_contract.py','old_packages')
        cases=[dict(name=n,data=d,ok=a,profile='fixture') for n,(d,a) in old.fixtures().items()]
        cases.append(dict(name='valid-stale',data=old.fixtures()['valid'][0],ok=False,profile='fixture',mode='stale'))
        new=candidate_cases([] if not args.known_dir or not args.channel else [('known-v3',args.known_dir/'XuperTV-v3-fixed.zip',47),('known-manguangua',args.known_dir/'XuperTV-vManguangua-fixed.zip',49),('known-experimental',args.channel,50)])
        if args.stage=='red':
            # RED anterior 11 casos ya recibido. Sólo nuevas brechas discriminantes.
            cases=[c for c in new if c['name'] in ('candidate-member-over','candidate-container-over','duplicate-manifest','ambiguous-version','symlink')]
        else:cases+=new
        rows=[]
        for c in cases:
            r=run_update(root,args.sdk,env,c,args.stage);rows.append(r);print(c['name'],r['state'],flush=True);result['results']['update']=rows;save()
    save()
    if args.stage=='red':return 0
    ok=(args.only=='update' or (result['results']['bridge']['exit']==0 and 'PASS BR-F04-STOP' in result['results']['bridge']['stdout'] and 'OBS BR-LOSS owner_preserved=True' in result['results']['bridge']['stdout'])) and (args.only=='bridge' or all(x['state']=='pass' for x in result['results']['update']))
    return 0 if ok else 4


if __name__=='__main__':raise SystemExit(main())
