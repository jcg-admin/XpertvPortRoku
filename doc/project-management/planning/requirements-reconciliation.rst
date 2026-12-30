.. _xpr-requirements-reconciliation:

Conciliación de requisitos y trazabilidad
=========================================

:Control: XPR-COORD-PROJECT-MANAGEMENT-AUDIT-0001.
:Responsable: XPR-COORD-01.
:Autoridad: disposición de Dirección; no es aprobación de producto.
:Base de esta prueba: instantánea 0002, anterior a D05 y D02/R02 posteriores.

Política de identidad
---------------------

Los identificadores REC, NET-RQ, CAP, UC, QG y los de campañas se
conservan sin renumerar ni se reutilizan para otras familias. El
registro y el índice de conocimiento son autoridades de la identidad
XPR-DOC/XPR-KU. Un tramo reubicado conserva su identidad si se coteja
con su preimagen exacta; un tramo modificado queda pendiente de
conciliación, no adquiere otra identidad automáticamente.

Las etiquetas NFR-SOURCE dependientes de la línea se preservan sólo
como referencias históricas. Las observaciones se rastrean por su
unidad de conocimiento, su selector de vista y el enunciado localizado,
no por un ID nuevo de requisito. Varias observaciones de una unidad
no son varios requisitos aprobados. Cada alta formal requiere fuente,
criterio, revisión, autoridad y adjudicación. D05 conserva su ID en
el HEAD que lo introdujo; esta copia no lo fabrica ni lo renumera.

Tipo y atributo no son estados. Se separan autorización, aprobación,
implementación, cualificación, vigencia, disponibilidad y adjudicación.
La matriz de contexto no transforma una mención de casos en una
verificación. La vista relacional permite varios casos por requisito
y varios requisitos por caso, y deja ausentes los tramos no demostrados.

Fuentes y verificación
----------------------

Editar el JSON ``requirements/reconciliation.json`` junto con la
autoridad RST. Validar su esquema, el registro y el índice; regenerar
el modelo y el libro conforme a :doc:`../project-management-workbook`.
Para validar contra el archivo generado, fijar ``XPR_WORKBOOK_PATH``
al XLSX que se pretende revisar, y ``XPR_BABOK_TEMPLATE`` a la
plantilla original si no está junto a la instantánea.

Cotejar Knowledge Unit Audit y Document Inventory por clave, no por
número de fila. Revisar por separado requisitos, observaciones NFR,
contratos, campañas, riesgos, controles y relaciones. El censo de
fuentes de pruebas no acredita análisis individual de todas las
campañas. Los estados pendientes permanecen visibles en la columna
Disposition. La vista previa no sustituye la versión operativa de
Library; requiere integrar y volver a verificar sobre el HEAD vigente.

Criterio de integración
-----------------------

El corte debe contener el incremento operativo posterior a D05 y el
HEAD identificado por Dirección para D02/R02. Verificar que el delta
no altera código ni evidencias técnicas de esos incrementos. Resolver
conflictos sólo en fuentes de gestión, volver a generar desde Git, y
ejecutar los controles, oráculos independientes del libro y Git Gate.
No publicar el preview como gestión vigente ni promover BLD07.

Revisión documental y nueva comprobación
----------------------------------------

El registro ``requirements/semantic-review.json`` conserva
adjudicaciones documentales por unidad, ruta y preimagen. Una
preimagen desplazada pero íntegra conserva su disposición; una
unidad cuyo contenido cambió vuelve a conciliación. Las notas de
revisiones privadas y los modelos no se promueven a requisitos
aprobados. El tablero distingue revisión documental de aceptación.

Se volvió a ejecutar el verificador retenido de inc-0015 en un
laboratorio aislado. Se restituyeron sus localizadores históricos
por copia o enlace a las fuentes preservadas, sin cambiar el
verificador ni los originales. Se comprobó la igualdad estructural
con el resultado histórico. No se reejecutó BrightScript ni se
probó Roku OS o Windows. Las 29 filas son casos únicos con tres
columnas de fase, no 87 ejecuciones independientes. Los oráculos
T06/T07 y H04/H12/H13 comprueban las fronteras documentadas de
REC-03 y REC-04, no la entrega efectiva ni la continuidad de PTS.

Partición y alias históricos
----------------------------

