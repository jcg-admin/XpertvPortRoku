.. _xpr-project-management-workbook:

Libro de gestión y trazabilidad
===============================

:Control: XPR-COORD-PROJECT-MANAGEMENT-0001, versión 1.0.0.
:Assignment: XPR-COORD-A0001.
:Responsable operativo: XPR-COORD-01.
:Base de auditoría: XPR-COORD-SNAPSHOT-0001, corte 24 de diciembre de 2026.
:Disposición: gestión local, sin aceptación de producto ni promoción.

Autoridades y uso
-----------------

`project-management.xlsx <project-management.xlsx>`_ es una vista de
trabajo. Git conserva la genealogía; los JSON de
:doc:`planning/index` conservan la planificación y las fuentes RST
conservan criterios, decisiones y límites. El libro no admite cambios
operativos por sí mismo. Para corregir un registro, identificar su ID y
localizador, proponer el ajuste en el JSON/RST autorizado, verificar
esquema y diff y regenerar. No editar ni reimportar directamente las
celdas como un mecanismo de adjudicación.

El recorrido recomendado comienza en Dashboard. Filtrar Task Board por
estado, PBI o prioridad. Consultar Execution Register por ID para
distinguir el alcance original, la proyección validada y los pasos
reportados. Buscar el mismo ID en Evidence Register y Dependencies.
El control :doc:`planning/coordination-continuity` cambia al responsable
operativo, no al Assignment ni al Ownership históricos.

La plantilla BABOK se adaptó sin copiar su contenido de ejemplo:
instrucciones y portada se reflejan en Instructions y Project Information;
motivadores, requisitos de alto nivel, alcance, reglas, requisitos de
negocio, funcionales y no funcionales conservan vistas separadas;
la matriz de requisitos y los reportes de cobertura se separan de
asignación y resultados de prueba. References contiene el vocabulario
local. Se usa el patrón de encabezados congelados, catálogos, filtros y
resúmenes calculados. No se usa una tabla dinámica que requiera actualizar
una caché externa. El archivo de referencia conserva SHA-256
``ddb0c54523fe9e471c1bc4994b692e1eb74dce1c3dfa210f9cd250589ee7291f``.

Trazabilidad e interpretación
-----------------------------

El inventario documental parte de las 235 rutas de la instantánea; su
comparación con el índice de conocimiento distingue no indexado de
diferente. No afirma que todas las rutas deban indexarse. Un
``REALIZES`` marcado como ``planning_link`` representa la relación
explícita de planificación tarea–PBI, no una implementación demostrada.
``EVIDENCES`` distingue verificación de bytes de ejecución o validez.
``VERIFIES`` distingue evidencia histórica simulada de evidencia nativa.

Dos contratos históricos de catálogo (F-01 y F-02) tienen requisito,
procedimiento y bitácora enlazados. Los otros cuatro requisitos
funcionales candidatos conservan brecha de enlace a ejecución individual;
las restricciones observadas no son SLA. No hay catálogo aprobado de
requisitos de negocio o de alto nivel. Las 32 tareas de refinamiento
son un subconjunto de las 108 tareas históricas.

Los 21 despachos y 96 registros de estado no se reactivan. La auditoría
verificó 725 referencias declaradas y distinguió 94 en revisión, nueve en
refinamiento, tres en curso por ejecución parcial observada y dos
bloqueadas. Ninguna se acepta a partir de su recepción. La disponibilidad
y el resultado de bytes no sustituyen Definition of Ready ni Definition
of Done, que requieren adjudicación independiente.

Los denominadores vigentes son 78 casos Desktop portables y 362
aserciones Roku locales. El histórico conserva 70 PASS/1 FAIL Desktop
y 352 PASS Roku; las 99 aserciones del replay cruzado y los 79 casos de su productor Desktop no se suman. Los
casos y sus bitácoras se reconcilian en el control de poblaciones de
ejecución. Compilar net48 no acredita ejecución Windows. No se publica
un porcentaje global de avance.

Regeneración y controles
------------------------

Desde la raíz, usar Python con ``jsonschema`` y Node con la biblioteca
``@oai/artifact-tool`` disponible. En el entorno administrado se proveen
``CODEX_PRIMARY_RUNTIME_NODE`` y
``CODEX_PRIMARY_RUNTIME_NODE_MODULES``. No se necesitan macros ni
acceso de red para abrir el Excel::

   build_dir=$(mktemp -d)
   python3 -B .agents/tools/execution_register.py check
   python3 -B .agents/tools/planning_control.py check
   python3 -B .agents/tools/project_management.py "$build_dir/model.json"
   "${CODEX_PRIMARY_RUNTIME_NODE:-node}" .agents/tools/project_management_workbook.mjs \
     "$build_dir/model.json" doc/project-management/project-management.xlsx
   python3 -B -m unittest discover -s .agents/tools/tests -p test_project_management.py

La revisión de salida compara todas las fórmulas del Dashboard contra
las fuentes, y relee los datos exportados. Se verifica equivalencia
semántica, no igualdad binaria entre exportaciones XLSX.

Diagnóstico por etapa
~~~~~~~~~~~~~~~~~~~~~

