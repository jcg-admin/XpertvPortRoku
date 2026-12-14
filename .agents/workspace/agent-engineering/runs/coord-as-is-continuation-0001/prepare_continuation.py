from pathlib import Path
import json, hashlib, subprocess, re, collections, xml.etree.ElementTree as ET, zipfile, shutil, os
base=Path('/mnt/data/xpr-recovery'); repo=base/'coord-as-is-integrated-repo'; out=Path('/mnt/data/xpr-continuation');out.mkdir(exist_ok=True)
parent='4cd676bf8add2fcda3320fa808d35d31ed35869c'
def git(*a):return subprocess.check_output(['git','-C',str(repo),*a])
def sha(b):return hashlib.sha256(b).hexdigest()
def read(p):return json.loads((repo/p).read_text())
def write(p,d):p.parent.mkdir(parents=True,exist_ok=True);p.write_text(json.dumps(d,ensure_ascii=False,indent=2)+'\n')
def blob(rev,p):return git('show',rev+':'+p)
assert git('rev-parse','HEAD').decode().strip()==parent and not git('status','--porcelain')
control='XPR-COORD-ASIS-CONTINUATION-0001';run=repo/'.agents/workspace/agent-engineering/runs/coord-as-is-continuation-0001';run.mkdir(parents=True,exist_ok=False)
receipt=read('.agents/workspace/agent-engineering/runs/coord-as-is-integration-0001/integration-receipt.json')
# Verificación material de destinos y justificaciones, sin aceptación semántica automática.
checks=[]
for a in receipt['impacts']:
 if a['source_disposition']!='NO_CHANGE_JUSTIFIED':continue
 p=a['path'];b=blob(receipt['dispatch_reference'],p);c=blob(parent,p);assert sha(b)==a['preimage_sha256']
 primary=[x['path'] for x in receipt['impacts'] if x['task']==a['task'] and x['source_disposition']=='PATCH_PROPOSED']
 explicit=re.findall(r'doc/[\w./-]+\.rst',a['reason']);assert all((repo/x).is_file() for x in explicit)
 if 'Coordinación conserva autoridad' in a['reason']:category='global_register_review'
 elif 'No se adjudicó defecto' in a['reason']:category='requirements_adjudication'
 elif p.endswith('.puml'):category='diagram_semantic_review'
 elif explicit:category='cross_document_link_review'
 else:category='scope_and_nonduplication_review'
 checks.append(dict(task=a['task'],worker=a['worker'],path=p,reason=a['reason'],preimage_sha256=sha(b),current_sha256=sha(c),changed_since_dispatch=b!=c,primary_proposals=primary,explicit_targets=explicit,category=category,disposition='STRUCTURAL_REVIEW_PASS_SEMANTIC_REVIEW_OPEN'))
assert len(checks)==80
write(run/'no-change-review.json',dict(control=control,baseline=parent,rows=checks,categories=dict(collections.Counter(x['category'] for x in checks)),changed=sum(x['changed_since_dispatch'] for x in checks),scope='Existencia, identidad, destinos y justificación estructural; no equivale a aceptación semántica.'))
# Conciliar cinco dimensiones con evidencia auténtica de los dos productores y Portal.
findings={}
for f in (repo/'.agents/workspace').glob('*/runs/w0*-as-is-0001/*/findings.json'):
 d=json.loads(f.read_text())
 for x in d['findings']:findings[x['id']]=dict(task=d['task'],path=f.relative_to(repo).as_posix(),sha256=sha(f.read_bytes()),claim=x.get('statement',x.get('claim')),source_revision=d.get('worker_revision',d.get('revision',receipt['baseline'])))
portal='.agents/workspace/portal-api/runs/coord-portal-evolution/'
net=read(portal+'net-control-v0.2.0.json');sem=read(portal+'semantic-boundaries-candidate-v0.3.0.json')
relations=[('SEM-01',['BR-01','BR-02','D02-F01','D02-F03'],['NET-EV-01','NET-EV-03'],'Resultado, intento, generación, SID y propietario no equivalentes; el éxito retenido no prueba vigencia.'),('SEM-02',['BR-05','AUD-02'],['NET-EV-01','NET-EV-03'],'Payload de callback, nodo vigente y campos releídos requieren oráculos separados.'),('SEM-03',['AUD-01','AUD-02','AUD-05','D03-F04'],['NET-EV-04'],'Inventario y preferencia no identifican productor ni pista; relación con destino es analogía, no protocolo compartido.'),('SEM-04',['BR-02','TS-05','TS-06','D02-F03','D02-F05'],['NET-EV-02','NET-EV-03'],'Publicación, observación, transporte y admisión de efectos separados.'),('SEM-05',['BR-03','BR-06','TS-02','D02-F04','D02-F06','D04-F02'],['NET-EV-05'],'Retiro lógico, STOP dirigido, finalización y limpieza no equivalentes; OTA de kit separada de Installer.')]
rows=[]
for id,ids,nets,conclusion in relations:
 rows.append(dict(id=id,authority=next(x for x in sem['dimensions'] if x['id']==id),findings=[dict(id=i,**findings[i]) for i in ids],net= [next(a for a in net['activities'] if a['id']==n) for n in nets],conclusion=conclusion,disposition='DOCUMENTARY_CONCILIATION_CANDIDATE_NATIVE_OPEN'))
