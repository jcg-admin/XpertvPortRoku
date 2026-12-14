from pathlib import Path
import subprocess as sp, hashlib, json, zipfile, os, shutil
b=Path('/mnt/data/xpr-recovery'); r=b/'coord-as-is-integrated-repo'; out=Path('/mnt/data/xpr-continuation'); run=r/'.agents/workspace/agent-engineering/runs/coord-as-is-continuation-0001'; parent='4cd676bf8add2fcda3320fa808d35d31ed35869c'; control='XPR-COORD-ASIS-CONTINUATION-0001'
def sha(x):return hashlib.sha256(x).hexdigest()
def git(repo,*args):return sp.check_output(['git','-C',str(repo),*args],stderr=sp.PIPE)
def write(p,x):p.write_text(json.dumps(x,ensure_ascii=False,indent=2)+'\n')
def rd(p):return json.loads(p.read_text())
assert git(r,'rev-parse','HEAD').decode().strip()==parent
# Confirmar fuentes privadas de los nuevos padres y las copias comunes.
review=rd(run/'no-change-review.json'); rows=[x for x in review['rows'] if x['category']=='cross_document_link_review'];
for x in rows:
 x['primary_notes_verified']=[dict(path=p,task_marker_present=x['task'] in (r/p).read_text()) for p in x['explicit_targets']]
 assert all(y['task_marker_present'] for y in x['primary_notes_verified'])
 x['disposition']='PRIMARY_NOTE_PRESENT_NON_DUPLICATION_SUPPORTED_LINK_AND_SEMANTIC_REVIEW_OPEN'