La clasificación primaria es exclusiva. Un requisito funcional puede
tener atributos de rendimiento o seguridad sin aparecer como requisito
no funcional. References conserva las asociaciones de atributo, que no
aumentan el denominador de requisitos ni de cobertura. Sólo los
requisitos del catálogo entran en Coverage Report; las restricciones
observadas y contratos recuperados conservan sus propias referencias y
la unidad XPR-KU de la que proceden, en columnas separadas.

En la edición congelada de la especificación complementaria,
``NFR-SOURCE:19`` corresponde al proxy TS y
``NFR-SOURCE:21`` al presupuesto compartido Bridge. La validación
coteja el texto con el blob de origen y rechaza el intercambio aunque
las dos líneas sigan siendo referencias válidas por formato.

La cohorte original de 436 unidades se preserva por ID en
``requirements/pending-unit-cohort.json``. Knowledge Unit Audit
expone su pertenencia y disposición efectiva sin duplicar la vista ni
confundir pendientes con cierres.

Cola de revisión del corte
--------------------------

Generar la cola fuera del árbol Git con la misma entrada de la RTM::

    python3 -B .agents/tools/project_management.py /tmp/xpr-model.json \
        --review-queue /tmp/xpr-review-queue.json

Cada entrada conserva ID, ruta, revisión, huella y líneas de la
preimagen, estado, prioridad, responsable, revisor y criterio de
salida. La cola es una proyección regenerable, no un registro de
adjudicaciones. No se suma a la cohorte original de 436 unidades.

La primera regla aplicable asigna la prioridad. P0: controles de
ingeniería, dependencias técnicas y restricciones observadas (Business
Analyst y Coordinación). P1: requisitos, negocio, análisis y arquitectura
restantes (Business Analyst y Documentación). P2: las demás fuentes
(Documentación y Calidad). En cada prioridad, conciliar antes las
preimágenes cuya revisión cambió. Cerrar un lote sólo cuando cada
decisión indique la unidad exacta, la evidencia consultada y el límite
de la afirmación. Si no se puede cotejar la preimagen, mantener pendiente.
La decisión se registra en la autoridad documental existente, no en
el archivo derivado ni en un tablero independiente.

Verificar la identidad de candidatos sucesores
---------------------------------------------

Cuando el tramo histórico cambió, preparar fuera de Git una lista
JSON de candidatos explícitos: cada elemento contiene solamente
``unit``, ``old`` y ``successor``. Ambos localizadores incluyen
``path``, ``revision`` (OID completo), ``first``, ``last``
(líneas inclusivas) y ``sha256`` de los bytes del tramo.
El localizador old debe coincidir exactamente con el índice histórico;
el sucesor debe corresponder a una revisión descendiente y al mismo
archivo, identificado inequívocamente en HEAD.

Comprobar la candidatura sin escribir registros, regenerar RTM ni
adjudicar la unidad::

    python3 -B .agents/tools/planning_control.py check-successor-candidates \
        < /tmp/xpr-successor-candidates.json

El resultado ``candidate_identity_verified`` enumera los IDs que
pasaron la comprobación de bytes, genealogía y unicidad. Exige
contenido versionado limpio (índice y árbol de trabajo por separado),
fija HEAD para la consulta del índice y de los sucesores e ignora
redirecciones Git del entorno, objetos de reemplazo y descarga diferida.
Un fallo
rechaza la lista completa. No acredita equivalencia semántica,
revisión independiente, aceptación, ni cambia la disposición de la
unidad. La conciliación real permanece pendiente de la revisión
correspondiente. El ancestro operativo de la RTM es una comprobación
separada; este comando no lo reemplaza.

Lote de revisión histórica de arquitectura
-----------------------------------------

En el corte 1a2dc732 se cotejaron 19 tramos pendientes de
revisión semántica contra su índice exacto. Dieciocho conservan
la perspectiva del baseline 561b6bd691d7fafb275bccfa312793b8e2d51726;
XPR-KU-00013 preserva su base 21c9c841 y evidencia fd0c16cb, con
561b6bd como contraste léxico independiente, no ancestro. El objeto y
árbol histórico 0487167c2f3f3617e58d95742b1f0fc1ef955ff5
están disponibles; los 79 archivos y 44 anclas de
source-inventory.json se cotejaron por bytes, huella y símbolo.
La perspectiva estática y los nueve modelos de vistas no se
confunden con el producto Modelo B. Se proponen disposiciones
documentales delimitadas en semantic-review.json, conservando
las anteriores; su integración requiere revisión independiente.

