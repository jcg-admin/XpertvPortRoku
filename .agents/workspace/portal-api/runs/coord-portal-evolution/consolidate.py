"""Integra la evolución NET sin alterar fuentes de producto ni autoridades."""
import hashlib
import json
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
RUN = ROOT/'research/runs/coord-portal-evolution'
PREV = ROOT/'research/runs/coord-portal-consolidation'
REV = 'fca80534b8c85a98a1cda45698944fa412357d67'
APP = 'XuperTV Roku vmanguangua fixed/'


def sha(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()


def dump(p, d):
    p.write_text(json.dumps(d, ensure_ascii=False, indent=2)+'\n')


def rel(p):
    return p.relative_to(ROOT).as_posix()


# Este generador solo transforma preimágenes documentales congeladas.
# La conciliación editorial posterior se conserva en el commit de contenido.
for path in (ROOT/'doc/architecture/portal-api').glob('*.rst'):
    if 'Evolución 0.2.0' in path.read_text():
        raise SystemExit('Transición ya aplicada; no duplicar documentación')

# Inventario de procedencia, sin reconstruir URLs operativas ni valores de sesión.
specs = [
    ('source/a7f19.brs','Api_BuildPortalUrls','Portal','kit, preferencia y población alternativa','URLs ordenadas; alternativa HTTP explícita','E08/E09'),
    ('source/a7f19.brs','Api_OpTask','Portal','operación y kit','contexto de solicitud','E01/E02'),
    ('components/Tasks/9c751.brs','XuperTask','Portal','URLs y contexto de Task','resultado de transporte y preferencia','E06/E07/E09'),
    ('components/Tasks/CodecProbeTask.brs','ProbeOp','Portal-sonda','kit entregado y lecturas actuales','resultado y preferencia','E32–E35'),
    ('components/Tasks/OtaKitTask.brs','RunOtaCheck','OTA','kit, URL de configuración y manifest','resultado de comprobación OTA','E29'),
    ('components/17c82.brs','ImageUrlsForItem','Imágenes','campos de catálogo','lista de imágenes','estática'),
    ('components/17c82.brs','ExpandPosterFallbacks','Imágenes','URLs y estado aprendido de hosts','alternativas de imagen','E36–E38'),
    ('components/5ac93.brs','VodCollectCdns','SLB/medios','respuesta de distribución','destinos derivados de medios','estática'),
    ('components/5ac93.brs','BuildStreamRequests','SLB/medios','respuesta SLB, resultado lógico y kit','solicitudes de medios','estática'),
    ('components/5ac93.brs','LaunchVodStream','Reproducción/Bridge','destino y contexto de reproducción','derivación a consumidor','estática'),
    ('components/Tasks/CodecProbeTask.brs','ProbeCollectVodCdns','Sonda de medios','respuesta SLB','destinos para sonda','estática'),
]
rows=[]
for path, name, family, source, dest, qual in specs:
    full=APP+path
    data=subprocess.check_output(['git','-C',str(ROOT),'show',REV+':'+full])
    text=data.decode('utf-8-sig')
    pattern=r'(?im)^(?:function|sub) '+re.escape(name)+r'\([^\n]*\n.*?^end (?:function|sub)[ \t]*$'
    match=list(re.finditer(pattern,text,re.S|re.M))
    assert len(match)==1,(name,path)
    m=match[0]
    rows.append(dict(family=family,source=source,derived=dest,path=full,routine=name,first=text.count('\n',0,m.start())+1,last=text.count('\n',0,m.end())+1,sha256=hashlib.sha256(data).hexdigest(),qualification=qual))
dump(RUN/'destination-provenance.json',dict(revision=REV,rows=rows,scope='Familias y procedencia estática; .invalid en los experimentos; ningún destino operativo validado ni contacto externo.'))

# Se evolucionan documentos existentes, no se duplican los productos NET.
updates={
'doc/architecture/portal-api/external-destinations.rst': '''Evolución 0.2.0 — Procedencia de destinos dinámicos
--------------------------------------------------

La matriz ``destination-provenance.json`` localiza 11 rutinas de Portal,
sonda, OTA, imágenes y medios por revisión, SHA-256 y rango de líneas.
No transforma esas referencias en una lista autorizada de destinos.
En E36–E38, las alternativas de imágenes se construyen con hosts aprendidos
para rutas públicas; el esquema original se conserva y se eliminan
repeticiones. Fuera de esa clase de ruta no se observó sustitución de host.
Los destinos derivados de SLB/medios permanecen bajo trazabilidad estática.
No se acredita origen auténtico, TLS, DNS, acceso legítimo ni entrega.
''',
'doc/architecture/portal-api/configuration.rst': '''Evolución 0.2.0 — Coherencia de revisión
--------------------------------------

E01 confirma la solicitud estable; E02 inyecta tres lecturas de kit distintas.
La ruta de construcción combina la revisión inicial, la del cuerpo y la
población de hosts obtenida después. El encabezado y el cifrado se modelan
con etiquetas sintéticas; no se inspeccionan claves ni se acredita ejecución
concurrente nativa. E03–E05 separan interpretación dependiente del kit
vigente y respuesta con datos de tipo objeto. La decodificación por doble
falla ante una clave sintética diferente. No es una prueba criptográfica.

Obligación candidata NET-RQ-01: establecer un contexto identificable por
solicitud, conservar la revisión utilizada para construirla y determinar la
admisión del resultado respecto del propietario vigente. El modelo abstracto
M01–M09 discrimina esas dimensiones sin introducir campos de producción.
''',
'doc/architecture/portal-api/host-selection.rst': '''Evolución 0.2.0 — Transporte, resultado y preferencia
---------------------------------------------------

E06 reproduce una respuesta de transporte admitida en un intento posterior,
con código lógico no exitoso y preferencia ya registrada. E07 confirma que
un éxito del primer intento no genera esa escritura. E08–E09 caracterizan
la alternativa HTTP con una población corta de hosts sintéticos. No hubo
solicitudes HTTP reales ni aprobación de downgrade.

E32–E35 ejecutan ``ProbeOp`` con dobles: se descarta JSON malformado antes
de continuar; una respuesta con código lógico no exitoso puede registrar
preferencia; no se genera la misma señal de renovación; la interpretación
cifrada usa el kit recibido por la sonda (decodificación simulada). El límite
observado es cuatro intentos de 6500 ms. No se acredita comportamiento de
red ni equivalencia con ``XuperTask``.

NET-RQ-02 y NET-RQ-08 requieren separar éxito de transporte, forma, código,
coherencia y vigencia, de la decisión de persistir preferencia. El modelo
abstracto no impone una política de failover ante todos los errores.
''',
'doc/analysis/portal-session.rst': '''Evolución 0.2.0 — Renovación y resultados retenidos
-------------------------------------------------

E10 reproduce registro y activación con nodos, registro y datos sintéticos.
E11 inyecta explícitamente un resultado del registro retirado: la rutina
admite sus datos. E12 inyecta una activación retirada tras una nueva solicitud
y cambio de kit: persiste el SN de la nueva solicitud, el usuario de la
respuesta anterior y el marcador vigente; el predicado local resulta válido.
E13 reproduce una nueva persistencia al invocar otra vez el callback.
No se acredita emisión nativa de callbacks tras STOP ni su causalidad real.

E14–E18 discriminan sesión local inválida, guarda de renovación, tratamiento
de error con sesión local válida, esperas 5/10/20/40/60/60 s y reintento
explícito. No se acredita temporizador nativo ni fin de recursos.
E30–E31 caracterizan invocaciones OTA y guarda de renovación; el callback
consulta el Task actual. M01–M09 son obligaciones candidatas, no cambios
al protocolo. La identidad de resultado, sesión local, revisión y operación
permanece diferenciada. NET-RQ-04/06 y SEM-01/02/04/05 siguen abiertos.
''',
'doc/architecture/portal-api/ota-session.rst': '''Evolución 0.2.0 — Monotonicidad y persistencia
--------------------------------------------

E19–E23 reproducen con archivos y registro simulados: un kit activo 12
admite el 11 si el empaquetado es 10; se rechaza 9; los mismos bytes vuelven
a escribirse aun si no se informa cambio; se admite contenido distinto con
la misma versión. No se acredita autenticidad ni instalación real.
E24 verifica alternativa de persistencia cuando falla la relectura inicial.
E25–E26 muestran que, si la escritura simulada altera la copia activa y el
respaldo falla, el resultado informa fallo; la caché aún contiene la revisión
anterior, pero tras reiniciar caché se selecciona el kit empaquetado.
E27–E28 separan caché por generación y lectura de archivos actuales.
E29 verifica los dos destinos sintéticos de OTA y cambio de marcador; E30–E31
la invalidación de preferencia y la guarda de renovación.

El modelo M10–M16 explora una transición lógica cooperativa por revisión,
verificación, staging y confirmación, que preserva el estado previo ante
fallo. Usa una versión estrictamente creciente como hipótesis candidata.
No prueba atomicidad de archivos, autoridad auténtica, concurrencia nativa
ni política de rollback aprobada. El valor de versión no sustituye identidad,
autenticidad ni autorización. D04 continúa separado y fail-closed.
''',
'doc/requirements/portal-trust.rst': '''Evolución 0.2.0 — Disposición de cualificación
--------------------------------------------

NET-RQ-01/02/04: E01–E07 y E10–E18 identifican fronteras discriminantes de
revisión, transporte y renovación. NET-RQ-03/07: E08–E09 y E32–E38 más la
matriz de procedencia identifican diferencias entre familias. NET-RQ-05:
E19–E31 establecen obligaciones de versión, persistencia y cache.
NET-RQ-06/08: E07/E14–E18/E32–E35 caracterizan clasificación, límites y
reintentos. M01–M16 materializan alternativas abstractas, sin autoridad
institucional. No se impone esquema permitido, política de reintento,
monotonicidad o identidad de ocurrencia sin adjudicación. Los ocho
requisitos permanecen candidatos y abiertos.
''',
'doc/quality/portal-contracts.rst': '''Evolución 0.2.0 — Poblaciones independientes
-----------------------------------------

Se preservan los 22 contratos históricos. La nueva población comprende
E01–E31 (configuración, transporte, renovación y OTA) y E32–E38 (sonda e
imágenes), 38/38 observaciones con rutinas recuperadas y dobles. M01–M16
son contratos de un modelo abstracto independiente, no pruebas adicionales
del código productivo. Se conserva cada población, oráculo, fuente extraída,
programa, salida bruta y resultado; ``research/runs/coord-portal-evolution``.
Los resultados satisfactorios confirman caracterizaciones, incluyendo
comportamientos indeseables; no implican conformidad productiva.
No se ejecutó red externa, OTA real, cifrado real ni SceneGraph nativo.
''',
'doc/architecture/portal-api/diagrams.rst': '''Evolución 0.2.0 — Cualificación de fuentes
----------------------------------------

Se actualizan las tres fuentes UML existentes con las fronteras de revisión,
notificaciones retenidas, selección OTA y procedencia de destinos.
El control ``document-qualification.json`` conserva identidades de fuentes,
marcadores, referencias RST, entradas simples de toctree y validez XML de
SVG existentes. No sustituye un parser RST ni la sintaxis PlantUML real.
Sphinx, Furo, Docutils y PlantUML no están disponibles en el perfil
inspeccionado. No se generaron SVG nuevos ni una construcción Sphinx.
Se conserva la adquisición exacta de 30 originales como impedimento
específico de cualificación; sin renovar autorización ni repetir DNS.
''',
'doc/architecture/portal-api/index.rst': '''Evolución 0.2.0
----------------

Las siete obligaciones de evolución pertenecen a XPR-COORD-01.
Se amplían las caracterizaciones de NET-02/04/05/06/07/08 y la procedencia
NET-01, con NET-09 actualizado en fuente. La matriz de control versionada
se conserva en ``research/runs/coord-portal-evolution``. No hay despachos
nuevos, cambios de producto ni nueva autoridad; las obligaciones
SEM-01–SEM-05 se concilian en versión 0.3.0 y permanecen abiertas.
''',
}
for path, text in updates.items():
    p=ROOT/path
    p.write_text(p.read_text().rstrip()+'\n\n'+text)

# Diagramas evolutivos; notas de evidencia, no afirmaciones de atomicidad.
changes={
'portal-components.puml': ''' note right of API
   E02: lecturas de revisiones distintas inyectadas.
   Contexto coherente: obligación candidata.
 end note
 note right of Media
   Destinos derivados del kit y de respuestas.
   Identidad y autoridad no equivalentes.
 end note
''',
'portal-sequence.puml': ''' note over API,Kit
   E01/E02: lectura estable o mezcla inyectada.
   Cuerpo, contexto y hosts pueden leer el kit por separado.
 end note
 note over Task,Parser
   E06: preferencia puede preceder al resultado lógico.
   E32-E35: la sonda usa una política diferente.
 end note
''',
'portal-session-state.puml': ''' note left of Activacion
  E11-E13: callbacks explícitos de resultados retirados
  y repetidos; persistencia mezclada en el laboratorio.
  No acredita alcanzabilidad nativa.
 end note
 note left of EvaluacionLocal
  E20: 12 -> 11 con piso 10.
  E25/E26: fallo de persistencia y recuperación al piso.
  Identidad y publicación siguen abiertas.
 end note
''',
}
cat=ROOT/'research/runs/coord-activity-control/diagram-versions.json'
rows=json.loads(cat.read_text())
for row in rows:
    name=Path(row['path']).name
    if name in changes:
        p=ROOT/row['path']
        p.write_text(p.read_text().replace('@enduml',changes[name]+'@enduml'))
        row['version']='0.2.0'
        row['sha256']=sha(p)
        row['basis']='NET evolution E01–E38; candidate conceptual/static and synthetic scope; render pending'
dump(cat,rows)

# Modelo semántico transversal versionado como nueva evidencia.
previous=PREV/'semantic-boundaries-candidate-v0.2.0.json'
sem=json.loads(previous.read_text())
sem['version']='0.3.0'
sem['previous']=dict(version='0.2.0',path=rel(previous),sha256=sha(previous))
sem['source_revision']=REV
new=[(['E01–E05','E11–E13','M05–M07'],'Contexto y revisión de solicitud, propietario y resultado; no identidad universal.'),(['E02','E12','E27','M04'],'Coherencia de campos, revisión, procedencia e instantánea.'),(['E36–E38','F18'],'Familias de destino y listas alternativas no equivalen a identidad de productor ni pista.'),(['E06/E07','E13','E32–E35','M08/M09'],'Admisión, repetición y persistencia diferenciadas; ocurrencia solo hipotética.'),(['E14–E31','M10–M16'],'Renovación, guarda, persistencia, publicación lógica y finalización; proveedor real pendiente.')]
for row,(refs,note) in zip(sem['dimensions'],new):
    row['evidence']+=refs
    row['portal_evolution']=note
    row['state']='open'
for p in (RUN/'results.json',RUN/'dynamic/results.json',RUN/'model-results.json',RUN/'destination-provenance.json'):
    sem['additional_evidence'][rel(p)]=sha(p)
dump(RUN/'semantic-boundaries-candidate-v0.3.0.json',sem)
print('Documentos actualizados',len(updates),'diagramas',len(changes),'rutinas de procedencia',len(specs))