review['explicit_primary_notes_verified']=len(rows);write(run/'no-change-review.json',review)
pack=[];source_count=0;seen=set()
for w in (1,2,3):
 c=rd(run/f'worker-0{w}-residual-task-contract.json'); wd=out/f'worker-0{w}';wd.mkdir(exist_ok=True);name=c['id']; p=b/'workers'/({1:'worker-01-repo',2:'worker-02-repo',3:'worker-03-private-candidate-repo'}[w]);
 assert git(p,'rev-parse','HEAD').decode().strip()==c['execution_parent']['head'];assert git(p,'rev-parse','HEAD^{tree}').decode().strip()==c['execution_parent']['tree'];assert not git(p,'status','--porcelain')
 for x in c['source_identities']:
  path=x['path']
  try: data=git(p,'show','HEAD:'+path); actual=sha(data)
  except sp.CalledProcessError: actual=None
  assert actual==x['worker_parent_sha256'],(w,path,actual,x['worker_parent_sha256'])
  x['execution_parent_sha256']=actual;source_count+=1
 # Enlazar el despacho histórico, no reemplazar sus autoridades.
 prevdir=b/'dispatches'/f'worker-0{w}'; c['previous_dispatch_originals']=[dict(name=f.name,size=f.stat().st_size,sha256=sha(f.read_bytes())) for f in sorted(prevdir.iterdir()) if f.is_file()]
 c['previous_dispatch_library']=f'Library/Roku/workers/worker-0{w}/dispatches/ASIS-0001/'
 # La capa de evidencia se compone de bytes de Git, no del árbol mutable.
 paths={'.agents/context/common.md','.agents/schemas/execution-state.schema.json','.agents/workflows/plan-execute-replan.json','doc/project-management/planning/as-is-documentation.rst','doc/architecture/as-is-views.rst', 'doc/project-management/planning/backlog/product-backlog.json', '.agents/workspace/agent-engineering/runs/coord-as-is-readiness/assignment-reconciliation.json', '.agents/workspace/agent-engineering/runs/coord-as-is-integration-0001/integration-receipt.json'}
 for t in c['tasks']:
  assert t['id'] not in seen and not t['dependencies'];seen.add(t['id']);paths.update(t['evidence_refs']);paths.update(x['path'] for x in t['documentation_impact']);paths.update('.agents/skills/'+s+'/SKILL.md' for s in t['skills'])
  # Incluye evidencia pertinente de cada hallazgo, con manifiesto de tarea.
  for ev in t['evidence_refs']:
   for f in (r/ev).parent.iterdir():
    if f.is_file() and f.suffix in ('.json','.rst','.md'):
     paths.add(f.relative_to(r).as_posix())
 extra={'coordination/net-sem-reconciliation.json':(run/'net-sem-reconciliation.json').read_bytes(),'coordination/no-change-review.json':(run/'no-change-review.json').read_bytes(),'coordination/document-static-review.json':(run/'document-static-review.json').read_bytes()}
 if w==3:
  paths.update(['build/toolchain/x02-lots.json'])
  for f in (r/'.agents/workspace/agent-engineering/runs/coord-as-is-integration-0001/normalized-states').glob('*.json'):paths.add(f.relative_to(r).as_posix())
 entries={path:git(r,'show',parent+':'+path) for path in sorted(paths)};entries.update(extra)
 manifest=[dict(path=k,size=len(v),sha256=sha(v)) for k,v in sorted(entries.items())]; context=wd/(name+'-context.zip')
 with zipfile.ZipFile(context,'w',zipfile.ZIP_DEFLATED) as z:
  for path,data in sorted(entries.items()):z.writestr(path,data)
  z.writestr('context-manifest.json',json.dumps(dict(control=name,reference=parent,layers=c['context_layers'],entries=manifest),ensure_ascii=False,indent=2)+'\n')
 with zipfile.ZipFile(context) as z:
  assert z.testzip() is None
  assert all(sha(z.read(e['path']))==e['sha256'] for e in manifest)
 c['context_manifest']=dict(file=context.name,entries=len(manifest),sha256=sha(context.read_bytes()),size=context.stat().st_size)
 cp=wd/(name+'-task-contract.json');write(cp,c);write(run/f'worker-0{w}-residual-task-contract.json',c)
 md=wd/(name+'-v1.0.0.md');lines=[f'# {name} — Continuidad residual AS-IS', '', f'**Agente receptor:** {c["recipient"]}  ', '**Agente coordinador:** XPR-COORD-01  ', f'**Assignment:** `{c["assignment"]}`  ', f'**Control operativo:** `{name}`  ', '**Versión:** 1.0.0  ', f'**Último checkpoint reconocido:** `{c["official_checkpoint"]}`  ', f'**Padre de ejecución:** `{c["execution_parent"]["reference"]}`  ', f'**HEAD:** `{c["execution_parent"]["head"]}`  ', f'**Git Tree:** `{c["execution_parent"]["tree"]}`  ', f'**Siguiente checkpoint condicionado:** `{c["next_checkpoint_conditional"] or "sin avance oficial; nueva evidencia privada"}`', '', '## 1. Autorización y preflight', '', 'Se autoriza exclusivamente la ejecución residual indicada en el Task Contract. Conserva el Assignment, Ownership, autoridad base y prohibiciones originales. No es un nuevo Assignment ni aceptación de ASIS-0001. Recupera los cuatro originales de ASIS-0001 desde la ruta indicada en el contrato y los tres productos del nuevo despacho más checksums.sha256. Verifica tamaños, SHA-256, manifiesto, padre privado, identidades de fuentes, alcance y capacidad efectiva. No mezcles ramas ni hagas merge del candidato de Coordinación. El contexto es de sólo lectura y se materializa fuera del repositorio privado.', '', f'Baseline AS-IS: `{c["as_is_baseline"]}`. Referencia documental de trabajo: `{parent}`. Las preimágenes de nuevos parches son las de esta referencia, no las del despacho anterior.', '', '## 2. Ejecución no bloqueante', '', 'Cada actividad de este lote es independiente de las demás. Los productos de ASIS-0001 se usan como evidencia recuperada, no como tareas institucionalmente aceptadas. Verifica DoR por operación; si una prueba concreta requiere un original, autorización, herramienta o ejecución nativa ausente, registra el impedimento específico y continúa los productos independientes. No repitas estudios acreditados sin hipótesis discriminante. Conserva observaciones, fallas y límites. No uses ausencia de BLD07 o X02 como motivo para detener el análisis documental autorizado.', '']
 if w==3:lines+=['**Custodia Worker-03:** el checkpoint oficial continúa en inc-0019. Usa exclusivamente el candidato privado auténtico inc-0020 como padre de una rama adicional de trabajo; preserva su HEAD y sus originales. No reasignes inc-0020, no lo declares reconocido ni avances la numeración oficial. Si BLD07 rechaza, preserva el delta privado con padre exacto y solicita recepción. No modifiques los manifiestos globales. Los seis estados proyectados por Coordinación no sustituyen los originales. Usa el esquema 0.2.0 y workflow 0.1.0 del contexto para los estados nuevos.','']
 lines+=['## 3. Tareas y productos','']
 for t in c['tasks']:
  lines += [f'### {t["id"]} — {t["title"]}', '', f'PBI: `{t["pbi_id"]}` · Prioridad {t["priority"]} · Independiente', '',t['acceptance'][0],'',f'Escritura limitada a `{t["write_scope"][0]}`. Genera Execution State válido, evidencia con localizadores y hashes, hallazgos, Documentation Impact con propuestas contra preimágenes exactas o no cambio justificado y manifiesto por tarea. Entrega `awaiting_review` o impedimento específico; no autoaceptes.','']
 lines+=['## 4. Restricciones y entrega', '', 'No se autoriza modificar producción, protocolo, contratos, oráculos, toolchain, locks, política BLD07, registros globales, documentos comunes, TO-BE, instalaciones, OTA, servicios reales, Datadog, pruebas físicas, promoción o push. Sólo pruebas aisladas puras cuya ausencia de efectos se verifique antes de ejecutar, dentro del alcance de la tarea. Cualquier Spike expresamente reservado permanece sin ejecución. Conserva los originales, verifica pre/postimágenes, manifiestos, Git fsck, bundle diferencial y SHA-256; publica únicamente custodia privada conforme a autoridad existente. Si un prefijo no es admisible por BLD07, no debilites la política: conserva los productos en custodia privada y notifica la disposición. No declares aceptación, release, N4/N5 o checkpoint institucional.', '', 'Devuelve a XPR-COORD-01 la comunicación de entrega con control, Assignment, padre, HEAD, árbol, resultados por tarea, fallas, evidencias, hashes y rutas persistentes. Ejecuta las tareas listas ahora; no respondas únicamente con un plan.','']
 md.write_text('\n'.join(lines)); checksum=wd/'checksums.sha256';checksum.write_text(''.join(f'{sha(f.read_bytes())}  {f.name}\n' for f in [md,cp,context]))
 pack.append(dict(worker=w,control=name,task_count=len(c['tasks']),files=[dict(name=f.name,sha256=sha(f.read_bytes()),size=f.stat().st_size) for f in [md,cp,context,checksum]],context_entries=len(manifest),parent=c['execution_parent'],official=c['official_checkpoint']))