provenance=read(portal+'destination-provenance.json');src=[]
for x in provenance['rows']:
 data=blob(receipt['baseline'],x['path']);src.append(dict(path=x['path'],routine=x['routine'],expected=x['sha256'],actual=sha(data),equal=sha(data)==x['sha256'],lines=[x['first'],x['last']],range_valid=0<x['first']<=x['last']<=len(data.splitlines())))
write(run/'net-sem-reconciliation.json',dict(control=control,baseline=receipt['baseline'],net_activities=net['activities'],dimensions=rows,destination_sources=src,portal_authorities={p:sha((repo/p).read_bytes()) for p in [portal+'net-control-v0.2.0.json',portal+'semantic-boundaries-candidate-v0.3.0.json',portal+'destination-provenance.json']},limits='No nueva ejecución de red, no causalidad nativa, no cambio de protocolo ni aceptación de requisitos.'))
# C03: controles estáticos reproducibles, sin simular un render.
refs=[];missing=[];diagrams=[];svgs=[]
doc=repo/'doc'
for f in sorted(doc.rglob('*.rst')):
 raw=f.read_text(); lines=raw.splitlines();targets=[]
 for m in re.finditer(r':doc:`([^`]+)`',raw):targets.append(('doc',m.group(1)))
 for i,line in enumerate(lines):
  if line.strip()!='.. toctree::':continue
  for l in lines[i+1:]:
   if not l.strip():continue
   if not l[0].isspace():break
   v=l.strip()
   if v.startswith((':','..')) or '://' in v or v=='self' or '*' in v:continue
   targets.append(('toctree',v))
 for kind,t in targets:
  v=t.rsplit('<',1)[-1].rstrip('>').strip();p=(doc/v.lstrip('/') if v.startswith('/') else f.parent/v).with_suffix('.rst');r=dict(source=f.relative_to(repo).as_posix(),kind=kind,target=v,exists=p.is_file());refs.append(r)
  if not r['exists']:missing.append(r)
for f in sorted(doc.rglob('*.puml')):
 raw=f.read_text();diagrams.append(dict(path=f.relative_to(repo).as_posix(),sha256=sha(f.read_bytes()),markers_valid=raw.count('@startuml')==raw.count('@enduml')==1))
for f in sorted(doc.rglob('*.svg')):
 try:valid=ET.parse(f).getroot().tag.split('}')[-1]=='svg'
 except ET.ParseError:valid=False
 svgs.append(dict(path=f.relative_to(repo).as_posix(),valid_xml=valid))