Mide por separado la generación del JSON, la escritura del XLSX por
Node y la relectura del libro. Conserva revisión, comando, tiempo
transcurrido, código de salida y huellas. El generador escribe el JSON
al terminar: a los 45 segundos sin archivo, el muestreo aún encontró
la auditoría de tareas en las consultas Git por ruta. Ese límite de
observación no demuestra un fallo de validación ni del escritor Node.

Como aceleración opcional, en una copia Git descartable de la
revisión probada se preparó y
verificó el índice de historial nativo, sin cambiar las validaciones::

   git config --local core.commitGraph true
   git commit-graph write --reachable --changed-paths
   git commit-graph verify
   python3 -B .agents/tools/project_management.py "$build_dir/model.json" --summary "$build_dir/summary.json"

En ``b2dfc96c``, el modelo terminó con código 0 sin índice en 127.439 s
y con índice en 15.399 s, más 1.617 s de preparación del índice.
Ambas corridas produjeron el mismo modelo al interpretar el JSON,
incluido el orden de filas: 63 hojas, 11 846 filas, 306 rutas auditadas
y 118 documentos de gestión. La diferencia de bytes quedó localizada
en el orden de claves de ``own_sprint``. El cotejo semántico no equivale
a igualdad binaria.

El escritor Node, invocado con el modelo de esa misma revisión según
la receta de regeneración, terminó con código 0 en 33.442 s. La
relectura estricta del XLSX y el cotejo de fórmulas siguen siendo
validaciones separadas; la salida del escritor no las acredita.

Tras corregir el evaluador de sumas de COUNTIF y la comprobación
independiente de métricas opcionales, la relectura estricta del libro
recalculado de ``b2dfc96c`` verificó 63 hojas, 122 393 celdas de datos
y 166 valores de fórmulas, sin errores. La huella SHA-256 del libro
recalculado fue
``21ab4f378024887f4291555d52074cf97bb51e545592dee684a42ed6f703a0ef``;
la del recibo JSON fue
``8eb8b3b1cd6b97c550d15b9f899c264ff4dfd6089979e12f2eb086381648a634``.

Para repetir la comprobación, conserva por separado el modelo, el
libro escrito y su copia recalculada. Usa rutas privadas::

   python3 -B .agents/tools/project_management_verify_workbook.py MODEL_JSON WORKBOOK_XLSX RECALCULATED_XLSX

El recibo vincula la revisión, la huella del recalculado y los
conteos verificados. No acredita el libro de una revisión posterior
ni la cualificación del producto.

Ascendencia histórica y disposición del libro
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

``operating_ancestor_present`` indica si Git comprobó que el commit
``required_live_ancestor`` de la conciliación de requisitos es ancestro
del HEAD exportado. No indica si se pudieron generar, releer o cotejar
las hojas. El recibo distingue ``required_object_unavailable``,
``required_object_not_commit``, ``not_ancestor``, ``check_error`` y
``verified``; sólo este último conserva el indicador en verdadero.

En el corte ``d0adf663``, el repositorio no era superficial pero no
contenía el objeto ``13aae673e58e478e7b4d98e19ac7b72e5c5384dc``.
``git merge-base --is-ancestor`` devolvió 128, no 1. Por eso no se puede
demostrar la relación; no se afirma divergencia ni pérdida universal.
Véase :doc:`planning/continuity-loss-d05`. Para comprobar una copia
local, usa el SHA requerido por el control y la revisión del recibo::

   git cat-file -t "$required_live_ancestor"
   git merge-base --is-ancestor "$required_live_ancestor" "$revision"

La relectura estricta puede pasar para esa revisión y el libro seguir
marcado como vista previa. No sustituye al libro operativo ni adjudica
cualificación, C06, BLD07 o Quality Gate. Mantén AUD-DOC-01 y AUD-REV-01
pendientes de reconciliar el corte. Las unidades en revisión semántica o
reconciliación de revisión y las brechas de enlace individual de
AUD-TRACE-01 deben resolverse con sus fuentes, no cambiando el marcador.

Pendientes y portabilidad
-------------------------

Action Register deriva del registro de obligaciones directas. La
siguiente ejecución técnica es D05: reproducir el retiro incorrecto ante
reemplazo de ruta y cualificar el comportamiento sin borrar objetos
ambiguos. D02/R02, perfiles, cierre documental y pruebas nativas mantienen
su orden y sus fronteras. No se ejecutan pruebas físicas, OTA ni
intervención externa en este incremento.

La postimagen esperada de ``doc/architecture/audio.rst`` se encontró
en ``ce025f53f6772f94cccab42a9fbb40fd594c2dd6``. El último cambio
registrado en la instantánea es
``41264ed390e7dc8aa9ebe46b1151f3494c85155d``. La diferencia queda
explicada como edición posterior; la regla del control histórico aún
requiere adjudicación y no se cambió.

La base no contiene ``.gitattributes``. La inspección de los 4,637
archivos de la base detectó 4,377 con LF, 179 sin finales y 81
clasificados binarios por Git; no se observó CRLF en índice ni árbol.
Se difiere versionar atributos y se conserva la configuración local
documentada para Windows. No se renormalizaron rutas ni se modificaron
binarios, evidencia histórica o archivos sujetos a hashes.