print('source identities',source_count,'unique tasks',len(seen),'packages',[(x['worker'],x['context_entries']) for x in pack])
write(run/'dispatch-verification.json',dict(control=control,packages=pack,source_identities_verified=source_count,unique_tasks=len(seen),preflight_pending_at_worker=True,publication='pending'))
# Pruebas de infraestructura vigentes; los resultados del lote aún no existen.
cmd=['python','-B','-m','unittest','discover','-s','.agents/tools/tests','-p','test_execution_state.py']
logs=[]
for mod in ['test_execution_state.py','test_work_intake.py','test_planning_control.py','test_knowledge_index.py']:
 env=os.environ.copy();env['PYTHONDONTWRITEBYTECODE']='1';env['PYTHONPATH']=str(r/'.agents/tools')
 proc=sp.run(['python','-B','-m','unittest','discover','-s','.agents/tools/tests','-p',mod],cwd=r,env=env,capture_output=True,text=True,timeout=30)
 logs.append(dict(module=mod,returncode=proc.returncode,stdout=proc.stdout,stderr=proc.stderr));print(mod,proc.returncode,proc.stderr[-180:])
 if proc.returncode:raise RuntimeError(proc.stderr)
write(run/'agent-engineering-replay.json',logs)
shutil.copy2(Path(__file__),run/'finalize_continuation.py')
# No modificación de política ni registro activo; la custodia candidata está explícitamente pendiente.
sp.run(['git','-C',str(r),'switch','-c','coord-as-is-continuation-0001'],check=True)
sp.run(['git','-C',str(r),'add',str(run.relative_to(r))],check=True)
assert all(x.startswith(str(run.relative_to(r))+'/') for x in git(r,'diff','--cached','--name-only').decode().splitlines())
env=os.environ.copy();env.update(GIT_AUTHOR_NAME='Nestor Monroy',GIT_AUTHOR_EMAIL='46802445+NestorMonroy@users.noreply.github.com',GIT_COMMITTER_NAME='jcg-admin',GIT_COMMITTER_EMAIL='169318663+jcg-admin@users.noreply.github.com')
sp.run(['git','-C',str(r),'commit','-m','Refine residual AS-IS work','-m','Record documentary reconciliation and independent follow-up tasks.\nPreserve original assignments and keep policy admission separate.'],env=env,check=True)
head=git(r,'rev-parse','HEAD').decode().strip();tree=git(r,'rev-parse','HEAD^{tree}').decode().strip();assert git(r,'status','--porcelain')==b''
sp.run(['python','-B','.agents/tools/git_gate.py',head],cwd=r,check=True)
sp.run(['git','-C',str(r),'fsck','--full','--strict'],check=True,capture_output=True)
assert git(r,'show',parent+':.agents/context/workspace-evolution.json')==git(r,'show',head+':.agents/context/workspace-evolution.json')
bundle=out/'xpr-coord-as-is-continuation-0001-delta.bundle';sp.run(['git','-C',str(r),'bundle','create',str(bundle),f'{parent}..HEAD'],check=True)
# Reproducción independiente del delta en el repositorio que recuperó el incremento anterior.
check=b/'coord-as-is-integration-recovery';assert git(check,'rev-parse','HEAD').decode().strip()==parent
sp.run(['git','-C',str(check),'bundle','verify',str(bundle)],check=True,capture_output=True)
sp.run(['git','-C',str(check),'fetch',str(bundle),'HEAD'],check=True,capture_output=True)
sp.run(['git','-C',str(check),'checkout','--detach',head],check=True,capture_output=True)
assert git(check,'rev-parse','HEAD^{tree}').decode().strip()==tree;assert git(check,'status','--porcelain')==b''
sp.run(['git','-C',str(check),'fsck','--full','--strict'],check=True,capture_output=True)
paths=git(r,'ls-files','-z').decode().split('\0')[:-1]
for f in paths:assert sha((r/f).read_bytes())==sha((check/f).read_bytes())
report=dict(control=control,version='1.0.0',assignment='XPR-COORD-A0001',parent=parent,head=head,tree=tree,files=len(paths),bundle_sha256=sha(bundle.read_bytes()),bundle_size=bundle.stat().st_size,recovery='PASS',bld07='Pending authorization; previous policy unchanged; new evidence not admitted to institutional manifest',checkpoint_institutional='coord-0031',coordinator_evidence={'no_change_structural':80,'changed_destinations':review['changed'],'primary_notes_verified':len(rows),'net_activities':7,'sem_dimensions':5,'portal_source_matches':11,'static_refs':710,'missing_refs':0,'rst':176,'puml_markers':33,'svg_xml':7},dispatches=pack,source_checks=source_count,tests=logs,limits=['No execution or receipt of new worker tasks yet','No Sphinx/PlantUML native execution','No authorization BLD07, no promotion, C04-C06 conditioned','No CST definitions recovered or X02 originals acquired','New run evidence awaits admission; no manifest or policy changes'])
write(out/(control+'-report.json'),report)
print('RESULT',head,tree,len(paths),report['bundle_sha256'])
