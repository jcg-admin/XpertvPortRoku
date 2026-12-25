"""Cotejo independiente de identidades documentales de R04-01."""
import hashlib
import json
from pathlib import Path
import subprocess
import sys

root, out = map(Path, sys.argv[1:])
def git(*args): return subprocess.check_output(['git','-C',root,*args])
def sha(b): return hashlib.sha256(b).hexdigest()
base=git('rev-parse','54fca08').decode().strip()
def show(path,rev=base): return git('show',f'{rev}:{path}')
task='XPR-TSK-ASIS-R04-01'
path='.agents/workspace/resource-lifecycle/runs/w01-as-is-0001/'+task+'/'
def data(name): return json.loads(show(path+name+'.json'))
manifest, findings, impacts = [data(n) for n in ['manifest','findings','documentation-impact']]
for item in manifest['files']:
    assert '/' not in item['path']
    b=show(path+item['path']); assert len(b)==item['size'] and sha(b)==item['sha256']
for item in findings['historical_evidence']:
    b=show(item['path'],item['revision']); assert len(b)==item['bytes'] and sha(b)==item['sha256']
def segment(b,span): return b''.join(b.splitlines(keepends=True)[span[0]-1:span[1]])
for item in findings['source_localizers'].values():
    b=show(item['path'],item['source_revision'])
    assert sha(b)==item['source_sha256'] and sha(segment(b,item['lines']))==item['routine_sha256']
for item in impacts['destinations']:
    assert sha(show(item['path'],item['candidate_revision']))==item['preimage_sha256']
    if 'patch' in item:
        assert sha(show(path+item['patch']))==item['patch_sha256']
assert data('execution-state')['state']=='awaiting_review'
decision={
    'task':task,'base':base,'scope':'documentary_static_only',
    'criteria':[
        {'result':'met','observations':'Tamaño y Range se trazan a 206/inicio/fin/total; ETag contradictorio rechaza sin inferir identidad fuerte; dos extremos PTS del mismo PID no garantizan continuidad; 93 s es estimación y no duración exacta.',
         'evidence':path+'qualification.rst'},
        {'result':'met','observations':'Manifiesto, cinco referencias históricas, siete rutinas y cinco preimágenes verificadas independientemente. Límites conservados.',
         'evidence':path+'documentation-impact.json'}],
    'original_state':'awaiting_review','suggested_disposition':'documentary_qualification_verified',
    'manifest_sha256':sha(show(path+'manifest.json')),
    'historical_evidence':findings['historical_evidence'],'manifest_files':manifest['files'],
    'source_localizers':findings['source_localizers'],'destination_preimages':impacts['destinations'],
    'product_accepted':False,'native_run':False}
out.write_text(json.dumps(decision,ensure_ascii=False,indent=2)+'\n')