write(run/'document-static-review.json',dict(control=control,rst=len(list(doc.rglob('*.rst'))),references=refs,missing=missing,diagrams=diagrams,svg=svgs,sphinx=shutil.which('sphinx-build'),plantuml=shutil.which('plantuml'),native_qualification='NOT_EXECUTED',limitations='No parser RST ni render; los SVG existentes no prueban correspondencia con las fuentes nuevas.'))
# Preparación residual: nuevas tareas del PBI existente; ninguna depende de aceptación institucional del lote anterior.
# Cada criterio fija un producto material y un límite discriminante.
plans={1:[('R01','Caracterizar límites observables HLS','Construir tabla de pares indistinguibles y casos con señal discriminante desde ventanas y registros existentes; identificar evidencia mínima para distinguir atraso, reinicio y nueva instancia. No repetir la suite ni inventar umbral.','hls-characterization'),('R02','Conciliar correlación de intento y seek','Contrastar BR-01–06 con D02-F01–06 y SEM-01/02/04/05; matriz resultado tardío, host cambiado, retiro sin SID y playing ajeno, con oráculo separado y propuesta de experimento aislado; no cambiar protocolo.','connection-lifecycle'),('R03','Precisar finalización y entrega TS','Derivar tabla de propiedad y transferencia listener/cliente/sucesor/origen de TS-01–06; cubrir envío parcial, sucesor retenido, PMT y stop; identificar pruebas discriminantes mediante dobles, sin red real.','resource-lifecycle'),('R04','Delimitar continuidad Range y temporales','Revisar diferencia histórica ReadVodRange por rutina; casos de cambio de entidad, discontinuidad PTS y cancelación de temporales con fuente exacta y límites de muestras; proponer oráculos sin duración exacta ficticia.','resource-lifecycle'),('R05','Conciliar identidad de pista entre productores','Cruzar AUD-01–06 con D03-F02–05; matriz inventario desconocido/retenido/vacío, PID/ordinal, elección manual y retorno directo; separar estado y audio audible, sin prueba física.','audio-equivalence')],2:[('D01','Priorizar evidencia residual de equivalencia','Conservar 164 identidades y niveles; para los 27 L5 prioritarios documentar por método hipótesis discriminante, evidencia existente, arnés y condición de promoción; no extraer CIL completo ni promover L5.','artifact-qualification'),('D02','Conciliar fronteras SEM de Bridge','Cruzar D02-F01–06 y BR-01–06; distinguir admisión, SID, época, propietario, resultado HTTP, retiro y finalización; proponer casos discriminantes sin alterar protocolo, sin STOP real.','connection-lifecycle'),('D03','Precisar oráculo del encoder efectivo','Documentar tabla de selección estática QSV/NVENC/AMF y alternativa libx264 por revisión, más diseño de Spike discriminante y oráculo de argumentos; no ejecutar Spike ni activar encoder/hardware sin autorización específica.','audio-equivalence'),('D04','Delimitar admisión y efecto de paquetes','Separar D04-F01–06, AUT-01–07 y SEM-05; matriz de autoridad, selección manual, validación ZIP, publicación y limpieza, indicando qué oráculos faltan; mantener fail-closed, sin OTA, instalación ni presupuestos nuevos.','installer-decompilation'),('D05','Precisar plan de cualificación STA','Cruzar cinco arneses, cuatro perfiles, N01–N08 y propietarios; matriz de capacidades aislables frente a Windows STA y criterios verificables de cierre; no ejecutar originales ni instalar distribución.','bridge-decompilation')],3:[('Q01','Evaluar staging experimental y custodia','Inspeccionar 14 contratos y 127 registros del candidato inc-0019; distinguir casos aislables y efectos, revisar rutas CLI/API/check-only, destino parcial y límites; reproducir sólo casos puros con preflight sin instalación/activación, conservar fallas. CST sin definición queda abierto.','build-engineering'),('Q02','Rastrear artefactos históricos por identidad','Construir matriz de los cinco artefactos por perfil con hashes exactos, fuentes, registros y localizadores disponibles; búsqueda dirigida en objetos/archivos de custodia autorizados, no regenerar ni ejecutar EXE; distinguir ausencia local de inexistencia.','roku-build-reconstruction'),('Q03','Aislar discrepancias de calidad y preparar X02','Comparar las cuatro discrepancias históricas contra revisiones exactas, identificar causa y prueba mínima sin alterar oráculos; ejecutar sólo controles estáticos/puros autorizados; conciliar inventario de 30 insumos X02 y plan de render, sin repetir DNS ni adquirir/instalar.','workspace-integrity')]}
backlog=read('doc/project-management/planning/backlog/tasks.json'); existing={x['id'] for x in backlog['items']}; contracts=[]
for w,items in plans.items():
 folder=base/'dispatches'/f'worker-0{w}';original=json.load(open(next(folder.glob('*task-contract.json'))));old={t['id']:t for t in original['tasks']};head=receipt['workers'][str(w)]['head'];tree=receipt['workers'][str(w)]['tree']
 official={1:'worker-01-inc-0021',2:'worker-02-inc-0019',3:'worker-03-inc-0019'}[w]; exec_ref={1:official,2:official,3:'worker-03-inc-0020-private-candidate'}[w]
 tasks=[]
 for unit,title,criteria,ws in items:
  old1=old[f'XPR-TSK-ASIS-{unit}-01'];old2=old[f'XPR-TSK-ASIS-{unit}-02'];tid=f'XPR-TSK-ASIS-{unit}-03';assert tid not in existing
  paths=sorted(set(x['path'] for x in receipt['impacts'] if x['task'] in [old1['id'],old2['id']]))
  evidence=[f.relative_to(repo).as_posix() for f in sorted((repo/'.agents/workspace').glob(f'*/runs/w0*-as-is-0001/XPR-TSK-ASIS-{unit}-*/findings.json'))]; assert len(evidence)==2
  peer={'R02':'D02','D02':'R02','R05':'D03','D03':'R05'}.get(unit)
  if peer:evidence.extend(f.relative_to(repo).as_posix() for f in sorted((repo/'.agents/workspace').glob(f'*/runs/w0*-as-is-0001/XPR-TSK-ASIS-{peer}-*/findings.json')))
  task=dict(id=tid,pbi_id=old1['pbi_id'],unit=unit,title=title,priority=old1['priority'],type='qualification',status='ready_for_preflight',assignee=original['recipient'],authority='conditional_dispatch',dependencies=[],prior_evidence_tasks=[old1['id'],old2['id']],acceptance=[criteria,'Registrar identidades, hipótesis, resultados o impedimento preciso; cada tarea termina awaiting_review, nunca autoaceptada.'],skills=old1['skills'],required_gates=old1['required_gates'],write_scope=[f'.agents/workspace/{ws}/runs/w0{w}-as-is-0002/{tid}/'],documentation_impact=[dict(path=p,preimage_sha256=sha(blob(parent,p)),mode='proposal_or_justified_no_change') for p in paths],evidence_refs=evidence,ready_gate='Verificar padre privado, originales del contexto, fuente exacta, alcance y capacidad; si falla una operación, continuar las otras.',products=['execution-state.json','evidence.json','findings.json','documentation-impact.json','manifest.json'],perspective='AS_IS')
  tasks.append(task)
 contract=dict(id=f'XPR-COORD-W0{w}-ASIS-0002',version='1.0.0',recipient=original['recipient'],assignment=original['assignment'],assignment_sha256=original['assignment_sha256'],authority_base_sha256=original['authority_base_sha256'],previous_control=original['id'],official_checkpoint=official,execution_parent=dict(reference=exec_ref,head=head,tree=tree),candidate_reference=dict(head=parent,tree=git('rev-parse',parent+'^{tree}').decode().strip()),as_is_baseline=receipt['baseline'],next_checkpoint_conditional={1:'worker-01-inc-0022',2:'worker-02-inc-0020',3:None}[w],state='AUTHORIZED_CONDITIONAL_PREFLIGHT',scope='AS_IS_RESIDUAL_QUALIFICATION_ONLY',source_identities=original['source_identities'],tasks=tasks,prohibitions=original['prohibitions'],coordination_only=original['coordination_only'],publication='PRIVATE_CUSTODY_ONLY_IF_BLD07_REJECTS; never overwrite prior candidate or manifest; no institutional advancement W03',old_tasks='All previous tasks awaiting_review; use as evidence, no repeat or self-acceptance',policy='No authorization of BLD07 change; no X02 activation; no production changes',context_layers=['Authority','Project','Role','Task','Skill','Evidence','Execution'])
 contracts.append(contract)
 write(run/f'worker-0{w}-residual-task-contract.json',contract)
