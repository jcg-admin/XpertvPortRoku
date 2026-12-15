"""Discriminación léxica de diferencias sin regenerar los catálogos."""
import collections
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import re
import subprocess
import sys

W=Path(sys.argv[1]).resolve(); sha=lambda b:hashlib.sha256(b).hexdigest()
B=W/'baseline'; R=W/'reference'; C=W/'context'; A=W/'active/repo'
def git(repo,*args):return subprocess.check_output(['git','-C',str(repo),*args])
# Capturar las identidades antes del guard; los módulos léxicos no ejecutan CLI.
metadata={}
mods={}
for repo in (B,R):
    rev=git(repo,'rev-parse','HEAD').decode().strip()
    for tool in ('structure','transports'):
        source=repo/'.agents/tools'/f'{tool}.py'; record=repo/'research/runs'/f'{tool}.tsv'
        last=git(repo,'log','-1','--format=%H','HEAD','--',str(record.relative_to(repo))).decode().strip()
        metadata[(repo,tool)]={'revision':rev,'tool_sha256':sha(source.read_bytes()),'recorded_sha256':sha(record.read_bytes()),'catalog_last_commit':last}
        spec=importlib.util.spec_from_file_location(f'{repo.name}_{tool}',source)
        mod=importlib.util.module_from_spec(spec);spec.loader.exec_module(mod);mods[(repo,tool)]=mod
sys.dont_write_bytecode=True
blocked=[]
def guard(event,args):
    if event.startswith('socket.') or event in {'subprocess.Popen','os.system','os.exec','os.posix_spawn','os.fork','os.forkpty','os.spawn'}:
        blocked.append(event);raise PermissionError(event)
    if event=='open' and args[2] & (os.O_WRONLY|os.O_RDWR|os.O_CREAT|os.O_TRUNC|os.O_APPEND):
        blocked.append(event);raise PermissionError('read only')
    if event in {'os.mkdir','os.remove','os.rmdir','os.rename','os.link','os.symlink','os.chmod','os.chown','os.truncate','os.utime'}:
        blocked.append(event);raise PermissionError(event)
sys.addaudithook(guard)
# Normalizar sólo localizadores de línea explícitos, conservando tipo, origen,
# nombre de operación, ruta de destino y huellas léxicas de cuerpo si existen.
def signature(row,tool):
    p,a,b,kind,target=row
    if tool=='structure':
        target=re.sub(r'(@[^@]+):\d+$',r'\1:<line>',target)
        return p,b,kind,target
    return p,a,kind,target

def classify(expected,observed,tool):
    old=collections.Counter(expected);new=collections.Counter(observed);removed=old-new;added=new-old
    ag=collections.defaultdict(list);rg=collections.defaultdict(list)
    for row,n in added.items():ag[signature(row,tool)].extend([row]*n)
    for row,n in removed.items():rg[signature(row,tool)].extend([row]*n)
    causes=[]
    for key in sorted(ag.keys()|rg.keys()):
        a,r=ag[key],rg[key]
        if len(a)==len(r)==1:
            category='unique_locator_shift_compatible'
        elif a and r:
            category='ambiguous_lexical_pairing'
        else:
            category='unmatched_lexical_signature'
        causes.append({'file':key[0],'relation':key[2],'signature':list(key),'cause':category,'added':a,'removed':r})
    totals=collections.defaultdict(lambda:{'added':0,'removed':0,'groups':0});per=collections.defaultdict(lambda:{'added':0,'removed':0});per_relation=collections.defaultdict(lambda:{'added':0,'removed':0})
    for e in causes:
        a,r=len(e['added']),len(e['removed']);t=totals[e['cause']];t['added']+=a;t['removed']+=r;t['groups']+=1
        per[e['file']]['added']+=a;per[e['file']]['removed']+=r
        per_relation[e['relation']]['added']+=a;per_relation[e['relation']]['removed']+=r
    return {'recorded_rows':len(expected),'observed_rows':len(observed),'added_rows':sum(added.values()),'removed_rows':sum(removed.values()),'content_equal':old==new,'classification':dict(totals),'per_file':dict(per),'per_relation':dict(per_relation),'groups':causes}
# Control negativo: igualdad cardinal no equivale a igualdad de filas.
x=[('p','f','1','client','A')];y=[('p','f','1','client','B')];assert len(x)==len(y) and not classify(x,y,'transports')['content_equal']
x=[('p','f','1','client','A')];y=[('p','f','2','client','A')];assert classify(x,y,'transports')['classification']['unique_locator_shift_compatible']['groups']==1
x=[('p','f','1','client','A'),('p','f','2','client','A')];y=[('p','f','3','client','A'),('p','f','4','client','A')];assert classify(x,y,'transports')['classification']['ambiguous_lexical_pairing']['groups']==1
observations=[]; observed={}
for repo in (B,R):
    for tool in ('structure','transports'):
        mod=mods[(repo,tool)];record=repo/'research/runs'/f'{tool}.tsv';raw=record.read_bytes();header,*lines=raw.decode().splitlines();expected=[tuple(x.split('\t')) for x in lines];actual=[tuple(map(str,r)) for r in mod.inventory()];observed[(repo,tool)]=actual
        output=(header+'\n'+'\n'.join('\t'.join(r) for r in actual)+'\n').encode()
        summary=classify(expected,actual,tool);summary.update(metadata[(repo,tool)],tool=tool,scope=repo.name,observed_sha256=sha(output),byte_equal=raw==output);observations.append(summary)
for tool in ('structure','transports'):
    summary=classify(observed[(B,tool)],observed[(R,tool)],tool);summary.update(tool=tool,scope='baseline_vs_candidate_observed');observations.append(summary)
# Modelo puro de precedencia, no se llama a native_activation.exports.
def legacy_guard(env,path_identity):
    if env.get('NODE_PATH') or env.get('NODE_OPTIONS'):return 'environment_denial'
    if not path_identity:return 'path_denial'
    return 'model_pass_only'
legacy=[]
for env,path,expected in [({'NODE_PATH':'synthetic'},False,'environment_denial'),({'NODE_OPTIONS':'synthetic'},False,'environment_denial'),({},False,'path_denial'),({},True,'model_pass_only')]:
    actual=legacy_guard(env,path);assert actual==expected;legacy.append({'env':env,'path_match':path,'expected':expected,'observed':actual})
# Fuente del modelo: orden observado en código auténtico, no ejecución.
source=A/'build/toolchain/native_activation.py'; source_text=source.read_text();assert source_text.index('NODE_OPTIONS')<source_text.index('Node no corresponde a la resolución PATH')
print(json.dumps({'observations':observations,'controls':{'equal_count_different_content':'PASS','unique_shift':'PASS','ambiguous_pairing':'PASS'},'legacy':legacy,'legacy_source_sha256':sha(source.read_bytes()),'blocked_events':blocked,'limits':'Unique lexical signature pairing is compatible with locator drift; not proof of same semantic behavior. Unmatched signatures are observable lexical differences, not necessarily product logic changes; ambiguous multiset pairs are not forced.'},ensure_ascii=False,indent=2))
