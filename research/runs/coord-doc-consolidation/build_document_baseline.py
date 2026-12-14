"""Inventario semántico candidato; no traslada ni sustituye autoridades."""
import argparse
import csv
import hashlib
import json
import re
import subprocess
from collections import Counter
from pathlib import Path, PurePosixPath

ACTIVE = '21c9c8415432e9fa060618cd4348eec351a61644'
SOURCE = '510cd22fbec4db40d01f155efb8811b284abccc0'
# Clasificación revisada por responsabilidad; destino provisional, no migración.
# ruta: área, responsabilidad, disposición, destino, perspectiva y riesgo.
CHANNEL = {
 'assembly': ('engineering','Conciliar procedencia, distribución y fuente del puente','SPLIT','engineering/source-reconciliation.rst','original e histórico','Arquitectura del audio y prueba de correspondencia deben conservar localizadores.'),
 'audio': ('architecture','Describir transcodificación y selección de variantes','SPLIT','architecture/audio.rst','histórico y correcciones','Separar reglas de selección, ejecución y regresiones.'),
 'baseline': ('project-management','Preservar el informe inicial E01–E15','ARCHIVE','project-management/succession/baseline.rst','histórico','No actualizar retroactivamente el informe de 8656d3b.'),
 'bridge': ('architecture','Contrato de acuse y retiro de productor','UPDATE','architecture/bridge.rst','histórico y correcciones','Separar acuse de finalización real.'),
 'bridge_flow': ('architecture','Secuencia de formulario, escucha, sesión y proceso','UPDATE','architecture/bridge-flow.rst','original reconstruido','Conservar RID, token, SHA privado y límites de F04.'),
 'build-dependencies': ('engineering','Registrar componentes, metadatos y dependencias candidatas','MERGE','engineering/dependency-register.rst','histórico y candidato','No confundir recepción de bytes con admisión.'),
 'build-engineering': ('engineering','Recuperar cadena de construcción y condiciones BLD01–BLD07','SPLIT','engineering/build-engineering.rst','histórico y candidato','Separar arquitectura de build, procedimientos y resultados.'),
 'build': ('engineering','Construcción y recuperación de candidatos por perfil','SPLIT','engineering/build.rst','histórico y candidato','Los resultados de reproducción pertenecen a calidad.'),
 'catalog': ('analysis','Renovación de sesión, paginación y catálogo','SPLIT','analysis/catalog.rst','histórico y correcciones','Distinguir capacidades observadas, reglas y mecanismos HTTP.'),
 'deadline': ('architecture','Presupuesto temporal y propiedad de sesión','SPLIT','architecture/deadline.rst','histórico y correcciones','No interpretar parámetros de código como latencia medida.'),
 'decompilation': ('engineering','Recuperación CIL/C# y cobertura por token','SPLIT','engineering/reverse-engineering.rst','original reconstruido e histórico','No publicar fuentes privadas; conservar nivel de cobertura y límites.'),
 'desktop': ('architecture','Reconstruir componentes Desktop, instalación y comunicaciones','SPLIT','architecture/desktop.rst','original estático','La lectura de 8656d3b no equivale a ejecución vigente.'),
 'desktop_check': ('quality','Contrastar fuentes, metadatos y ejecutables','MOVE','quality/desktop-check.rst','histórico','No confundir equivalencia de firmas con equivalencia funcional.'),
 'desktop_delta': ('architecture','Contratos Desktop, recurso, build, D04 y F04','SPLIT','architecture/desktop-delta.rst','histórico y candidato','Separar resultados PE, estados históricos y correcciones no activas; inc-0015 privado.'),
 'duration': ('architecture','Flujo de estimación de duración, rangos y ETag','UPDATE','architecture/duration.rst','histórico y candidato','H04 visible no implica cabeceras HTTP nativas ni continuidad PTS.'),
 'epochs': ('analysis','Vigencia, generaciones y eventos tardíos','SPLIT','analysis/behavior-models.rst','histórico y correcciones','Distinguir estado del dominio de variable de generación.'),
 'external': ('engineering','Conciliar distribución externa D con B','MOVE','engineering/external-reconciliation.rst','original e histórico','Preservar dos poblaciones de 164 cuerpos y metadatos separados.'),
 'flows': ('architecture','Componentes, ciclo de vida y flujos recuperados de Roku','SPLIT','architecture/current-flows-persistence-and-operations.rst','original estático','Separar contexto/actores, caso de uso, implementación y hallazgos F01/F02.'),
 'groups': ('architecture','Grupos HLS y cancelación de sondeo','SPLIT','architecture/groups.rst','histórico y correcciones','Retener prueba independiente y condiciones de cancelación.'),
 'installer': ('architecture','Descarga, respuestas y versión de recurso','SPLIT','architecture/installer.rst','histórico y correcciones','Distinguir descarga local, selección y actualización productiva.'),
 'installer_contracts': ('requirements','Contratos recuperados de selección de paquetes y cierre','SPLIT','requirements/installer-contracts.rst','comportamiento recuperado','No convertir observaciones en requisito aprobado; enlazar evidencia D04.'),
 'installer_flow': ('architecture','Secuencia de tareas, estado, cierres y publicación','UPDATE','architecture/installer-flow.rst','original reconstruido y candidato','D04 candidato no es autenticidad OTA ni ejecución STA.'),
 'lab': ('quality','Experimento de cancelación de segmentos y recursos','MOVE','quality/experiments/lab.rst','histórico','Conservar descriptores, entorno y condición experimental.'),
 'languages': ('requirements','Contratos recuperados de selección de audio','SPLIT','requirements/audio-selection.rst','recuperado e histórico','Ordinal/PID no es identidad universal ni política aprobada.'),
 'managed-build-admission': ('engineering','Admisión de entradas y salidas administradas','UPDATE','engineering/managed-build-admission.rst','histórico y candidato','Conciliar SDK/net48 2/2 y autoridades de nueva construcción.'),
 'managed': ('engineering','Inventario PE/CLR/CIL y grafo de llamadas','SPLIT','engineering/managed-inventory.rst','original estático','Lectura de cuerpos no demuestra alcanzabilidad ni ejecución.'),
 'media': ('architecture','Recorridos Live y VOD, concurrencia y recursos','SPLIT','architecture/media.rst','original estático','Separar capacidades, casos de uso y realización técnica.'),
 'network': ('architecture','Contratos HTTP, datos, persistencia y concurrencia','SPLIT','architecture/network.rst','original estático','No inferir servicios vivos, datos válidos o autenticidad.'),
 'operational-profiles': ('engineering','Perfiles AP01–AP05 y restauración privada','UPDATE','engineering/operational-profiles.rst','histórico y candidato','Cinco permisos independientes; no activar propuesta npm.'),
 'ota': ('architecture','Interacción de actualización, vigencia y expiración','SPLIT','architecture/ota.rst','histórico y correcciones','Preservar fail-closed, X01 deshabilitada y frontera productiva.'),
 'package-admission': ('engineering','Fachada de empaquetado y admisión experimental','UPDATE','engineering/package-admission.rst','histórico y candidato','Propuestas brs/bsc no equivalen a adjudicación.'),
 'pipes': ('architecture','Tuberías, codificadores y retiro de procesos','SPLIT','architecture/pipes.rst','histórico y correcciones','Distinguir propietario de recurso, proceso y respuesta.'),
 'player_integration': ('architecture','Ciclo de reproducción y relación VideoPlayer/Task','UPDATE','architecture/player-integration.rst','histórico y candidato','SK, AT y AS no prueban atomicidad SceneGraph ni ejecución física.'),
 'probe': ('quality','Experimento de cancelación del sondeo de codecs','MOVE','quality/experiments/probe.rst','histórico','No extender el resultado al entorno nativo.'),
 'provenance': ('engineering','Procedencia e identidades ART-001–ART-004','MOVE','engineering/provenance.rst','original e histórico','Conservar huellas de artefactos y custodia separada.'),
 'reach': ('engineering','Alcanzabilidad léxica, despacho y reconstrucción Roku','SPLIT','engineering/reach.rst','histórico y candidato','No confundir referencias léxicas con llamadas resueltas; separar regresiones y arquitectura.'),
 'rebuild': ('engineering','Recompilación histórica y contraste de firmas','SPLIT','engineering/rebuild.rst','histórico','Separar receta, condiciones y evidencia; no afirmar igualdad PE.'),
 'recovery': ('project-management','Continuidad y recuperación de investigación','SPLIT','project-management/continuity-plan.rst','histórico y procedimiento','Separar receta técnica de recuperación de estado de proyecto.'),
 'selector': ('architecture','Selección de audio y relación productor/reproductor','SPLIT','architecture/selector.rst','histórico y correcciones','No reclasificar A02–A05 directos y A09.'),
 'session_race': ('architecture','Propiedad, lecturas concurrentes y retiro','UPDATE','architecture/session-race.rst','histórico y candidato','F04 adaptado, respuestas tardías y STA pendiente.'),
 'structure': ('architecture','Inventario estructural de canal y auxiliares','SPLIT','architecture/current-architecture.rst','original estático','El grafo léxico no demuestra cobertura de comportamiento.'),
 'subtitles': ('requirements','Comportamiento recuperado de subtítulos y liberación','SPLIT','requirements/subtitle-contracts.rst','recuperado e histórico','Separar reglas funcionales, temporales y verificación.'),
 'toolchain': ('engineering','Herramientas, dependencias, perfiles y custodia X02','SPLIT','engineering/toolchain.rst','histórico y candidato','250/287 por recibos; falta de recibo no prueba ausencia global.'),
 'transports': ('architecture','Transporte y ciclo de vida de recursos','SPLIT','architecture/transports.rst','original e histórico','Distinguir contratos recuperados, pruebas y límites de sockets reales.'),
 'ts_proxy': ('architecture','Proxy TS, PMT, inventario, selección y entrega','UPDATE','architecture/ts-proxy.rst','histórico y candidato','Actualizar diagrama primera PMT; T10/AT05 no acreditan entrega nativa.'),
 'upstream': ('architecture','Conciliación transversal de flujos y propiedad','SPLIT','architecture/upstream.rst','histórico y reconstruido','Conservar las tres identidades de blob y decisiones; no repetir fetch.'),
 'windows_hls': ('quality','Caracterización de discontinuidades y segmentos HLS','SPLIT','quality/experiments/windows-hls.rst','histórico y correcciones','Extraer representación arquitectónica sin duplicar pruebas.'),
 'workspace-evolution': ('standards','Integridad de evidencia y evolución de autoridades','SPLIT','standards/verification-and-evidence.rst','gobernanza histórica y vigente','BLD07 no se autoautoriza; preservar políticas, digest y revisiones.'),
}
PROJECT = {
 'continuity/verify': ('quality','Verificación independiente de recuperación','MOVE','quality/recovery-verification.rst','histórico','Conservar identidad y denominadores.'),
 'continuity/x01-add0001-confirmation': ('project-management','Confirmación dirigida ADD-0001','ARCHIVE','project-management/continuity/x01-add0001-confirmation.rst','histórico','No ampliar autorización X01.'),
 'continuity/x01-roku-confirmation': ('project-management','Confirmación bilateral X01','ARCHIVE','project-management/continuity/x01-roku-confirmation.rst','histórico','Conservar estado deshabilitado.'),
 'dashboard': ('project-management','Tablero de entregas, responsabilidades y pendientes','SPLIT','project-management/execution-register.rst','histórico y estado','Separar ejecución histórica de estado efectivo.'),
 'governance': ('standards','Autoridad Git G01 y reglas de commit','MOVE','standards/git-branches-commits-and-hooks.rst','normativa vigente','Mantener autoridad y firmas de identidad.'),
 'index': ('project-management','Navegación de gestión del proyecto','UPDATE','project-management/index.rst','navegación','Conservar accesibilidad y etiquetas.'),
 'lessons-learned/continuous-integration': ('project-management','Lección TTQA adaptada y Quality Gates','MOVE','project-management/lessons-learned/continuous-integration.rst','autoridad histórica','Conservar XPR-LL-0001 y SHA de fuente.'),
 'lessons-learned/publication': ('project-management','Lección de recuperación entre sesiones','MOVE','project-management/lessons-learned/publication.rst','histórico','No implica autorización de escritura remota.'),
 'lessons-learned/quality': ('quality','Lecciones de pruebas, recursos y propiedad','SPLIT','quality/verification-model.rst','histórico','Distinguir hallazgo, prueba, obligación y lección.'),
 'objectives': ('business','Objetivos O1–O3 del proyecto','SPLIT','business/business-objectives.rst','objetivos documentados','No inventar estrategia comercial ni necesidades validadas.'),
 'repository-management': ('project-management','Persistencia y destino de escritura','SPLIT','project-management/repository-branches.rst','gobernanza vigente e histórica','Conciliar G02 con autorización local; conservar restricciones.'),
}
DIAGRAM_DOC = {'bridge':'bridge','bridge_flow':'bridge_flow','build':'build','channel':'flows','decompilation':'decompilation','desktop_check':'desktop_check','duration':'duration','installer_flow':'installer_flow','ownership':'bridge_flow','ts_proxy':'ts_proxy','upstream':'upstream'}

