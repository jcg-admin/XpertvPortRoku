"""Reproduce controles locales; no emite autorizaciones reales."""
import hashlib, json, os, subprocess, sys, tarfile, shutil
from pathlib import Path
D=Path('/mnt/data/xpr-intake-0027'); R=D/'repo'; W=R/'research/worker03/inc-0011/evidence'; payload=Path('/mnt/data/xpr-intake-0026/payload'); sys.path.insert(0,str(R/'build/toolchain')); import native_activation as a, offline_provision as op
sha=lambda b:hashlib.sha256(b).hexdigest()
for k in ('NODE_OPTIONS','NODE_PATH'):os.environ.pop(k,None)
results={};notices={}
for lot in ('brs','bsc'):
 root=D/f'current-{lot}'; actual=json.loads((root/'private-restore.json').read_text()); prop=json.loads((W/f'{lot}-admission-proposal.json').read_text()); historical=prop['activation'][lot]; assert actual['host']==prop['hosts'][lot]['snapshot']; assert actual['installed_tree_sha256']==historical['installed_tree_sha256']; assert actual['lock_sha256']==historical['lock_sha256']; assert actual['installed_tree_entries']==(2046 if lot=='brs' else 2643)
 # Pending manifests must reject even with exact caller-supplied digest.
 try:op.check_lot(json.loads(op.PLAN.read_text()),lot,payload,prop,op.sha(op.PLAN))
 except ValueError as ex: admission_rejection=str(ex)
 else:raise AssertionError('proposal wrongly admitted')
 try:a.exports(prop)
 except ValueError as ex: activation_rejection=str(ex)
 else:raise AssertionError('proposal wrongly activated')
 # Ephemeral test record; never persist it as a real approval or eval exports.
 record={**historical,'root':str(root),'executable':str(root/'node_modules/.bin'/lot),'disposition':'qualified_for_activation'}
 assert op.sha(Path(record['executable']).resolve())==record['executable_sha256']; out=a.exports({'activation':{lot:record}}); assert f'export {lot.upper()}=' in out
 marker=D/'env-probe/marker'; before=marker.read_bytes();os.environ['NODE_OPTIONS']='--require '+str(D/'env-probe/probe.cjs')
 try:a.exports({'activation':{lot:record}})
 except ValueError as ex: assert 'Entorno Node' in str(ex)
 else:raise AssertionError('external preload admitted')
 finally:os.environ.pop('NODE_OPTIONS')
 assert marker.read_bytes()==before
 for name,item in prop['entries'].items():
  if item['notice_status']=='named_notice_recorded_in_coord0025':continue
  with tarfile.open(payload/name,'r:gz') as t:
   meta=json.load(t.extractfile('package/package.json')); assert meta['license']==item['license'];refs=item['notice_reference']
   for ref in refs:
    if isinstance(ref,dict):assert sha(t.extractfile(ref['path']).read())==ref['sha256']
   status=item['notice_status']; iffy=('full_MIT_text' not in status)
   notices[name]={'license':meta['license'],'original_notice_status':status,'disposition':'pending_exact_notice' if iffy else 'original_README_notice_verified','lots':sorted(set(notices.get(name,{}).get('lots',[])+[lot]))}
 results[lot]={'tree_entries':actual['installed_tree_entries'],'tree_sha256':actual['installed_tree_sha256'],'lock_sha256':actual['lock_sha256'],'instances':actual['installed_graph']['installed_lock_paths'],'host_matches_worker':True,'version':actual['version_output'],'pending_admission_rejection':admission_rejection,'pending_activation_rejection':activation_rejection,'synthetic_gate_fixture':'pass; no exports evaluated','inherited_preload_rejection':'pass; marker unchanged'}
# Validate a copy of the brs installation after modifying a dependency.
root=D/'current-brs'; copy=D/'tamper-brs'; shutil.copytree(root,copy,symlinks=True,ignore=shutil.ignore_patterns('.cache')); original=json.loads((W/'brs-admission-proposal.json').read_text())['activation']['brs']; record={**original,'root':str(copy),'executable':str(copy/'node_modules/.bin/brs'),'disposition':'qualified_for_activation'}; target=next(p for p in (copy/'node_modules').rglob('package.json') if p.is_file() and not p.is_symlink());target.write_bytes(target.read_bytes()+b'\n');
try:a.exports({'activation':{'brs':record}})
except ValueError as ex:assert 'árbol instalado incorrecta' in str(ex);results['tree_mutation_rejection']=str(ex)
else:raise AssertionError('changed dependency admitted')
# Record the exact correction to a mislabeled description without altering W03 data.
for k,v in notices.items():
 if 'truncate-utf8-bytes' in k:v['corrected_description']='declared_WTFPL_no_exact_notice_text_found'
(D/'evidence/license-disposition.json').write_text(json.dumps({'originals':248,'named_notices':240,'full_notice_in_README':2,'partial_notice':1,'no_exact_notice':5,'unresolved_unique':6,'notices':notices,'legal_approval':False},indent=2)+'\n')
(D/'evidence/private-gates-replay.json').write_text(json.dumps({'scope':'private restore and ephemeral gate probes, not authorization or shared activation','results':results,'preload_marker_runs_before_correction':2,'preload_marker_runs_after_corrected_restores':(D/'env-probe/marker').read_text().count('ran')},indent=2)+'\n')
print(json.dumps(results,indent=2))
