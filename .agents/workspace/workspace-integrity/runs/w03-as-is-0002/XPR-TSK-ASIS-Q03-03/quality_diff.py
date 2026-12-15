"""Compara registros AS-IS sin modificar los oráculos ni ejecutar el producto."""
import sys,os,hashlib,json,subprocess,importlib.util,collections,tempfile
from pathlib import Path
from unittest.mock import patch
B=Path(__file__).resolve().parents[1]; ROOT=B/'synthetic-tmp'; R=B/'repo'; A=B/'active/repo'; O=B/'observations'
sha=lambda x:hashlib.sha256(x).hexdigest()
revs={str(p):subprocess.check_output(['git','-C',str(p),'rev-parse','HEAD'],text=True).strip() for p in (R,A)}
# Bloqueo de proceso/red/escritura externa. Se permite sólo el fixture temporal y no se aplica ninguna exportación.
def guard(event,args):
 if event in {'subprocess.Popen','os.system','os.exec','os.posix_spawn','os.fork','os.spawn','os.forkpty'} or event.startswith('socket.'):
  raise PermissionError(event)
 if event=='open' and args[2] & (os.O_WRONLY|os.O_RDWR|os.O_CREAT|os.O_APPEND|os.O_TRUNC):
  p=args[0]
  if isinstance(p,int): p=os.readlink(f'/proc/self/fd/{p}')
  if not Path(p).resolve().is_relative_to(ROOT):raise PermissionError('write outside fixture')
 if event in {'os.mkdir','os.remove','os.rmdir','os.chmod','os.rename','os.link','os.symlink'}:
  p=Path(args[0]);d=args[-1] if event in {'os.mkdir','os.remove','os.rmdir','os.chmod'} else None
  if not p.is_absolute() and isinstance(d,int) and d>=0:p=Path(os.readlink(f'/proc/self/fd/{d}'))/p
  if not p.resolve().is_relative_to(ROOT):raise PermissionError('mutation outside fixture')
  if event in {'os.rename','os.link','os.symlink'}:raise PermissionError(event)
sys.dont_write_bytecode=True;tempfile.tempdir=str(ROOT)
# Archivos de código inspeccionados previamente; sólo módulos y funciones de lectura.
mods={}
for repo in (R,A):
 for tool in ('structure','transports'):
  p=repo/'research'/f'{tool}.py';spec=importlib.util.spec_from_file_location(f'{repo.parent.name}_{tool}',p);mod=importlib.util.module_from_spec(spec);spec.loader.exec_module(mod);mods[(repo,tool)]=mod
sys.path.insert(0,str(A/'build/toolchain'))
import native_activation as na
sys.addaudithook(guard)
observations=[]
for repo in (R,A):
 for tool,header in [('structure','archivo\tlínea\torigen\trelación\tdestino'),('transports','archivo\tfunción\tlínea\tclase\toperación')]:
  mod=mods[(repo,tool)];rows=list(mod.inventory()); actual=[ '\t'.join(map(str,r)) for r in rows]; raw=(header+'\n'+'\n'.join(actual)+'\n').encode(); record=repo/'research/runs'/f'{tool}.tsv'; prior=record.read_bytes(); expected=prior.decode().splitlines()[1:]; ac=collections.Counter(actual);ex=collections.Counter(expected);add=ac-ex;rem=ex-ac
  per=collections.defaultdict(lambda:{'new_rows':0,'missing_rows':0})
  for rows_,k in ((add,'new_rows'),(rem,'missing_rows')):
   for line,n in rows_.items():per[line.split('\t')[0]][k]+=n
  observations.append({'revision':revs[str(repo)],'tool_path':f'research/{tool}.py','tool_sha256':sha((repo/'research'/f'{tool}.py').read_bytes()),'snapshot':str(record.relative_to(repo)),'snapshot_sha256':sha(prior),'generated_sha256':sha(raw),'recorded_rows':len(expected),'observed_rows':len(actual),'added_rows':sum(add.values()),'removed_rows':sum(rem.values()),'byte_equal':prior==raw,'row_order_or_format_only':prior!=raw and ac==ex,'per_path':dict(per),'missing_reference_rows':sum(1 for r in rows if tool=='structure' and r[3].startswith('missing')),'sample_new':list(add)[:8],'sample_missing':list(rem)[:8]})
# Aislar precedencia del guard de entorno sin ejecutar ni aplicar exportaciones.
legacy=[]
with tempfile.TemporaryDirectory() as tmp:
 root=Path(tmp);node=root/'other-node';node.write_bytes(b'node');cli=root/'node_modules/.bin/brs';cli.parent.mkdir(parents=True);cli.write_bytes(b'cli')
 record=dict(disposition='qualified_for_activation',qualification_evidence_sha256='a'*64,profile_contract_sha256=na.PROFILE_CONTRACT_SHA256,profile=na.OP_NODE,executable=str(cli),executable_sha256=na.sha(cli),root=str(root),node=str(node),node_sha256=na.sha(node),version='0.45.0')
 for variant in ('NODE_PATH','NODE_OPTIONS','clean'):
  env={'PATH':os.defpath};
  if variant!='clean':env[variant]='synthetic-inherited'
  with patch.dict(os.environ,env,clear=True), patch.object(na.subprocess,'check_output',side_effect=AssertionError('no real execution')) as mocked:
   try:na.exports({'activation':{'brs':record}});message='unexpected_success'
   except ValueError as e:message=str(e)
   assert mocked.call_count==0
   expected='resolución PATH' if variant=='clean' else 'Entorno Node heredado no autorizado'
   assert expected in message
   legacy.append({'variant':variant,'observed':message,'expected_fragment':expected,'subprocess_calls':0,'result':'PASS'})
print(json.dumps({'inventory_comparison':observations,'legacy_guard':legacy,'native_activation_sha256':sha((A/'build/toolchain/native_activation.py').read_bytes()),'legacy_tests_sha256':sha((A/'build/toolchain/test_legacy_interfaces.py').read_bytes()),'legacy_full_contracts_executed':0,'scope':'static lexical inventories and pure rejection path, no export applied, no subprocess/red, no catalog modification'},ensure_ascii=False,indent=2))