def git(repo,*args):
    return subprocess.check_output(['git','-C',str(repo),*args])

def ident(raw):
    return {'size':len(raw),'sha256':hashlib.sha256(raw).hexdigest()}

def tree(repo,rev):
    result={}
    for row in git(repo,'ls-tree','-rz',rev,'--','doc').decode().split('\0'):
        if row:
            meta,path=row.split('\t',1); mode,typ,blob=meta.split(); assert typ=='blob'
            result[path]={'mode':mode,'blob':blob,**ident(git(repo,'cat-file','blob',blob))}
    return result

def title_sections(text):
    lines=text.splitlines(); sections=[]
    for i,line in enumerate(lines):
        if i and re.fullmatch(r'([=~^`-])\1{2,}',line.strip()) and lines[i-1].strip() and not lines[i-1].startswith((' ','|','+','..')) and not re.fullmatch(r'[=~^`-]+',lines[i-1].strip()):
            sections.append({'title':lines[i-1].strip(),'line_start':i})
    for i,s in enumerate(sections):
        s['line_end']=(sections[i+1]['line_start']-1 if i+1<len(sections) else len(lines))
    return sections

def classification(path):
    p=PurePosixPath(path)
    if p.name=='index.rst' and p.parent.name=='doc':
        return ('root','Navegación y autoridad documental','UPDATE','index.rst','navegación','No retirar entradas antes de reconciliar toctree y etiquetas.')
    if p.name=='conf.py':
        return ('root','Configuración Sphinx y tema Furo','PRESERVE','conf.py','configuración','Validar dependencias y no inventar versiones.')
    if p.suffix in {'.puml','.svg'}:
        src=DIAGRAM_DOC[p.stem]; area=CHANNEL[src][0];
        return (area,'Representación gráfica de '+CHANNEL[src][1],'UPDATE' if p.stem in {'ts_proxy','duration','bridge_flow','installer_flow','ownership'} else 'MOVE',f'{area}/diagrams/{p.stem.replace("_","-")}{p.suffix}','gráfico derivado' if p.suffix=='.svg' else 'modelo gráfico','Preservar fuente y SVG; verificar correspondencia y estado de comportamiento.')
    if p.parts[1]=='channel': return CHANNEL[p.stem]
    return PROJECT[p.relative_to('doc/project_manager').with_suffix('').as_posix()]