Dos tramos cambiados se conservan pendientes. Para XPR-KU-00057,
el tramo histórico 1–60 de deadline.rst y su sucesor 1–60 se
diferencian sólo en la ruta de crossbuild.py; evidencia de
presupuesto Bridge y dobles sigue histórica y acotada. Para
XPR-KU-00291, las líneas 1–46 de trazabilidad inicial y el
sucesor 1–54 incorporan una nota de Windows Stage 1/2 que niega
una relación VERIFIES adicional; los seis requisitos REC siguen
históricos, no sustituyen el rediseño posterior. La verificación
de identidad sucesora de ambos no acredita equivalencia
semántica ni altera su disposición.

El ancestro operativo requerido continúa ausente; no se
reconstruye ni se autoriza otra ascendencia. No se genera RTM
ni se otorga aceptación física o funcional por este lote.


Inventario residual del corte documental
-----------------------------------------

La proyección local en 0d7cb461 conserva 325 rutas auditadas,
493 unidades y 436 identidades de la cohorte original. De las
146 unidades pendientes, 110 requieren revisión de significado:
49 tramos en la misma posición, 48 reubicados íntegros y 13 con
adornos de render autorizados por el auditor. Las 36 restantes
presentan cambio o ambigüedad de preimagen y no heredan una
disposición. Las prioridades derivadas son P0 (una conciliación),
P1 (16 revisiones semánticas y cinco conciliaciones) y P2
(94 revisiones semánticas y 30 conciliaciones). Es la proyección
de ese corte, no una adjudicación formal ni una RTM publicada.

Un tramo íntegro sólo es candidato cuando su evidencia permite
distinguir el resultado original y el alcance vigente. Las
revisiones 00064, 00082 y 00169 requieren precisar las
afirmaciones sobre el objeto externo 3c40d679, ausente en el
clon autorizado. Las unidades 00358, 00359 y 00369 citan fuente
Desktop privada d20d0d95 y deben separar recibo de reproducción
independiente. Las 00383, 00385, 00388, 00390, 00397 y 00398
dependen de observaciones atribuidas a 6bfe2e27, ausente; las
partes públicas no acreditan el resultado privado. La 00466
carece de su localizador exacto quality_evidence_locators.json
en el árbol e historial disponibles. No asignar una disposición
sólo por antigüedad o existencia de un recibo. Conservar
cada resultado citado con su restricción y resolver la evidencia
faltante por unidad; no sustituir los originales.

XPR-KU-00057 permanece P0 de conciliación de revisión. El
cambio inicial de ruta en deadline.rst conservaba la afirmación
de compilación histórica, pero el blob antiguo ecd62211d159c1bb8906ce5e2af334c2922aebe1
realiza la compilación de Bridge e Installer y verifica CLR y ZIP,
mientras el sucesor 2ca526594178b7c308f0ae9392a2a0b742494b95
sólo planifica entradas de Bridge. El tramo histórico 1–60
(SHA-256 f27aa2cb8e56fb1d40bfd3c8fa07f70c35fe2711a8d6e0eadb502206c6405007)
y el sucesor inicialmente observado 1–60
(SHA-256 89389ff0d7a710b2acde07739df9a751304529dc20107b629ec52ba2ec235bd3)
no eran semánticamente equivalentes. El ajuste documental
18b89358 separa la ejecución histórica del plan actual; el
plan fue ejecutado con built=false, package_generated=false
y 19 entradas verificadas. Ni el log retenido ni el plan
acreditan una compilación Desktop nueva. Requiere localizar
la preimagen sucesora exacta, comprobación de identidad,
revisión semántica independiente y disposición de la autoridad
documental existente. No cerrar 00057 ni cambiar su denominador
por corregir el texto. El bloqueo de ascendencia 13aae673
permanece separado; no se reconstruye ni sustituye.


Conciliaciones de preimagen pendientes
--------------------------------------

El corte f742bd0a conserva las 36 unidades pendientes de
conciliación con changed_or_ambiguous.
Las preimágenes indexadas se recuperaron por Git y SHA-256; no
falta su identidad histórica. El problema es el cambio de la
representación vigente, o la falta de evidencia que permita
adjudicarla. La comparación por líneas y la unicidad llevan a
dos grupos disjuntos:

* Trece diferencias exclusivamente de longitud del adorno de
  encabezado, sin cambio del carácter ni de las demás líneas:
  00040, 00041, 00043, 00044, 00099, 00252, 00257, 00264,
  00449, 00454, 00458, 00475 y 00476. Se verificó un único
  tramo sucesor y el comando check-successor-candidates aprobó
  las 13 identidades sobre f742bd0a. No se amplía la regla
  histórica render_adornment_only ni se hereda la disposición.
  Requieren revisión semántica y autoridad existente; en 00449
  (P1) conservar además la frontera de evidencia Desktop D03.
  Los otros doce siguen P2. Un adorno inocuo no prueba la
  corrección de las afirmaciones contenidas.
* Veintitrés diferencias de texto u organización que requieren
  revisión semántica individual, incluso las adiciones que
  conservan todo el contenido anterior. Se clasifican abajo;
  no se recorta automáticamente un tramo a su parte idéntica.

Prioridad P0: 00057, referencia de compilación Desktop sustituida
por un plan de entradas; corrección 18b89358/57993034, sucesor 1–65
SHA-256 67e9388d788b3395ff3e27f02947cec3d18bfd1d24b8717280a8602a1aa249af
verificado por identidad. Falta revisión independiente y decisión
documental, no otro build ni aceptación física.

Prioridad P1:

* 00011: inserción de Session Manager lógico (ccc3dac). Contrastar
  arranque y sesión técnica con el flujo vigente; acceso directo,
  no cuentas propias ni identidad persistente inferida.
* 00015: distribución y fronteras de refactorización añadidas.
  Contrastar las decisiones autorizadas con bootstrap, biblioteca
  local y contrato de Modelo B; no confundir composición de fuentes
  con un paquete ni transferir cualificación.
* 00032: arranque Bridge corregido para no limpiar recursos
  preexistentes; el comportamiento de limpieza anterior se
  delimita como histórico. Verificar ownership de sesión,
  retirada y consumidores en ambas revisiones; sin inferir STA.
* 00291: inserción Stage 1/2 de Windows como evidencia
  suplementaria que explícitamente no añade VERIFIES. Contrastar
  la población y relaciones REC históricas con el registro de
  cualificación, sin adjudicar requisitos actuales ni recontar.

Prioridad P2: 18 cambios sustantivos restantes, agrupados por
el tipo de evidencia que se debe obtener, no por una disposición
común:

* Comandos y ejecutores históricos retirados (00019, 00029,
  00063, 00116, 00184): verificar el commit be8bb8b y los
  ejecutores originales, recipientes y controles conservados;
  confirmar la ruta vigente que los sustituye y no tratar el
  resultado histórico como admisión actual.
* Autoridad de build/herramientas/calidad (00036, 00049,
  00141, 00235): 00036 cambia autoridad ejecutable a
  procedimiento histórico; 00049 incorpora la preparación
  Roku-only vigente; 00141 reemplaza la ruta de crossbuild
  por el plan actual, que no compila; 00235 separa verificación
  vigente de comparación Manguangua. Contrastar con scripts,
  perfiles y evidencias exactos de la revisión, sin modificar
  compuertas, sin preparar un distribuible y sin reproducir
  ejecución física por inferencia.
* Alcance y producto (00201, 00202): transición de propuesta
  histórica a roadmap/visión Roku autónomos y Modelo B. Requiere
  las decisiones de Dirección, backlog y contratos vigentes;
  las dependencias de producto se separan de sus admisiones.
* Gobernanza y ejecución (00203, 00206, 00207, 00231, 00270,
  00275, 00480): roles activos frente a Assignment históricos,
  población histórica frente a registro actual, retirada de
  restricciones operativas y reglas de Git/CI/PR vigentes.
  Requiere los registros auténticos de autoridad y referencias,
  no una nueva autorización o cambio de rama. PM revisará el
  alcance de los cambios, especialmente población y decisiones,
  con Build/DevOps/Security por el alcance de hooks y publicación.

Los dos grupos suman 13 + 23 = 36, de los cuales uno es P0,
cinco son P1 y treinta P2. Los grupos y sus contenidos no son nuevos requisitos,
ni las identidades de candidatos constituyen una adjudicación.
La comprobación de ascendencia operativa de la RTM sigue
separada y pendiente; no se genera un nuevo workbook.