# Plan consolidado sin modificar backlog original; nuevos IDs y alcance trazables.
write(run/'execution-backlog-supplement.json',dict(control=control,version='1.0.0',parent=parent,existing_tasks_status='26 awaiting_review',coordinator={'C01':'custody_recovered; BLD07 authorization pending','C02':'NET-SEM documentary reconciliation executed; native open','C03':'80 no-change structural reviews and static reference checks executed; render/build blocked','C04':'dependency conditioned; no final adjudication','C05':'not authorized before C04','C06':'transition conditioned; residual dispatch permitted'},new_tasks=[t for c in contracts for t in c['tasks']],no_new_assignments=True))
# Preserve reproducibility and stage only new coordination evidence, not policy.
shutil.copy2(Path(__file__),run/'prepare_continuation.py')
print(json.dumps(dict(no_change=len(checks),no_change_changed=sum(x['changed_since_dispatch'] for x in checks),categories=dict(collections.Counter(x['category'] for x in checks)),net=len(net['activities']),sem=len(rows),source_checks=len(src),source_equal=sum(x['equal'] for x in src),source_ranges=sum(x['range_valid'] for x in src),rst=len(list(doc.rglob('*.rst'))),references=len(refs),missing=missing,puml=len(diagrams),valid_puml=sum(x['markers_valid'] for x in diagrams),svg=len(svgs),valid_svg=sum(x['valid_xml'] for x in svgs),tasks=len([t for c in contracts for t in c['tasks']]),w3=contracts[-1]['execution_parent']),ensure_ascii=False,indent=2))