def section_area(name,default):
    n=name.casefold()
    if any(s in n for s in ('prueba','reproducción','regresión','evidencia','cualificación','resultado','ensayo','verificación','medición','cobertura','contrastes')): return 'quality'
    if any(s in n for s in ('procedencia','recuperación','construcción','receta','dependencias','admisión','recompilación','herramientas')): return 'engineering'
    if any(s in n for s in ('adjudicación','continuidad','pendientes','autoridad','recepción','lección')): return 'project-management'
    if any(s in n for s in ('ciclo de vida','propiedad','generación','vigencia','selección','transición','flujo')): return 'architecture'
    if 'contrato' in n: return 'requirements'
    return default

def main(repo,out):
    active=tree(repo,ACTIVE); source=tree(repo,SOURCE); assert set(active)==set(source) and len(source)==83
    records={}
    for rev,key in [(ACTIVE,'active'),(SOURCE,'candidate')]:
        for f in git(repo,'ls-tree','-rz','--name-only',rev,'--','.agents/workspace').decode().split('\0'):
            if f.endswith('/manifest.json') and len(PurePosixPath(f).parts)==4:
                for r in json.loads(git(repo,'show',rev+':'+f))['artifacts']:
                    if r['path'] in source: records.setdefault(r['path'],{}).setdefault(key,[]).append(r['id'])
    fields=['path','title','responsibility','authority','state','disposition','target','conversion','justification','risks','tests','active_commit','active_blob','active_sha256','candidate_commit','candidate_blob','candidate_sha256','size_bytes','bld07_active_records','bld07_candidate_records','section_count','diagram_pair','review_status']
    rows=[]; sections=[]; refs=[]; diagrams=[]
    for path,v in sorted(source.items()):
        p=PurePosixPath(path); area,resp,disp,target,state,risk=classification(path)
        raw=git(repo,'show',SOURCE+':'+path); ss=[]; anchors=[]
        if p.suffix=='.rst':
            t=raw.decode(); ss=title_sections(t); title=ss[0]['title'] if ss else next((x for x in t.splitlines() if x.strip()),p.name)
            anchors=re.findall(r'^\.\. _([^:]+):\s*$',t,re.M)
            # La clasificación de subsecciones es una propuesta de análisis,
            # no un traslado confirmado ni aprobación de requisitos.
            for i,s in enumerate(ss):
                sections.append({'path':path,'section_id':f'{path}#{s["line_start"]}','title':s['title'],'line_start':s['line_start'],'line_end':s['line_end'],'area_candidate':area if i==0 else section_area(s['title'],area),'review_status':'candidate_section_routing','source_commit':SOURCE})
            for role,target_ref in re.findall(r':(doc|ref|download):`([^`]+)`',t): refs.append({'source':path,'role':role,'target':target_ref})
            for match in re.finditer(r'^\s*\.\. (image|figure)::\s+(\S+)',t,re.M):refs.append({'source':path,'role':match.group(1),'target':match.group(2)})
        else: title=p.name
        pair=''
        if p.suffix in {'.puml','.svg'}:
            pair=str(p.with_suffix('.svg' if p.suffix=='.puml' else '.puml')); assert pair in source
            if p.suffix=='.puml':diagrams.append({'source':path,'svg':pair,'source_sha256':v['sha256'],'svg_sha256':source[pair]['sha256'],'owner_document':f'doc/channel/{DIAGRAM_DOC[p.stem]}.rst','state':'pair_exists_not_rendered','candidate_update':disp=='UPDATE'})
        r=records.get(path,{})
        authority='configuración' if path=='doc/conf.py' else ('vista derivada' if p.suffix=='.svg' else ('registro histórico' if disp=='ARCHIVE' else ('modelo gráfico candidato' if p.suffix=='.puml' else 'documento existente; autoridad semántica por confirmar')))
        rows.append(dict(zip(fields,[path,title,resp,authority,state,disp,'doc/'+target,'NONE; RST/PlantUML/SVG conservados',f'Responsabilidad primaria: {area}; conservar identidad, anclas y referencias',risk,'identidad Git; referencias; toctree; preservación semántica; BLD07'+('; fuente/SVG y render' if pair else ''),ACTIVE,active[path]['blob'],active[path]['sha256'],SOURCE,v['blob'],v['sha256'],v['size'],';'.join(r.get('active',[])),';'.join(r.get('candidate',[])),len(ss),pair,'proposed_not_authorized'])))
    out.mkdir(parents=True,exist_ok=True)
    with (out/'document-disposition.csv').open('w',encoding='utf8',newline='') as f:
        w=csv.DictWriter(f,fields); w.writeheader(); w.writerows(rows)
    baseline={'schema_version':'1.0.0','state':'candidate_not_authorized','active_head':ACTIVE,'candidate_source_head':SOURCE,'population':len(rows),'counts':dict(Counter(PurePosixPath(r['path']).suffix for r in rows)),'dispositions':dict(Counter(r['disposition'] for r in rows)),'changed_since_active':[p for p in source if active[p]!=source[p]],'files':rows,'sections':sections,'references':refs,'diagram_pairs':diagrams,'limits':['Inventario de árbol exacto; clasificación propuesta por responsabilidad y subsecciones heurísticas pendientes de revisión.','No se mueven documentos ni se afirma equivalencia semántica de una migración.','No se incorpora Desktop inc-0015 sin bytes auténticos.','No se regeneran diagramas ni se declara construcción Sphinx.']}
    (out/'semantic-baseline.json').write_text(json.dumps(baseline,indent=2,ensure_ascii=False)+'\n')
    rst=['.. _xpr-document-disposition:','','=============================','Matriz de disposición documental','=============================','',':Estado: propuesta de Coordinación; no autoriza traslado.',f':Población: {len(rows)} archivos de ``{SOURCE}``.',':Fuente: ``document-disposition.csv``. Vista generada; no editar manualmente.','','.. list-table::', '   :header-rows: 1','   :widths: auto','','   * - Ruta actual','     - Responsabilidad','     - Disposición','     - Destino propuesto','     - Riesgo']
    for r in rows:
        rst += ['   * - ``'+r['path']+'``','     - '+r['responsibility'],'     - '+r['disposition'],'     - ``'+r['target']+'``','     - '+r['risks']]
    # El título y su ornamento deben tener la misma longitud.
    rst[2]=rst[4]='='*len(rst[3]); (out/'document-disposition.rst').write_text('\n'.join(rst)+'\n')
    print(json.dumps({k:baseline[k] for k in ('population','counts','dispositions','changed_since_active')},ensure_ascii=False)); print('sections',len(sections),'references',len(refs),'pairs',len(diagrams))

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('repo',type=Path);p.add_argument('out',type=Path);a=p.parse_args();main(a.repo,a.out)
