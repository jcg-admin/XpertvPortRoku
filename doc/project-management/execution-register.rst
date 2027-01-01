.. _xpr-project-management-execution-register:

==============================
Registro efectivo de ejecución
==============================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base del corte de organización: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

La autoridad histórica del tablero se conserva en :doc:`/project-management/dashboard-detail`. Esta vista conserva la población del corte histórico; las asignaciones de ejecución actuales se consultan en los registros de acciones enlazados al final.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Revisión
     - Estado
   * - coord-0031
     - Activa en el corte histórico, 1926 archivos y 988 registros
   * - fd0c16c
     - Candidato documental anterior, 2211 archivos y 1273 registros
   * - W01 inc-0016
     - 14 contratos reproducidos, 58 observaciones
   * - W02 inc-0015
     - Cuatro documentos de control; 45 postimágenes no verificadas
   * - W03 inc-0013
     - 35 caracterizaciones, seis RED, siete GREEN y 54 regresiones
   * - Reorganización documental
     - Rama independiente; no promoción

La transición se mide mediante :doc:`/engineering/document-disposition`.

Control operativo de caracterización
------------------------------------

La proyección JSON de caracterización histórica conserva 108 tareas y 21 contratos. Los seis estados
sin recepción y dos estados replanning no se convierten en aceptación.
El campo ``effective_scope_controls`` identifica la disposición posterior
de alcance; los títulos, criterios y rutas contractuales históricos
permanecen intactos. Véase :doc:`/project-management/planning/product-characterization`.

Asignaciones vigentes por alcance
--------------------------------

La autoridad para la siguiente etapa protegida es :ref:`xpr-dec-0002`;
el cumplimiento local de la revisión de carrera está en
:ref:`xpr-act-0002`. Stage estuvo pendiente en el corte anterior; posteriormente Dirección
informó aprobación, recuperación e integración de PR #41. CI alojada
52709920481 PASS sobre 96570e55; punta experimental 708996ac.
No constituye aceptación del producto. Las asignaciones explícitas de la ronda se consultan
en :ref:`xpr-act-0003` (BA), :ref:`xpr-act-0004` (Architecture),
:ref:`xpr-act-0005` (Quality), :ref:`xpr-act-0006` (Product) y
:ref:`xpr-act-0007` (Video/Audio). La auditoría complementaria, el
caso Search y la corrección documental están en :ref:`xpr-act-0008`,
:ref:`xpr-act-0009` y :ref:`xpr-act-0010`. ACT0005 permanece
pendiente de un libro reconstruido y verificado. El registro conserva los responsables,
rutas, criterios y límites; no se reemplaza el catálogo histórico de
tareas ni se suma evidencia de cohortes distintas.


Relevo operativo de Dirección
-----------------------------

Al 30 de diciembre, Coordinación recibe autorización acotada para
conciliar PR #25 y, después, PR #28. PM/BA conservan
``secure-workflow-publication`` como clave canónica y controlan la
dependencia y avance; Architecture revisa la conservación de ambas
extensiones de media.rst; DevOps/Security fijan base/head exactos y
verifican la genealogía sin excepciones generales; Quality revisa
independientemente los controles y CI del corte; Documentation
registra la integración y retiro sólo tras evidencia. No se abren
actividades duplicadas. En este corte la conciliación está en proceso,
no se adjudica el producto ni se modifica LAB-0013.

POST: PR #25 integrado en experimental f8ccce6612d6661e1969bae09db5e59d33e89320;
CI 52716941219 y limpieza 52717303258 SUCCESS comprobadas. PM
libera la dependencia de #25 para continuar #28; no da por
integrado #28 ni acepta producto en este corte.

POST: conciliación #28 integrada en 1fe67699ac5d828365cd5da1108f0329c3a84635,
preservando 65166f0d y el merge be025f25. Rechazo inicial por
conflicto conservado, recepción separada 52718211958, CI
52718420380 y limpiezas 52718754332/52718997880 SUCCESS.
Concluye esta recuperación puntual, no la cualificación del motor.

Hito privado LAB-0013 (rediseño integral)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Se verificó construcción del Modelo B, versión 2.0.57, fuente
ed37803895fa044669894a659f7725e01dd01757 y herramientas
3ec1352192ae361a6d7503ff08c46ae3521056cf. PR #51 integrado en
6e1b4e62a9cc1b00234cf55d7f50263fbabd32c6, CI hospedada
52723355760 PASS y posmerge 52723902984 PASS.
Las dos fases tienen admisiones de packaging/supervised_lab
positivas sin bloqueos; construcción exit 0, CRC de ambos
archivos verificados y biblioteca embebida byte-idéntica.
El anfitrión distribuible contiene diez entradas (2,239,249 bytes)
y su biblioteca 149. La custodia y verificaciones completas de
identidad se conservan en el expediente privado; este registro
no contiene autoridades, huellas de distribuibles ni material
de instalación.

Estado: construcción verificada; runtime y cualificación física
NOT_RUN, instalación y publicación no ejecutadas. Mantener
LAB-0010 a LAB-0012 inmutables. Los 23 P0 de las 27 etiquetas
(19 claves canónicas) siguen abiertos para aceptación integral.
La ausencia de defecto P0 local confirmado en las poblaciones
verificadas no acredita todos los criterios. Véase
:doc:`/requirements/traceability` y :ref:`xpr-redesign-physical-extension`
para observar el resultado por equipo sólo tras autorización
separada de instalación.


Adjudicación de Dirección y campaña física de LAB-0013
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dirección reconoce la construcción y admisión privada de LAB-0013
(Modelo B 2.0.57), la entrega de los PR #49 a #52 y los 111 commits
productivos adicionales desde 080a98a0: 107 de trabajo y cuatro
merges. Se conserva la revisión integrada
babff5d9961b9ebb2a38b9555c2a826c952f5898. La recuperación experimental
PR #25 y #28 queda concluida; no corresponde intervenir de nuevo
en esos PR.

La instalación manual supervisada por Dirección requiere comprobar
la identidad del ZIP y su recibo de admisión antes de proceder.
No se autoriza instalación automática, OTA, retorno, promoción a
test/main ni publicación estable. LAB-0010 a LAB-0013 permanecen
inmutables; la nueva decisión no concede aceptación funcional.
Quality y Roku Engineering preparan los diez recorridos de
:ref:`xpr-redesign-physical-extension`, primero en el 3940MX y
después en el 3930RW. PM mantiene dependencias y propietarios;
BA vincula el oráculo y resultado por etiqueta/equipo en
:doc:`/requirements/traceability`. Calidad verifica cada evidencia
independientemente y Dirección adjudica; todas las observaciones
físicas iniciales son NOT_RUN.

Las 27 etiquetas/19 claves se mantienen, con 23 P0 y cuatro P1
pendientes de aceptación integral, no 23 defectos confirmados.
Si un frente depende sólo de evidencia física, PM registra esa
dependencia y reasigna temporalmente su capacidad a las revisiones
locales autorizadas de arquitectura, rutas nativas de medios,
seguridad, diagnóstico, CI/CD y conciliación documental. Los
defectos comprobados se corrigen en una línea de desarrollo
independiente y se verifican contra su oráculo; otro laboratorio
requiere necesidad material. No se reabre un frente administrativo
ya concluido ni se duplica el trabajo por etiqueta compartida.

La RTM de babff5d9 permanece VISTA PREVIA: se conserva la verificación
estricta de 64 hojas, 122,964 celdas, 166 fórmulas sin error y tres
continuaciones lógicas, así como 233 unidades pendientes y el
ancestro histórico no disponible. No se modifica el libro de
forma directa ni se exporta de nuevo sin cambio material.

Correcciones reproducidas durante la campaña física
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

La campaña LAB-0013 no bloquea los frentes independientes.
PM/BA conserva los identificadores de alcance AUD-02,
SUB-02, SEC-01, RES-01 y UX-01: Media/Video corrigen la
confirmación de idioma cuando el inventario llega tarde;
Security/Library restringen el acceso a almacenamiento
incierto antes de mutarlo y App separa esa condición de
la renovación técnica. Los RED/GREEN y sus límites se
registran en :doc:`/requirements/traceability`; Quality
verifica las poblaciones independientes. No se atribuye
evidencia nueva al paquete admitido. Ningún nuevo laboratorio
se genera por esta corrección ni se anticipa aceptación física.

Comprobaciones de gobernanza y conciliación sucesora
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

DevOps verificó los seis merges previamente reconocidos y
las protecciones observadas de las ramas permanentes. La
configuración de auto-merge no acredita inscripción
automática. Se incorpora pr-audit de solo lectura, con
revisión exacta de head, base, alcance y política; la
respuesta no autoriza ni efectúa el merge. La inscripción
sigue bloqueada sin inmutabilidad verificada del head.
La suite Git 62/62 incluye 20 controles del incremento
630855d7/77bc2b1f; no se suman como poblaciones independientes.
Véase :doc:`/engineering/ci-cd`.

Para la conciliación documental, check-successor-candidates
valida candidaturas sin trasladar autoridad (7fe0e3ef a
b4991751, 13/13 controles independientes). Rechaza repositorio
ajeno, índice o árbol sucio, referencias de reemplazo,
grafts y marcas que ocultan contenido. Las unidades
XPR-KU-00057 y XPR-KU-00291 sólo acreditan la identidad
histórica/sucesora; ambas conservan conciliación pendiente.
El inventario sigue en 493 unidades, cohorte original 436,
233 pendientes (197 semánticas y 36 de revisión). El
ancestro histórico ausente y la RTM VISTA PREVIA no se
sustituyen. No se generan otras exportaciones por esta
comprobación. Véase :doc:`/project-management/planning/requirements-reconciliation`.


Continuidad autorizada y revisión integral del alcance
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dirección reconoce en 1a2dc732d34866470d935b89e349f8790f549047
los PR #53 a #55, 33 commits de trabajo, tres merges y CI
hospedada aprobada, incluida la posterior al último merge.
Reconoce por alcance los cuatro arreglos reproducidos:
Audio 14/14, subtítulos 40/40, persistencia 60/60 y arranque
17/17. No se atribuyen al ZIP LAB-0013 ni constituyen aceptación
funcional o cualificación física.

PM/BA mantienen los 27 criterios/19 claves existentes y
prioridades 23 P0/4 P1. En :doc:`/requirements/traceability`
se distinguen 13 alcances materializados pendientes de físico,
dos además condicionados por datos/medio/capacidad, nueve
parciales por brechas locales comprobables y tres parciales por
revisión adicional/admisión sin otro defecto confirmado. La
clasificación usa el mapa canónico, backlog, código exacto,
despachos y resumen especializado de la revisión de Quality
del rediseño v1.0.0; falta cotejo directo íntegro PM/BA por
denegación de acceso al original en Library. Registrar ese
impedimento acotado sin detener las asignaciones ejecutables.

Coordinación distribuye los siguientes trabajos por propiedad
de archivos: foco único y arte Live, caché de subtítulos/hosts,
número de episodio, persistencia ordinaria adversa, filas
reales de Inicio/Live y diagnóstico por etapa. Quality verifica
cada RED/GREEN, regresiones y candidato exacto independientemente;
PM libera la dependencia para el siguiente trabajo verificable.
No se duplican tareas ni criterios por una clave compartida.
Los resultados observados se actualizan por entrega, sin declarar
defectos por falta de dispositivo ni inventar disponibilidad.

La automatización de PR ordinarios aún requiere demostrar
identidad y carreras seguras. DevOps/Security mantienen ese
carril separado del experimental y del publicador protegido;
no se autoriza alterar Git Gate ni sustituir protección por CI.
Documentation/BA/Quality mantienen revisión semántica real y
conciliación por ID de las 233 pendientes del último censo
reconocido (197 semánticas/36 de revisión); la identidad
XPR-KU-00057 y XPR-KU-00291 por sí sola no adjudica su contenido.
La recuperación del ancla histórica continúa por fuentes
legítimas independientes; RTM VISTA PREVIA, sin otra exportación
por esta clasificación.

La campaña de LAB-0013 sigue independiente e inmutable.
Se autoriza preparar el siguiente candidato integral y,
ante incremento material revisado, tramitar LAB-0014 con sus
propias admisiones bajo el Quality Gate vigente. No se exige
esperar LAB-0013 ni se emite otro paquete por cada arreglo.
Instalación, aceptación, promoción y publicación estable
continúan reservadas a Dirección. Aplicar continuidad efectiva
hasta completar el alcance local ejecutable o documentar
impedimentos externos específicos, no detenerse sólo por
entregar un incremento intermedio.


Seguimiento del candidato material posterior a LAB-0013
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Se incorpora al registro el corte local de fuentes
d3b85f9a9dbe162175fba4cfdec91aa0b9e6aa1d. La conciliación anterior
a43eac854dfa01f86a265e2a67abae47d561be80 permanece íntegra en Git.
PM y BA no alteran los PBI, criterios ni responsables formales;
la evidencia exacta y estado sucesor están en
:doc:`/requirements/traceability`. Se conservan 27 etiquetas
y 19 claves, 23 P0 y cuatro P1, todas pendientes de aceptación:
20 I-F, tres I-D y cuatro P-R por alcance, no por aprobación.

Los trabajos locales despachados de arte Live, caché/insumo de
subtítulos, numeración de episodios, Home Favoritos/recientes,
navegación Live directa, diagnóstico reciente y registro adverso
de sesión/cooldown/último canal/historial produjeron candidatos
con RED/GREEN y verificaciones independientes por alcance.
Quality también recuperó el watchdog previo sin cambiar el
oráculo. Se conserva la relación con el mismo Sprint Goal;
no se abren tareas duplicadas por criterio compartido.

Siguiente ejecución: SceneGraph/Quality revisan geometría
y foco de las otras vistas; Catalog/Library/Quality revisan
el contrato transversal de caché y precarga pertinente, sin
inventar datos ni mediciones. Security/Library/Portal revisan
los consumidores y matriz SEC-01 restante, clasificando defecto
sólo con prueba localizada; ninguna revisión física se marca
PASS mediante un doble. Se despacha cualquier brecha local
confirmada mediante TDD y revisión independiente, mientras
Build/Quality preparan la admisión del candidato exacto.

La nueva construcción privada LAB-0014 requiere necesidad
material y ambas admisiones automatizadas conformes.
C06, BLD07 y Quality Gate conservan sus condiciones; no
se solicita aprobación humana rutinaria ni se presume
autorización de instalación, promoción o publicación estable.
LAB-0013 y anteriores quedan inmutables; campaña de Dirección
por dispositivo independiente (3940MX y 3930RW).

El frente documental 6f06a8ca registra una proyección de
190 pendientes, sujeta a integración y recálculo independiente;
no modifica la evidencia histórica de la RTM. No se excluyen
unidades por ausencia de ancestro ni se crea nuevo libro.
El carril multimedia experimental y el publicador de workflows
siguen separados del candidato productivo. DevOps mantiene
verificación independiente de las condiciones de publicación.

Continuidad del candidato integrado
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El corte material 5dfa2698ae1c477c587ac3e86b95430b7049eb1a
incorpora avances de Inicio, persistencia de Favoritos, protección
de catálogo/temporadas y control del sobre de merge hospedado.
Los OID de trabajo y resultados dirigidos independientes se
conservan en :doc:`/requirements/traceability`. El registro no
cambia las 27 etiquetas, 19 claves, 23 P0 y cuatro P1: 20 I-F,
tres I-D y cuatro P-R. Ninguna se adjudica por estos resultados.

Siguiente trabajo priorizado: SceneGraph/Quality, UX-02 y acceso
contextual desde Inicio; Catalog/Library/Quality, CAT-02 y
conservación de resultados/propiedad de solicitudes; Security,
Portal y Library, SEC-01 y la matriz de almacenamiento e
identidades. Video/Media/Audio y Roku Engineering conservan
la cualificación de las rutas integrales bajo los contratos
nativos y Modelo B, sin incorporar el motor experimental ni
Bridge obligatorio. Documentation, BA y PM mantienen las
revisiones pendientes en el registro existente, incluida la
conciliación P0 XPR-KU-00057 y las dependencias de evidencia.

Build/Quality verifica el candidato exacto, sin confundir CI,
compuerta, construcción, instalación ni aceptación. LAB-0014
permanece bloqueado mientras no se acrediten las compuertas
y admisiones aplicables; no se construye por esta actualización.
Preservar los laboratorios anteriores. La verificación física
3940MX y 3930RW, instalación y promoción estable mantienen
sus autorizaciones independientes. DevOps mantiene separadas
las pruebas locales de la autenticación/publicación real y
del publicador privilegiado. No se programan ejecuciones futuras.

Complemento de continuidad después del PR 62
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El corte 173f273fc515ef62b9382f48d31247bc3b440908 incorpora
las correcciones verificadas de opciones contextuales de Inicio,
foco de categorías y admisión Live, y revisiones documentales
acotadas. Véase :doc:`/requirements/traceability`. Se conserva
la distribución de aceptación anterior (20 I-F, tres I-D,
cuatro P-R); no se transforma una prueba dirigida en aceptación.

SceneGraph/Quality continúan el contraste transversal UX-02;
Catalog/Library/Quality y Security conservan los criterios de
cierre de CAT-02 y SEC-01. Build/Quality aplica los controles de
QUAL-01 al corte exacto. Los resultados nativos, la cualificación
por dispositivo y el motor experimental permanecen separados.
No cambia el estado de LAB-0014 ni se modifican los anteriores.
Se conservan instalación, aceptación y promoción independientes.
PM/BA y Documentation mantienen la conciliación de revisión
XPR-KU-00057 y XPR-KU-00011 en el registro existente, sin
sustituir su evidencia ni emitir RTM definitiva.

Cierre del incremento visual acotado
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Corte db8161a282f5b20246671f18d921e4f0746efe5c: SceneGraph y
Roku/Video Engineering completan correcciones verificadas de foco
en categorías Live y menús del reproductor. Las dos poblaciones
dirigidas 11/11 y 11/11 se mantienen separadas; las verificaciones
del oráculo visual no acreditan aceptación HD/FHD, decodificación,
audibilidad ni subtítulos visibles.

La revisión de Architecture y Documentation de la frontera
material del Modelo B conserva XPR-KU-00015 P1 pendiente de
conciliación. PM/BA mantiene las 27 etiquetas/19 claves y sus
estados técnicos. Quality conserva la comparación visual y
funcional física, SEC-01/CAT-02 sus condiciones de cierre y
QUAL-01 las admisiones exactas; no se cambia LAB-0014.

Despacho del registro acumulativo de LAB-0013
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Reanudación sobre develop 00d89a1ef757d3f17b8ef110283b287af847665e
y línea experimental 789d7596db8f7eff564110c7e63c84dd5824330d.
Dirección acepta el registro consolidado v0.7.0 como refinamiento
del alcance vigente. No otorga aceptación ni modifica el corte de
LAB-0013/0014. Las observaciones físicas se custodian privadamente;
sólo se trazan localizadores H y verificaciones sanitizadas.

PM y BA conservan el desglose modular existente y la distribución
20 I-F, tres I-D y cuatro P-R de las 27 etiquetas y 19 claves
(23 P0 y cuatro P1). Despacho concurrente por capacidad y rutas,
con revisión de Calidad independiente y base exacta para cada frente:

* UX/UI Design y SceneGraph: scenegraph-navigation-controls,
  catalog-presentation-transform; tema, foco, iconografía original y
  viewport. Verificar contraste, geometría, contraste de estados y
  recuperación de foco. No confundir medición de nodos con pantalla.
* Architecture: roku-source-organization, catalog-state-boundary;
  inventario de consumidores, movimiento de componentes cohesionados,
  imports, contratos SceneGraph, BSC y composición Modelo B.
* Video y Audio: playback-source-recovery, live-vod-attempt-state,
  audio-track-ownership, subtitle-position-boundary; propietario y
  transición efectiva, medios sintéticos y regresiones de sesión.
* Catalog y Live: catalog-pagination-owner,
  catalog-presentation-transform; identidad de página, temporadas,
  búsqueda y retorno. Coordinar exclusión de escrituras compartidas
  con Architecture y SceneGraph.
* Settings y Security: storage-preferences-boundary,
  parental-policy-boundary; verificar lectura, escritura, aislamiento,
  cancelación y preferencia efectiva. No login ni perfiles nuevos.
* PM/BA y Documentation: architecture-rtm-boundary; alcance,
  referencias activas de AGENTS.md, .agents y documentos vigentes,
  con revisión documental independiente. No rehacer 108 tareas
  históricas ni adelantar conciliaciones pendientes.
* DevOps y QA: secure-workflow-publication, media-evidence-freshness;
  plan de candidato exacto, verificación de genealogía y ramas,
  sin aplicar promoción a test mientras Gate y autoridad estén
  pendientes. Motor experimental separado.

Definition of Done: oráculo discriminante RED/GREEN cuando aplique,
regresión local sobre el corte, revisión independiente, G01, revisión
del diff, integridad y CI de integración; limitaciones y residual
documentados. Dirección conserva la aceptación definitiva y la
cualificación independiente, incluso si todos los controles locales
aprueban. Véase :doc:`../requirements/traceability` para la
conciliación de los 38 localizadores.

Continuidad local y restricción del carril de integración
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El candidato local cd2328ac35a4e39549cd95d6a600b46b4ac2b1ce
conserva como ancestro el develop remoto
00d89a1ef757d3f17b8ef110283b287af847665e; la diferencia
comprobada es 90 commits alcanzables desde el candidato y no
desde la base, incluidos merges locales. No constituye una
recepción hospedada ni 90 funcionalidades independientes.

El corte incluye la centralización visual y los recursos
originales, estados de carga y arranque, recuperación Live,
propiedad de pistas, progreso persistido, selección en búsqueda
y Ajustes, fronteras CatalogStateView/PortalService, trazabilidad
y controles documentales. Una corrección de alcance de Portal
mantiene el estado e identidad compartidos en source/PortalService.
Los resultados dirigidos se verifican por su corte y población;
no se trasladan aprobaciones previas, no se adjudican hallazgos
físicos por presencia de cambios ni se alteran los estados de RTM.

DevOps confirma el éxito histórico del receptor en los PR #56–65,
pero registra una restricción efectiva de escritura para el flujo
de nueva recepción. Véase :doc:`../engineering/ci-cd` para las
identidades verificadas y el límite actual. El HEAD remoto develop,
test y la línea experimental permanecen los observados al despacho;
no se modifica ninguno por este registro. La dependencia de
integración afecta sólo publicación y CI hospedada del candidato.
PM mantiene activos los frentes de Ingeniería y Calidad local,
y asigna a DevOps la comprobación de un carril permitido antes
de intentar una nueva transferencia. Estado del candidato:
implementación local e integración hospedada pendiente. No se
promueve a test ni se modifica el NO-GO de LAB-0014.


Seguimiento de Dirección: el nuevo candidato local
eacfc6213b3a92b8734ea89326167f81759f61d9 conserva 103 commits
alcanzables fuera de la base develop 00d89a1e (incluidos merges).
La lectura de referencias remotas confirma develop, test, main y
experimental sin cambio. Se incorporaron localmente el ajuste tardío
de geometría del indicador, el avance observado tras seek y el
control de dependencias del arnés de búsqueda. No se confunden
estas incorporaciones con CI hospedada ni aceptación física.
DevOps conserva el encargo de comprobar el carril ordinario y
determinar la intervención mínima; QA conserva los oráculos de
corte exacto. Sigue pendiente la transferencia, no la autorización
general del trabajo de ingeniería.

DevOps confirmó que el dry-run HTTPS no interactivo no dispone
de autenticación efectiva y que los candidatos locales aún no
son accesibles como objetos GitHub. Dirección sólo tendría que
usar su sesión Git previamente autenticada para importar y
publicar una rama temporal con los controles descritos en
:doc:`../engineering/ci-cd`; el PR y CI posteriores corresponden
a Coordinación y QA. Esta intervención se propone, no se reporta
como ejecutada. No se ha intentado escritura remota durante el
diagnóstico.

Siguiente continuidad de episodios: el candidato local
28b84f7a1bcb99b0a2ceabff12b978df652c3f3f conserva 111 commits
alcanzables fuera de develop 00d89a1e, incluidos merges.
Catalog/Video y QA conservan H21, SER-01/02 y UX-04 en curso:
identidades retenidas y notificaciones terminales por dueño
del modal verificadas en controles dirigidos del corte (31/31,
88/88), y reparación del arnés de búsqueda 9/9. Véase
:doc:`../requirements/traceability` para los OID exactos y
las fases incorporadas al carril Roku. Regresión integral de
candidato, CI hospedada y cualificación física se verifican
por separado. No altera la custodia o la disposición LAB-0014.

Recepción del rediseño en develop
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dirección confirmó la recepción de 867c1576c475944f9993331d59e05bc7febfb8c5
en refactor/qualified-redesign. El PR #66 se integró con el
OID 27f945e5a0079c95dc5e2e776267335639bbee19. Se verificaron
112 commits del candidato sobre 00d89a1e y 113 al incluir el merge
alojado, con ambos padres originales en su orden y el árbol exacto
5223b0d595ca66f6d44378b4a20045a1313ee56b. La CI hospedada del head
exacto completó el run 52893817264 con éxito. En la consulta de
recepción aún no había un run registrado del merge: se verifica
por separado, sin trasladar el resultado del head al merge.

Despacho siguiente sin duplicar los controles ya registrados:

* DevOps y QA: verificar CI del merge, preservación de referencias y
  revisar el ajuste local fc386f4c16fd87f785da9d26ac118ef9d98cc4f0
  de ascendencia del carril experimental. Pendiente de recepción
  independiente; no forma parte del PR #66. Mantener c9eb9f4f
  preservado localmente y la línea experimental independiente.
* Architecture, Library y SceneGraph: continuar fronteras
  cohesionadas, contratos de foco y recursos; revisar consumo
  y composición Modelo B sobre cada corte nuevo.
* Video, Audio, Catalog, Portal y Network: verificar recorridos
  compuestos, continuidad de reproducción y estados observables;
  preservar autonomía Roku y contexto local sin login.
* Security y Quality: verificar aislamiento, errores de persistencia,
  cierre de propietarios y regresión, sin sustituir evidencia física.
* PM/BA y Documentation: conservar los 38 hallazgos, las 27 etiquetas
  y 19 claves canónicas; mantener sus oráculos y estados según
  :doc:`../requirements/traceability`. No regenerar RTM sin cambio
  material de su base documental.

LAB-0014 permanece NO-GO por la adjudicación pendiente de 56b162a6.
No se transfiere a test ni se genera el ZIP del nuevo laboratorio
hasta superar el Quality Gate de admisión. Esta recepción no
constituye aceptación física o definitiva.

Incremento combinado posterior al PR 66
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El corte local 4cd43fab combina los trabajos siguientes sin
publicación ni aceptación implícitas:

* DevOps: fc386f4c, ascendencia y PR de encargos experimentales
  por carril explícito. 20 pruebas de flujo, 6 de merges alojados
  y 4 de entrada POSIX. Conserva Git Gate y controles de carrera.
* Architecture y Library: c4e1169d, almacén compartido de
  progreso separado del ciclo de reproducción y sin dependencia
  de su estado en Home. 35 fases dirigidas PASS.
* Audio: e227c904, equivalencia regional y rechazo de pistas
  ambiguas. RED 6 PASS y 2 FAIL; GREEN 8/8.
* Catalog, Network y Quality: 43e89774/560a2804, respuesta Live
  ligada al contexto técnico, sin dependencia de persistencia
  local; error de episodio atendido por dueño propio. 10/10 y
  13/13 dirigidos en sus cortes, poblaciones independientes.

Los siguientes responsables conservan sus criterios vigentes:
QA, regresión combinada y CI del head exacto; DevOps, recepción
y preservación de los OID; Architecture, contratos y composición
Modelo B; Media, piel visual y recorridos físicos con Audio,
Catalog, Network y SceneGraph. No usar la suma de las pruebas
como una medida única de cobertura. CI combinada hospedada
pendiente; no se construye ni instala por este registro.

Git Gate histórico reprodujo rechazo del OID 56b162a6 (rc 1,
autor y committer incorrectos). La comprobación de admisión
contra evidencia anterior y nuevo HEAD rechazó (rc 2,
revision_not_adjudicated y delta no cualificado, entre otras).
Se conserva LAB-0014 NO-GO; editar una política no adjudica el
incidente ni produce evidencia nueva. RTM VISTA PREVIA.

Audio/Subtitle entrega 3b1951c3, hijo de 70d558b0: selección
regional de subtítulos tras recuperar fuente, conserva modo de
sistema y no restaura coincidencias ambiguas. RED 30 PASS y 2
FAIL; GREEN 32/32, con las fases normales, override, restore
y roster-confirmation de 30/30, 33/33, 38/38 y 40/40 por
separado. La fase regional está incorporada a la receta Roku, pero QA
identificó dos fallos del contrato de entrada CI por falta de
registro en su prueba; corrección y revalidación pendientes.
QA conserva revisión del corte combinado y cualificación
física; no atribuir a estas pruebas visión ni sincronización real.

Seguimiento independiente: 8ac8a48e corrige el registro
regional-green en el contrato de entrada CI, 7/7 tras
los dos fallos observados; no es una nueva función ni
acredita CI global. SceneGraph entregó fe2838216c814c18d11923cf960438155b7446c7
para retorno de foco desde OSD al minirreproductor.
El caso discriminante pasó de 9 PASS/1 FAIL a 10/10;
controles vecinos de viewport retenido 16/16, spinner 7/7
y controles VOD 16/16, separados. Integración conjunta,
regresión y verificación física pendientes.

Portal y SceneGraph: 00dedbc845e3e5b788c2865f1e5785134c8d7645
sobre 8cd85011 restablece la renovación manual desde el Debug
vigente después de un fallo terminal. No reactiva señales
automáticas obsoletas, conserva propiedad de solicitudes en
curso y suprime duplicados. RED 15 PASS/3 FAIL; GREEN 18/18.
Fases vecinas de overlay, reset, ciclo backoff y denegación
terminal: 21/21, 26/26, 20/20 y 14/14, por separado. El
oráculo utiliza manejadores productivos con dobles; la
corrección amplía la regresión existente sin cambiar la
entrada CI. Portal/QA mantienen verificación combinada del
corte y recuperación real del proveedor pendientes; no
modifica autorización, aceptación ni LAB-0014.

Adjudicación de recepción del PR 66 y despacho
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dirección confirmó la integración del PR #66 en
``27f945e5a0079c95dc5e2e776267335639bbee19``. La CI del
candidato 52893817264 y la posterior al merge 52894227879
terminaron PASS. El árbol del merge coincide con el candidato;
se preservaron los 112 commits de trabajo. La recepción no
constituye aceptación funcional ni física.

El candidato local ``3e1abdc1208702243550ef11ce0f1c3e3f7f3554``
contiene 23 commits sobre ese merge. Se conserva su expediente de
contingencia y se verifica su ascendencia en un clon independiente.
La publicación requiere Git autenticado; el diagnóstico de
`push --dry-run` sin interacción terminó con código 128 al no
disponer de credencial HTTPS. No se alteraron ramas permanentes.

Despacho vigente:

* DevOps y Quality: presentar la adjudicación individual del merge
  histórico 56b162a6 del PR #58. Preservar el FAIL posterior y
  verificar OID, padres, árbol y procedencia antes de cualquier decisión.
* Build y Quality: preparar el corte exacto siguiente mediante el
  Quality Gate; mantener LAB-0014 NO-GO hasta resolver la decisión
  histórica y reunir evidencia propia. No reutilizar admisiones de
  cortes anteriores ni generar instalables por este registro.
* Roku, Media y SceneGraph: continuar recorridos de reproducción,
  propiedad de pistas, foco y recuperación; probar código productivo
  con negativos y revisión independiente. La prueba física continúa
  separada de los dobles y de la CI.
* PM/BA: conservar las 27 etiquetas y 19 claves canónicas, los
  denominadores de sus cohortes y la RTM en vista previa. Actualizar
  estados sólo con evidencia del corte correspondiente.

Adjudicación histórica y recepción del corte consolidado
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dirección adjudicó exclusivamente el merge histórico
``56b162a6e74d121a8870551f2ec3a0976bbed418`` del PR #58 como
procedencia hospedada válida. La CI posterior 52801953267 conserva
su FAIL; la CI del candidato 52801249455 fue PASS. Esta decisión no
exime commits nuevos, no desactiva G01/G02 y no autoriza LAB-0014.
DevOps y Quality deben aplicar y revisar el control limitado al OID,
padres ordenados, árbol e identidad documentados en
:doc:`../engineering/ci-cd`, incluyendo casos positivos y negativos.

Dirección confirmó la publicación de
``3f82702d9d2e47d29f9f33a692e773674a2cb31e`` en
``refactor/integrated-followup``, sobre
``27f945e5a0079c95dc5e2e776267335639bbee19``. Se conservan los
23 commits del candidato anterior y 15 adicionales: 38 en total.
No se requiere publicar otra rama redundante. El PR hacia
``develop``, su CI hospedada y revisión, el merge y la CI posterior
se verifican por separado. Retirar la rama temporal sólo después de
comprobar la preservación de todos sus OID en el destino.

PM/BA mantienen QUAL-01 y el Sprint Backlog existente: Build y
Quality verifican el perfil, baseline y evidencia de ambas fases del
corte exacto siguiente. La decisión histórica sólo resuelve la
procedencia del objeto indicado: no es una admisión del paquete ni
aceptación física. LAB-0014 permanece inmutable y NO-GO; el
siguiente laboratorio no se construye hasta superar el Gate vigente.
Roku, Media, Portal, Catálogo y SceneGraph continúan sus actividades
funcionales independientes. RTM permanece VISTA PREVIA, sin sumar
poblaciones de pruebas ni modificar los denominadores históricos.

Recepción del PR 67 y separación de controles
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El PR #67 quedó integrado en ``develop`` mediante
``ecf730ea2dedb10e3d35bf4f6c9377e77efde62a``, cuyo árbol
coincide con el de ``3f82702d9d2e47d29f9f33a692e773674a2cb31e``.
CI del candidato 52917199969: PASS. En esta comprobación la CI
posterior 52917685550 seguía en ejecución. No se atribuye al
merge el resultado de la CI del candidato.

La disposición posterior de Dirección distingue la construcción
técnica del producto de su admisión y liberación. Build puede
preparar y ejecutar la construcción técnica privada conforme a
sus controles específicos, sin representar ese resultado como
admisión, liberación, instalación o aceptación de laboratorio.
Quality verifica por separado las entradas, el corte exacto,
la identidad y huellas del resultado y la evidencia exigida
por cada fase. Un resultado técnico no puede adjudicarse su
propia admisión. No se registra aquí un ZIP construido.

LAB-0014 y su NO-GO histórico permanecen intactos. La adjudicación
del PR #58 no modifica el FAIL histórico ni las exigencias de
Git Gate, G01, G02 y cualificación. Las disposiciones anteriores
que condicionaban la construcción del laboratorio a su admisión
se conservan como antecedente: el alcance técnico privado y
la liberación del laboratorio se controlan ahora por separado.
PM/BA conservan QUAL-01, el backlog y RTM VISTA PREVIA.

POST: la CI posterior al merge 52917685550 terminó PASS.
La comprobación hospedada no constituye admisión de laboratorio
ni acredita ejecución física; se mantiene la separación anterior.

Construcción técnica privada LAB-0015
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Build reportó y Coordinación verificó el resultado del corte
``1823c808f574ce916ba8659c7d21fd78644785ed``, versión 2.0.58,
identificado como XPR-ROKU-LAB-0015. Dos construcciones
independientes del Modelo B produjeron bytes idénticos.
Construcción técnica PASS; ZIP y recibo con SHA-256 comprobados
en custodia privada bajo esa identidad lógica. No incorporar
el paquete, su expediente ni sus secretos al repositorio.

La admisión del laboratorio permanece NOT_GRANTED. Su CI
hospedada del corte exacto sigue pendiente, sin confundirla con
las dos CI aprobadas del PR #67. Instalación, cualificación
física y promoción estable: NOT_RUN. LAB-0014 y su NO-GO
histórico permanecen intactos. Esta actualización documental es
posterior a la construcción y no cambia ni regenera el ZIP.

PM/BA mantienen QUAL-01 y las obligaciones de los 38 hallazgos;
Quality y Build continúan la revisión de admisión con el recibo
exacto, DevOps verifica publicación y CI cuando corresponda y
las especialidades productivas prosiguen el siguiente incremento.
RTM VISTA PREVIA, sin aceptación física ni cambio de población.

Recepción del PR 68 y construcción técnica LAB-0016
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El PR #68 se integró en ``develop`` mediante
``959b0d51d1a67028316f8661208f4207dd7ff260``. La CI del candidato
52919795878 terminó PASS; la posterior 52920218793 seguía pendiente
al consultar. No se traslada el resultado a otro OID.

XPR-ROKU-LAB-0016, versión 2.0.59, corresponde al corte
``dfd839223f9db0f95a464a10c03497473d5e9498``. Build ejecutó
dos construcciones técnicas independientes byte-idénticas.
Construcción PASS, artefacto conservado en el expediente privado
bajo esa identidad. El registro es posterior y no cambia el ZIP,
el corte construido ni los resultados de LAB-0015.

Admisión NOT_GRANTED. Instalación, cualificación física y
promoción estable NOT_RUN; CI hospedada del corte construido
requiere comprobación específica. PM/BA conservan QUAL-01,
el backlog y la RTM VISTA PREVIA. DevOps verifica la CI posterior
del PR y la del corte exacto; Quality revisa la admisión y
custodia separadamente. Las demás especialidades mantienen
sus tareas de producto. No cambiar el NO-GO histórico de LAB-0014.

POST: la CI posterior al merge del PR #68, ejecución 52920218793,
terminó PASS. Esta comprobación corresponde a ``959b0d51``;
la CI del corte construido de LAB-0016 sigue siendo independiente.

Construcción técnica privada LAB-0017
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

XPR-ROKU-LAB-0017, versión 2.0.60, corresponde a la revisión
``95e8d8ec5a827d5f972ac2ef63cf67dfdf407e3d``.
Build verificó dos construcciones técnicas independientes
byte-idénticas; resultado PASS, artefacto conservado en custodia
privada bajo esa identidad lógica. La revisión incluye correcciones
de propiedad del retiro de historial, recuperación de páginas de
búsqueda y limpieza terminal de subtítulos. Este registro posterior
no cambia ni reconstruye el ZIP.

La CI posterior al PR #68 (52920218793) fue PASS sobre su merge,
no sobre el nuevo corte. Publicación de este candidato y CI
hospedada exacta pendientes; admisión NOT_GRANTED. Instalación,
cualificación física y promoción NOT_RUN. Build y Quality revisan
el expediente, DevOps sigue el carril de integración, PM/BA conservan
las obligaciones de alcance y RTM VISTA PREVIA. Las especialidades
continúan el siguiente incremento sin repetir construcciones.
LAB-0014, LAB-0015 y LAB-0016 conservan sus disposiciones e identidad.

Construcción técnica privada LAB-0018
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

XPR-ROKU-LAB-0018, versión 2.0.61, identifica el corte
``e58cfb02dce6727d1088f1bac7311c1706f46f93``. Build completó
dos construcciones técnicas independientes byte-idénticas.
Construcción PASS; ZIP con SHA-256 comprobado y artefacto
conservado en custodia privada bajo esta identidad. Se incorporan
la recuperación del reloj de reproducción nativa durante buffering,
el retorno de foco desde categorías al inicio y diagnósticos
de recuperación Live en Ajustes.

El PR #68, merge ``959b0d51``, conserva CI del candidato
52919795878 y posterior 52920218793 PASS. No se trasladan esos
resultados a LAB-0018. En este registro la comprobación local
CI del nuevo corte estaba en ejecución; CI hospedada exacta
y publicación pendientes. Admisión NOT_GRANTED; instalación,
cualificación física y promoción NOT_RUN. Esta anotación posterior
no cambia ni reconstruye el ZIP.

Build y Quality revisan evidencia y custodia del corte exacto;
DevOps verifica integración y CI; PM/BA conservan QUAL-01,
el backlog y RTM VISTA PREVIA. Las otras especialidades prosiguen
sus actividades. Se conservan inmutables LAB-0015 a LAB-0017
y el NO-GO histórico de LAB-0014.

Construcción técnica privada LAB-0019
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

XPR-ROKU-LAB-0019, versión 2.0.62, corresponde al corte
``46c0b86b88becf53386818c221588b19d7975d8f``. Dos construcciones
técnicas independientes produjeron bytes idénticos. Construcción
PASS; artefacto conservado en custodia privada bajo esta identidad.
El incremento comprende recuperación Live por identidad de
reproducción, búsqueda Live local sin perfil y preservación
de progreso VOD confirmado al retornar.

El PR #68, merge ``959b0d51``, conserva sus CI 52919795878 y
52920218793 PASS. No se atribuyen al nuevo corte. CI integral
local de LAB-0019 seguía en ejecución al registrar; CI hospedada
exacta y publicación pendientes. Admisión NOT_GRANTED; instalación,
cualificación física y promoción NOT_RUN. Este registro posterior
no cambia ni reconstruye el ZIP.

PM/BA conservan QUAL-01, backlog y RTM VISTA PREVIA; Build y
Quality revisan admisión por revisión y expediente, DevOps sigue
la integración y CI, y las demás especialidades mantienen
la continuidad del producto. LAB-0015 a LAB-0018 inmutables;
LAB-0014 conserva su NO-GO histórico.


Cortes técnicos LAB-0020 y LAB-0021
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

XPR-ROKU-LAB-0020, versión 2.0.63, corresponde a
``c8e3d4d81355edcee3453dea4e798888d82be46d``. Construcción técnica
repetida con ZIP byte-idéntico; la verificación pública local
terminó PASS. Se preserva el dueño Live al abrir la guía
(575a725f), sin retirar el intento activo por navegación.

XPR-ROKU-LAB-0021, versión 2.0.64, corresponde a
``580f9050bb6fafc0a6cfe89d153ea98101198f64``. Se obtuvo un ZIP
técnico privado. Sus cambios conservan las teclas de pantalla
completa ancladas al canal reproducido (8e489b64), el código
utilizable de activación Portal (0b08fd13) y el progreso VOD
confirmado tras error terminal al retornar (b205987b). Las
pruebas dirigidas de esta revisión de respuesta Live, navegación,
watchdog, Portal y recorrido VOD no reportaron fallas. No se
atribuye a dichos controles una cualificación integral.

La comprobación integral de ambas revisiones y repetibilidad
de LAB-0021 se registran conforme concluya cada ejecución.
Publicación y CI hospedada exacta pendientes. Admisión
NOT_GRANTED; instalación, cualificación física y promoción
NOT_RUN. No se modifica el NO-GO de LAB-0014 ni los artefactos
de laboratorios anteriores. Quality conserva evidencia de
cada revisión; DevOps verifica integración y PM/BA mantienen
QUAL-01, RTM VISTA PREVIA y continuidad de producto.

Corte técnico LAB-0022
~~~~~~~~~~~~~~~~~~~~~~

XPR-ROKU-LAB-0022, versión 2.0.65, identifica el corte
``c9dc673f4f45c8926af204baa22f89e332089322``. Integra 128a8dc9
para restituir el foco alcanzable al vaciar Inicio, cf8bb59d
para rechazar recuperación de errores DRM/HTTP ambiguos y
5506f114 para retirar solicitudes de catálogo por ámbito técnico.
Las pruebas dirigidas de foco en Continuar viendo y Favoritos
no reportaron fallas; no acreditan respuesta del mando físico.

En LAB-0021 se cotejaron dos ZIP independientes byte-idénticos.
En LAB-0022 la construcción y las pruebas integrales se registran
al confirmar su resultado exacto. Los estados integrales de
LAB-0020 y LAB-0021 requieren cierre de su verificación
independiente por Coordinación. Admisión NOT_GRANTED, instalación,
cualificación física y promoción NOT_RUN. CI hospedada exacta
y publicación de los nuevos cortes pendientes. PM/BA conservan
QUAL-01 e Inicio, reproducción y catálogo en el backlog y la
RTM VISTA PREVIA; no se modifican los laboratorios previos.

Continuidad técnica LAB-0023 y LAB-0024
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST de LAB-0022: verificación pública PASS; la primera
ejecución integral Roku terminó FAIL por ETIMEDOUT bajo carga.
Se conserva el fallo y queda pendiente la repetición; no se
clasifica como falla funcional confirmada del producto ni se
traslada un PASS de otra cohorte.

XPR-ROKU-LAB-0023, versión 2.0.66, corte
``d9a0dc17c7a4485928055db5ace0e5464e91239a``: construcción
técnica doble y revisión independiente PASS. El cambio 467b1798
conserva los subtítulos locales SRT al recuperar una ruta del
mismo título. Verificación pública e integral Roku todavía
en ejecución al registrar.

XPR-ROKU-LAB-0024, versión 2.0.67, corte
``d5a023311771f3a3a34714ee366c262e266722a0``: se verificaron
los controles dirigidos del readback y rollback de la preferencia
de siguiente episodio (e1d6631f) y del aislamiento de caché VOD
por configuración técnica del proveedor (200ee03f). Construcción
técnica en ejecución al registrar, sin trasladar la evidencia
de LAB-0023. Conservar los resultados de cada corte y las
obligaciones SET-01, CAT-02 y SUB-01/02 en el backlog vigente.

Admisión NOT_GRANTED; instalación, cualificación física y
promoción NOT_RUN. Publicación y CI hospedada exacta pendientes.
PM/BA mantienen RTM VISTA PREVIA, QA conserva la incidencia
ETIMEDOUT y Build y DevOps completan las comprobaciones
independientes. No recrear artefactos históricos ni adjudicar
el rediseño por estos incrementos.


Continuidad técnica LAB-0025 a LAB-0028
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

LAB-0025, 2.0.68, corte
``6ce7aa85900b7a5121ba549a2404f6f58df73b19``: 92b9c124 distingue
pista solicitada de efectiva en Live/VOD; 737b2b9c delimita la admisión
de páginas VOD antes de presentar filas y cursor.

LAB-0026, 2.0.69, corte
``ca9cb99318929d9821347473e729a1c4cd6ec408``: 88feae30 liga búsqueda
a configuración técnica; 4aecad15 limita el códec observado al dueño
vigente. La fase finished-green se incorporó a la entrada CI con
prueba RED 2/7 fallidas y GREEN 7/7.

LAB-0027, 2.0.70, corte
``d1b87985751c4bd4bcb1a44cddc459e5abf9ea98``: 9a3a5f17 y f3228053
protegen la detección y el retiro de contadores PIN; 85f477bd verifica
las escrituras antes y después de flush. 0635d9bf vincula el PIN Live
a un canal exacto, 01567a9e mantiene la guía en zona segura y
347ac903 delimita caché de códec por contexto técnico. 47c817d7
registra las dos fases de regresión del caché en CI.

LAB-0028, 2.0.71, corte
``efd6d4018604acca9a3f8b95fc6511d8d10fcc5b``: 209722d1 revoca el
grant Live cuando cambia la configuración técnica, aunque el contexto
local permanezca igual. Código y revisión dirigida PASS.

POST: LAB-0022 conservó el FAIL inicial ETIMEDOUT y el reintento PASS.
LAB-0023, LAB-0024 y LAB-0026 pasaron las verificaciones públicas y
Roku integrales locales. LAB-0025 pública PASS; primer Roku FAIL por
ETIMEDOUT, reintento en curso. LAB-0027 pública PASS. Los pares de
construcción de LAB-0025 a LAB-0028 fueron byte-idénticos dentro de
cada revisión. No extrapolar pruebas entre cortes. CI hospedada exacta
y publicación pendientes; admisión NOT_GRANTED, instalación,
cualificación física y promoción NOT_RUN. SEC-01 no se acepta en
conjunto; RTM VISTA PREVIA y LAB-0014 NO-GO se conservan.


Continuidad técnica LAB-0029
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

LAB-0029, versión 2.0.72, corte
``093a7f70f30b848715274b54254eed00377a3f75``: ae684392 separa la
admisión de páginas Search y a6c71533 la de categorías/canales Live.
Las respuestas parciales conservan filas válidas sin reemplazar
la caché completa. c017ef16 restaura el arnés de propiedad Live:
la extracción histórica omitía el contrato de contexto técnico.
El mismo arnés corregido pasa también en la base, sin cambios
productivos adicionales para esa falla de prueba.

POST: LAB-0025 conservó FAIL ETIMEDOUT y repetición Roku PASS.
LAB-0026, LAB-0027 y LAB-0028 pasaron la verificación pública
y Roku integral local. Los cortes LAB-0020 a LAB-0029 conservan
sus construcciones técnicas independientes y los resultados
de cada revisión. La verificación integral LAB-0029 se registra
por separado. Admisión NOT_GRANTED; instalación, cualificación
física y promoción NOT_RUN. CI hospedada y publicación exacta
pendientes; RTM VISTA PREVIA y LAB-0014 NO-GO intactos.

POST LAB-0029: la verificación pública local y la campaña integral de
fuentes/replay Roku terminaron PASS para el corte 093a7f70.
Los resultados físicos, admisión y promoción continúan independientes;
no se ha ejecutado CI hospedada para este corte.

Conciliación del alcance vigente v0.7.0
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

PM/BA cotejaron el texto completo de la directiva acumulativa
v0.7.0 con el corte documental
``b0e625bd71c9d14da30792f2b3eb6d81e90babed``. Se conservan
H01–H38, las 27 etiquetas y las 19 claves canónicas: 23 P0 y
cuatro P1. No se incorporan capturas al repositorio ni se
interpreta su contenido visual como aceptación de recorridos.
La conciliación semántica permanece en
:doc:`../requirements/traceability`; las actividades operativas
se actualizan en el refinamiento modular existente.

LAB-0029 conserva como fuente de construcción el corte
``093a7f70f30b848715274b54254eed00377a3f75``. Las verificaciones
pública y Roku local integral terminaron PASS para ese OID;
el registro posterior b0e625bd no cambia ni reconstruye el
ZIP. No se declara CI hospedada del candidato ni promoción.
Admisión NOT_GRANTED; instalación y cualificación física NOT_RUN.

Se mantiene el despacho concurrente por dependencias:

* UX-02, P0: SceneGraph/UX y QA comprueban geometría transversal
  y foco de los recorridos que faltan, no sólo los nodos
  corregidos. CatalogStateView tiene módulo propio, pero
  MakeLiveCatalogLoadingState conserva geometría fija mientras
  la presentación general recibe viewport. Caracterizar contra
  el preview efectivo y ambos estados del rail antes de corregir;
  una diferencia estática no prueba recorte físico.
* CAT-02/CAT-03 y SEC-01, P0: Catalog/Library/Security verifican
  conjuntamente el contrato de admisión Search/VOD/Live, retiro
  por contexto técnico, callbacks tardíos y conservación del
  resultado previamente admitido. Priorizar la matriz transversal
  de PIN, cancelación, registros legados y fallas Write/Flush.
  Las correcciones de propietario, admisión y PIN de LAB-0025
  a LAB-0029 son antecedentes comprobables, no aceptación global.
* UX-04/05, VID, RES, AUD y SUB: Media, Audio, Library y QA
  revisan los recorridos compuestos con estado vigente, seek,
  cambio de pista, regreso y error terminal. Incorporar oráculos
  adicionales si existe una brecha concreta; no repetir una
  corrección ya verificada ni atribuir resultados de dobles a
  imagen, reloj, audio o subtítulos físicos.
* Arquitectura y Library: continuar el monolito modular exigido
  por la directiva (6.6). El movimiento de CatalogStateView y los
  módulos PortalService y WatchPersistence son avances, no cierre.
  HomeScreen y VideoPlayer conservan una coordinación extensa;
  MainScene, SettingsScreen y componentes transversales todavía
  comparten el nivel components/. Despachar las extracciones
  pequeñas por propietario con pruebas de consumidores, XML,
  URI pkg:/, BSC y composición Modelo B. No imponer nombres o
  traslados no justificados ni bloquear los P0 independientes.

Build y DevOps conservan G01/G02 y la adjudicación exclusiva
del merge histórico #58; la preparación de construcción,
admisión, CI hospedada y promoción tiene controles separados.
LAB-0014 permanece NO-GO e inmutable. La RTM conserva VISTA
PREVIA; no se modifica el ancestro operativo requerido, los
denominadores documentales ni el universo de aceptación.

Incremento de propiedad funcional y controles dirigidos
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El corte integrado ``18ce531fafce8a38cd18d4289af09a24b7147f58``
recibe las correcciones de los especialistas despachados desde
b0e625bd. PM/BA conservaron su alcance y las claves existentes:

* Architecture/SceneGraph: 570d9091 encapsula FocusFrame y
  LoadingIndicator con sus scripts y contratos de nodo. El
  control de fronteras pasó de tres fallas en 17 pruebas a
  17/17 en comprobación independiente del corte integrado.
  eb378351 adecua el arnés de recursos compartidos, 26/26.
  El arnés spinner_viewport reprodujo ENOENT por una ruta
  retirada durante la integración. b1bdd73e corrige ese
  consumidor e integra en e3156cc0; conservar el FAIL del
  arnés sin atribuirlo al spinner físico.
* Subtitle/Video: fc55fcac descarta subtítulos tardíos del
  intento terminal, RED 10 PASS/15 FAIL y GREEN 25/25.
  322d1192 cubre el desfase entre estado terminal del renderer
  y aviso lógico, sin proyectar el reloj retirado:
  RED 26 PASS/10 FAIL, GREEN 36/36, reproducido por QA.
  Son poblaciones dirigidas, no resultado de visualización
  física ni recuento acumulativo.
* Live/Catalog: f1044575 captura el contexto técnico del
  proveedor al solicitar columnas y retira observadores
  al recibir terminales obsoletos. La caracterización previa
  reportó 14 PASS/7 FAIL y el control dirigido posterior
  column-provider-green 16/16; son poblaciones distintas.
  23b8cf37 delimita la caché Live por contexto técnico: RED
  14 PASS/7 FAIL y GREEN 21/21 del arnés de caché.
* Security/Live: 75b26c1b relaciona autorización PIN de
  categoría fullscreen con identidad y renderer vigente.
  RED 49 PASS/8 FAIL, GREEN 57/57.
* Settings/Persistence: af2c2484 evita recuperación y flush
  cuando una operación de retiro no escribió datos, RED
  25 PASS/5 FAIL y GREEN 35/35 con controles ampliados.
  b79773f5 mantiene las ocho categorías, pie y versión
  dentro de la zona segura: RED detectó diez controles
  fuera de la zona; GREEN 40/40 dirigidos, sin equivalencia
  a píxeles del dispositivo.
* Video/Library: 106d8e6a conserva cadencia de escritura por
  dueño, título y temporada: RED 50 PASS/4 FAIL y GREEN
  54/54. No acredita durabilidad de un registro Roku real.

La campaña pública inicial partió de c8514a36, pero el
checkout cambió durante la ejecución: su resultado no acredita
ningún OID exacto. La verificación independiente de
``6176d761afa25beebd8c2cf2b523261e00e8de0f`` terminó PASS;
no incluye las correcciones b1bdd73e y 23b8cf37. No hay
resultado público integral acreditado para 18ce531f en este
registro. El sucesor que incluye b1bdd73e y
23b8cf37 conserva verificación independiente. QA conserva las
poblaciones y los fallos de arnés sin trasladar el resultado
de un corte a otro.
Cada seguimiento conserva dueño, evidencia y dependencias
en el backlog existente. No se cierra la revisión transversal
UX-02/CAT-02/SEC-01 ni se concede aceptación. Admisión,
instalación, cualificación física y promoción no acreditadas;
RTM VISTA PREVIA y LAB-0014 NO-GO histórico intacto.

Construcción técnica privada LAB-0030
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

XPR-ROKU-LAB-0030, versión 2.0.73, corresponde a
``5ed8e075ae227bd822e584fed99bafd8b610a51d``.
Construcción privada Modelo B PASS y huella SHA-256 comprobada
en el expediente privado del artefacto. No se publica el
artefacto ni el expediente por este registro posterior.

CI pública exacta y campaña Roku local en ejecución al
registrar; no se transfieren resultados de cortes anteriores.
Admisión NOT_GRANTED; instalación, cualificación física
y promoción NOT_RUN. El registro posterior no cambia el
corte congelado ni exige reconstruirlo.

Verificación LAB-0030 y despacho sucesor
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST LAB-0030, versión 2.0.73, corte
``5ed8e075ae227bd822e584fed99bafd8b610a51d``: la verificación
pública local exacta terminó PASS. Dos construcciones privadas
independientes fueron byte-idénticas, con CRC 10/161 miembros
del anfitrión y biblioteca respectivamente. La campaña Roku
independiente seguía en ejecución al registrar; no se atribuye
PASS a esa campaña. Admisión NOT_GRANTED; instalación,
cualificación física y promoción NOT_RUN.

En el sucesor ``d47b9d06e39eda4f1af95e2429a948e997d8ffc8``
se integraron los siguientes controles dirigidos, posteriores
al corte construido:

* Audio: 9c5f14df reevalúa preferencia automática explícita
  al desaparecer una pista efectiva, sin sustituir una
  selección manual ni una solicitud independiente. RED
  22 PASS/2 FAIL, GREEN 24/24; los controles override 9/9,
  restore 15/15 y roster-confirmation 14/14 son separados.
* SceneGraph: 194d2422 conserva legibilidad del rail compacto
  con dos líneas y evita solape del icono con acento decorativo.
  RED 21 PASS/6 FAIL, GREEN 27/27, reproducido por QA;
  recorrido vecino shelf 3/3. No acredita pixels físicos.
* Catalog: 1ebd52ad delimita caché de temporada y detalle al
  contexto técnico, sin confundirlo con la renovación de
  sesión. RED 24 PASS/6 FAIL, GREEN 30/30; otros controles
  de orden 27/27 e identidad/inflight 13/13 y 10/10.
  a014412d retira terminales de detalle y temporada si cambia
  proveedor, antes de interpretar o reintentar. RED 14 PASS/
  4 FAIL y GREEN 18/18, con vecinos owner 14/14 y season 13/13.
  Son poblaciones separadas; no acredita datos de proveedor
  ni reproducción efectiva.

La versión sucesora 2.0.74 está en preparación; no se registra
aún un artefacto ni una CI integral nueva. QA conserva la
revisión independiente por OID, Build los controles técnicos
y PM/BA los criterios existentes. RTM VISTA PREVIA, admisión y
cualificación independientes. No se reconstruye LAB-0030.

Recepción integral local LAB-0030 y construcción LAB-0031
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: en LAB-0030, versión 2.0.73, corte
``5ed8e075ae227bd822e584fed99bafd8b610a51d``, la campaña
Roku local independiente concluyó PASS. Se registraron 221
fases dirigidas, 5337 marcadores crudos y replay histórico
362/362 en su población separada. No sumar marcadores y
replay como cobertura única. Verificación pública local PASS,
Git Gate 117/117 y dos construcciones byte-idénticas PASS.
No se acredita comportamiento físico ni CI hospedada.

LAB-0031, versión 2.0.74, corte
``29356a0c37ae383d9b278d6e2438766ac890af0d``: construcción
técnica privada PASS. CI pública exacta y campaña Roku local
seguían en ejecución al registrar. En esa fuente, 50ce851f
corrige la propiedad de la transferencia entre temporadas
ante cambio de proveedor (H21, RED 85 PASS/5 FAIL, GREEN
90/90). Los terminales obsoletos no pueden cerrar reproducción
de un contexto sucesor. No acredita un cambio de episodio
físico.

a3796da0 documenta la diferencia entre indisponibilidad de
credenciales Git y filtro de alcance de integración ordinaria:
:doc:`../engineering/ci-cd`. El carril requiere credencial
administrada, publicación de referencia temporal exacta,
revisión especializada del rango y CI hospedada; no se
cambian permisos ni se omite G01/G02. La publicación
y CI hospedada de los cortes de laboratorio siguen pendientes.

Admisión NOT_GRANTED; instalación, cualificación física y
promoción NOT_RUN. PM/BA conservan RTM VISTA PREVIA,
H01–H38, las 27 etiquetas y 19 claves y los artefactos
anteriores. Este registro posterior no cambia ningún ZIP.

Verificación LAB-0031 y despacho LAB-0032
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: LAB-0031, versión 2.0.74, corte
``29356a0c37ae383d9b278d6e2438766ac890af0d``: verificación
pública local exacta PASS y repetición de construcción
privada byte-idéntica PASS. La primera campaña Roku integral
registró FAIL por ETIMEDOUT en overview-green; su fase
aislada concluyó 20/20 PASS, sin sustituir la campaña
integral ni alterar el FAIL original. La réplica completa
serial seguía en ejecución al registrar.

Se prepara LAB-0032 con correcciones posteriores a ese corte.
0a236657 protegió la duración VOD ya establecida; el control
ampliado independiente detectó 13 PASS/2 FAIL. 611d7918
conserva la duración nativa confirmada ante valores
transitorios del renderer durante buffering y reinicia
la evidencia al instalar o retirar la ruta. GREEN 15/15
y QA adicional 9/9, en poblaciones separadas. No acredita
duración, seek ni buffering efectivos en Roku físico.

La verificación integral del sucesor, su corte de construcción
y CI hospedada aún no se acreditan. RTM VISTA PREVIA,
admisión NOT_GRANTED; instalación, cualificación física
y promoción NOT_RUN. Se conservan los laboratorios previos.

Recepción PR #69 y verificación LAB-0032
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: el PR #69 (https://github.com/jcg-admin/XpertvPortRoku/pull/69)
retiene exactamente el candidato publicado
``7e579e2a6def49fe214cfd5e82e3a0d6ff0c5188``, con base
``959b0d51d1a67028316f8661208f4207dd7ff260``.
La revisión especializada local concluyó PASS y se registró
como COMMENT; no equivale a una aprobación formal ni a la
integración. CI hospedada 52992615962 en curso al registrar.
No se atribuye esa CI a ningún corte posterior.

El transporte Git autenticado desde el entorno local sigue
limitado; Dirección publicó el candidato mediante el carril
autorizado. El alcance del rango exige revisión especializada
por sensibilidad, independientemente de la conectividad.
Se mantienen Git Gate, G01/G02 y las protecciones de ramas:
no crear publicadores redundantes ni mover el HEAD del PR.

LAB-0032, versión 2.0.75, corte
``1c2920a61232abebcdc02f3aea1dd53f898ef1fe``: construcción
privada, verificación pública local y repetición de
construcción byte-idéntica PASS. Primera campaña Roku
integral FAIL por ETIMEDOUT; réplica serial en curso.
Se conserva el FAIL y no se declara PASS global Roku.

El siguiente candidato, versión 2.0.76, revisión
``39cc7babe8f382d02560a27eae366b13f8e76245``, integra
198b6ab5/77505189 (Portal: restitución comprobada de
cooldown ante escritura, flush o readback no confirmados)
y 6b23e14d/31cee7db (SEC-01: migración conservadora,
revalidación de colecciones y guarda ante conflicto).
QA independiente PASS en ambos frentes dirigidos. No
trasladar esa evidencia al corte LAB-0032; la construcción
y verificación integral del siguiente candidato aún están
en preparación. No se concede aceptación transversal.

RTM VISTA PREVIA; admisión NOT_GRANTED, instalación,
cualificación física y promoción NOT_RUN. Se conservan
las disposiciones y artefactos históricos.

Integración hospedada PR #69 y construcción LAB-0033
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: PR #69 MERGED en
``8c09002df1c8386c89a55bc30fb5b4b062d99dea``, padres
ordenados 959b0d51 y 7e579e2a, árbol idéntico al candidato.
CI candidata 52992615962 PASS y posterior 52993477965 PASS.
La revisión técnica COMMENT no constituye aprobación
formal de GitHub; el ruleset exige cero aprobaciones.
Se conservan genealogía y resultado del control vigente.

LAB-0032, versión 2.0.75, fuente 1c2920a6: verificación
pública local, construcción privada y repetición byte-idéntica
PASS. El primer intento Roku integral conserva FAIL por
ETIMEDOUT; la réplica serial concluyó PASS con 223 fases
dirigidas y 5240 marcadores crudos. El replay histórico
362/362 es una población separada. No sumar poblaciones
como cobertura única ni transferir resultados al sucesor.

LAB-0033, versión 2.0.76, corte
``1edf614160d9dae313ff0bc914da93b2d12df6f4``: incorpora
el merge hospedado indicado, construcción técnica privada
PASS y repetición independiente byte-idéntica PASS.
Verificación pública exacta y QA Roku local en ejecución
al registrar; CI hospedada exacta no acreditada.
El dry-run Git autenticado desde el entorno de ejecución
sigue bloqueado. Mantener carril de transporte autorizado
y revisión especializada, sin eludir controles.

RTM VISTA PREVIA; admisión NOT_GRANTED, instalación,
cualificación física y promoción NOT_RUN. Se conservan
las disposiciones y artefactos anteriores; este registro
posterior no modifica el corte construido.

Verificación LAB-0033 y corrección SEC-01 posterior
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: LAB-0033, 2.0.76, fuente 1edf6141, verificación
pública local, construcción, repetición byte-idéntica y
campaña Roku integral serial PASS. La última comprende
225 fases y 5421 marcadores estructurados; el replay
histórico 362/362 constituye una población separada.
CI hospedada del PR #69 permanece PASS en su propio corte.

SEC-01: se reprodujo un defecto de concurrencia de marcas
de intentos parentales en 7e579e2a, 1c2920a6 y 1edf6141.
6587843f revalida cada snapshot antes de confirmar o retirar
el intento, restituye sólo cambios observados atribuibles
a la operación vigente y conserva la guarda compartida
ante cambios de otro propietario. QA independiente PASS
96/96 y 77/77, poblaciones separadas. La corrección es
posterior a PR #69 y LAB-0033; no se atribuye a esos cortes
ni se concede aceptación integral de SEC-01.

LAB-0034, versión 2.0.77, corte
``47d792c497686da65e1f09152c9afc822c7f73a7``: construcción
técnica privada y repetición byte-idéntica PASS, comprobadas
por recibos exactos y SHA-256 coincidente. Los reintentos
sobre un destino de custodia existente devolvieron FAIL 2
por rechazo de colisión; se conserva ese resultado, sin
confundirlo con fallo del artefacto ya construido. Pública
exacta y QA Roku integral en ejecución al registrar.

El runner histórico run_vod_timeout_resources reproduce
ENOENT por rutas antiguas en 29356a0c y 0a236657; no está
invocado por CI vigente y no acredita fallo productivo.
Mantener la limitación visible sin modificar denominadores.

RTM VISTA PREVIA; admisión NOT_GRANTED, instalación,
cualificación física y promoción NOT_RUN. No modificar
los artefactos históricos ni sus disposiciones.

Verificación LAB-0034 y despacho LAB-0035
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: LAB-0034, versión 2.0.77, fuente 47d792c4,
verificación pública local y réplica serial Roku integral
PASS, con 226 fases y 5517 marcadores; replay histórico
362/362 en población separada. Construcción privada y
repetición byte-idéntica PASS, expediente de verificación
en custodia privada. Se conserva FAIL esperado del primer
reintento sobre destino existente, sin modificar el ZIP.

El corte posterior
``7e825a6563e1fcb558d1d3a9a9f6cd56e7101d8f``, 2.0.78,
integra 74ad62ce (Ajustes: sólo retirar avisos terminales,
prevenir acciones destructivas de diálogos cerrados y
retiro indebido del foco), 4309d26c (SEC-01: revalidar
snapshot de historial VOD/Live, preservar cambios
concurrentes, restaurar únicamente escrituras propias y
mantener guarda si no se confirma la restauración;
consumidores historial, favoritos y último canal) y
4c46499b (anclar historial de versión técnica al merge
histórico fijo y revisar manifiestos nuevos alcanzables).
QA independiente PASS focalizado. No se transfieren
resultados a LAB-0034 ni se declara cierre transversal.

Construcción, verificación pública y Roku integral exactas
del corte 2.0.78 en ejecución al registrar. Dry-run Git
autenticado sigue sin verificarse (rc 128 por credencial);
conservar carril existente y no solicitar secretos.
RTM VISTA PREVIA; admisión NOT_GRANTED, instalación,
cualificación física y promoción NOT_RUN. Se preservan
los laboratorios anteriores y sus disposiciones.

Recepción LAB-0035 a LAB-0037 y despacho LAB-0038
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: LAB-0035, versión 2.0.78, fuente 7e825a65,
pública local PASS 528 pruebas/14 suites, contrato
histórico 121/121 separado. Construcción doble byte-idéntica
PASS; campaña Roku serial PASS, 230 fases, 5581 marcadores,
replay histórico 362/362 separado. Expediente privado
conservado; ninguna aceptación física.

LAB-0036, versión 2.0.79, fuente
``46b51b3e17ef6a783320dc1236f549987ddc61e8``: pública
local PASS 531 pruebas/14 suites, contrato histórico
121/121 separado y construcción doble byte-idéntica PASS.
Integra correcciones de retiro de audio y diálogo
episódico, confirmación del retiro de biblioteca en
bootstrap, y agrupación cohesionada de Settings y Debug.
QA focalizada independiente PASS. La campaña Roku integral
registró FAIL RC1: cuatro fases iniciadas, tres completas,
393 marcadores; el oráculo de retiro esperaba cuatro
propietarios cuando existían cinco. Replay NOT_RUN.
No sustituir el resultado por el de otra revisión.

a0e03b84 corrige el oráculo: verifica propietarios y ramas
explícitos, admite el quinto propietario legítimo de retiro
de biblioteca y rechaza ausencia, duplicación, desplazamiento
o falta de guarda. El corte 364c45ea incorpora además
agrupación de MainScene y servicio de persistencia Watch,
pero registró preflight público FAIL en test_library_root_layout
por ruta obsoleta; no produjo ZIP. 3dd72cbc corrige el
localizador con tres controles PASS y seis negativos,
preservando equivalencia de layout y scripts.

LAB-0037, versión 2.0.80, fuente
``ebaf0cdd67542f6cc20a3eb2c6813ced19f704cd``: pública
local PASS 540 pruebas/14 suites, contrato histórico
121/121 separado y doble construcción byte-idéntica PASS.
QA Roku integral PASS: 233 fases, 5842 marcadores PASS,
replay histórico 362/362 separado. Se conservan recibos,
huellas y logs exactos en custodia privada. El FAIL de
LAB-0036 y el preflight fallido no se alteran.

LAB-0038 en preparación, fuente
``bb06801c4fa7e3929ecc4bce7dd70902af3ac99f``: cambio
de propiedad del transporte de SearchScreen, pública
local PASS 542 pruebas/14 suites y contrato histórico
121/121 separado. Construcción y QA Roku pendientes al
registrar; no se atribuyen resultados de LAB-0037.

RTM VISTA PREVIA; admisión NOT_GRANTED, instalación,
cualificación física y promoción NOT_RUN. CI hospedada
de estos cortes no acreditada; preservar todos los
laboratorios anteriores y la genealogía.

Verificación LAB-0038 y LAB-0039; despacho LAB-0040
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: LAB-0038, versión 2.0.81, fuente
``bb06801c4fa7e3929ecc4bce7dd70902af3ac99f``: pública
local PASS 542 pruebas/14 suites, contrato histórico
121/121 separado; doble construcción byte-idéntica PASS.
Roku integral PASS 234 fases/5877 marcadores, replay
histórico 362/362 separado. Se conserva expediente privado.

LAB-0039, versión 2.0.82, fuente
``2fc89b8977178760b70ae0f6c0756583f675df11``: pública
local PASS 544 pruebas/14 suites, contrato histórico
121/121 separado; doble construcción byte-idéntica PASS.
Roku integral PASS 235 fases/5921 marcadores, replay
histórico 362/362 separado. El corte incorpora propiedad
de navegación y retorno de LiveScreen, con rechazo de
identidad ambigua y conservación del fallback vacío.
Recibos y huellas comprobados en custodia privada.

LAB-0040, versión 2.0.83, fuente
``0940a60df5924fe8a624525259fbf6d5fb37ed31``: propiedad
del transporte de detalle VOD y temporadas en
VodDetailScreen; retiro definitivo de un propietario
rechazado. Se ajustaron dobles de navegación de arneses
históricos a la nueva organización, sin cambiar
expectativas. Pública local PASS 546 pruebas/14 suites,
contrato histórico 121/121 separado. Construcción y QA
Roku integral exactas en ejecución al registrar; no
transferir evidencia de LAB-0039.

RTM VISTA PREVIA; admisión NOT_GRANTED, instalación,
cualificación física y promoción NOT_RUN. CI hospedada
exacta de estos cortes no acreditada. Se conservan
los fallos históricos y los laboratorios anteriores.

Incidencia P0: búsqueda en cualificación física
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dirección reporta que la búsqueda no funciona en la última
entrega probada físicamente (FAIL reportado, clase R del
registro acumulativo v0.7.0). La última entrega comunicada
de ZIP fue LAB-0040, versión 2.0.83, fuente
``0940a60df5924fe8a624525259fbf6d5fb37ed31``.
Su atribución a ese artefacto es provisional hasta confirmar
versión instalada y huella. No se informó dispositivo,
recorrido específico, consulta ni síntoma adicional.
El resultado local PASS no invalida el reporte físico ni
prueba la causa; el ZIP y sus evidencias permanecen inmutables.

PM prioriza P0 en el trabajo existente catalog-pagination-owner
(XPR-TSK-ASIS-C06-01). BA vincula H22/H29 y CAT-03 como
criterio directo del registro v0.7.0, secciones 5.9 y 5.9.1;
CAT-02 como criterio transversal de solicitudes/caché,
UX-03/05 y SEC-01 por selección, retorno y ámbito.
No crear identificadores ni alterar los 38 localizadores.

Catalog/Search Engineering y Library Engineering reproducirán
el recorrido real del teclado, envío, solicitud, admisión
de resultado y selección/retorno con la propiedad de
SearchScreen y sus colaboradores de HomeScreen. Dependencias:
contrato técnico del proveedor vigente y datos sanitizados;
no exigir autenticación interactiva ni divulgar contenido.
Quality Engineering verifica independientemente RED/GREEN,
negativos de cancelación, consulta reemplazada, error parcial,
duplicados, foco y contexto retirado, fuentes y CI del corte.
DoD técnico: corrección reproducida y controles locales
exactos sin debilitarlos; registrar causa o hipótesis
no confirmada. Cierre funcional: recorrido físico de búsqueda
repetido en el corte corregido, sin confundir CI con aceptación.
La falta de evidencia física adicional no bloquea la
caracterización ni los demás frentes.

RTM VISTA PREVIA, ancestro histórico pendiente; no regenerar
ni adjudicar el libro por esta incidencia. La aceptación
integral permanece no otorgada.

Diagnóstico local y disposición de búsqueda P0
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: se conservan el FAIL físico informado por Dirección
y la atribución provisional a LAB-0040. Sin confirmar
versión instalada, recorrido o telemetría no se adjudica
una causa física. Catalog/Search y QA separaron estos
escenarios reproducibles:

* 6ba8840f: KeyboardDialog.buttons es WRITE_ONLY. El
  acceso al getter para determinar la acción Historial
  reprodujo error Count con doble fiel al campo. Se conserva
  localmente la acción anunciada por el dueño del diálogo.
  Control keyboard-confirmation 31/31 y provider-context
  41/41 PASS, poblaciones separadas. No se afirma que todo
  envío ordinario utilizara ese getter.
* 34194ddb: cambiar configuración técnica mientras el
  teclado o historial conserva un dueño permite intentar
  usar una selección anterior sobre el proveedor sucesor.
  RED 31 PASS/2 FAIL, GREEN keyboard-confirmation 33/33;
  provider-context 41/41 PASS por separado. Se preserva
  acceso directo sin watch scope y retorno sólo del dueño
  actual. No confundir contexto técnico con login propio.
* 56d68ea4: candidato UX local independiente para resultados
  admitidos ocultos exclusivamente por preferencia de códec.
  Una acción explícita permite recuperar visibles sin
  descartar filtro de tipo ni duplicar petición. No se
  equipara el filtro de presentación con incompatibilidad
  nativa ni fallo de red. Verificación e integración del
  candidato pendientes al registrar.
* La caracterización compuesta mostró que la ausencia de
  scope local puede impedir controles de resultados aunque
  se admitan respuestas con contexto técnico válido.
  La corrección de esa frontera sigue en implementación;
  no introducir identificadores de usuario ficticios.

Los dos primeros cambios están integrados localmente en
f6158f82; los demás trabajos siguen independientes. No se
declara CI hospedada ni PASS físico. P0 continúa abierto
hasta prueba del recorrido real; los criterios y evidencias
precisos de cada corrección se conservan por revisión.
RTM VISTA PREVIA, sin regenerar libro ni alterar ancestro.

Integración local de la corrección de búsqueda
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: corte combinado local
``939eb59edc858d59c09480f447a4e2e34f7fde7b`` conserva
6ba8840f y 34194ddb e incorpora 56d68ea4, d0d076f3,
3a170b6f y 779a7eff. La acción explícita de recuperación
de resultados ocultos por códec aclara que modifica
preferencia persistida global; no vuelve a consultar ni
retira el filtro de tipo. Los controles de otras pantallas
y de tipos sin coincidencias no la pueden activar.

779a7eff habilita controles de tipo y reúso de una consulta
pendiente idéntica con proveedor técnico estable aunque
no haya watch scope. RED 33 PASS/2 FAIL, GREEN
keyboard-confirmation 40/40, inflight 26/26,
provider-context 41/41 y general 31/31, poblaciones
separadas. Rechaza contextos no disponibles o reemplazados
y conserva política de historial/snapshot por scope.

3a170b6f ejecuta callbacks reales, nodo dueño y admisión de
respuesta conjuntamente mediante intérprete fijado y
fixture aislado de proveedor; caracteriza ejecución,
respuesta parcial, error, cancelación y retiro.
Esta prueba compuesta es simulada: no acredita SDK real,
proveedor privado ni mando/teclado físico. Los resultados
locales no prueban que una sola causa haya originado
el reporte de Dirección. La nueva campaña integral de
este corte se registra por separado; P0 físico sigue
abierto, sin aceptación.

LAB-0040, versión 2.0.83, fuente 0940a60d, pública local
546/14 suites y contrato 121/121 separado, doble construcción
PASS, Roku integral PASS 236 fases/5950 marcadores,
replay histórico 362/362 separado.

LAB-0041, versión 2.0.84, fuente
``b1a47ac083204feae0b18649ff5680133ff8ef3c``: pública
local PASS, construcción doble byte-idéntica PASS,
integridad e inventarios independientes comprobados.
La primera campaña Roku integral tuvo timeout con RC1;
su repetición integral serial RC0 PASS, 237 fases y
6002 marcadores, replay histórico 362/362 separado.
Se conserva el timeout original sin adjudicar causa
puntual no demostrada. No transferir estas evidencias al
sucesor ni alterar LAB-0040/0041.

RTM VISTA PREVIA; sin adjudicar ancestro ni generar libro.
Admisión NOT_GRANTED; instalación y cualificación física
del nuevo corte, promoción y CI hospedada NOT_RUN.

Confirmación de cualificación física de LAB-0040
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: Dirección confirmó que la versión probada físicamente
fue LAB-0040, 2.0.83, asociada al corte de construcción
``0940a60df5924fe8a624525259fbf6d5fb37ed31``.
Se sustituye únicamente la atribución provisional de
versión anterior, no se confirma una comprobación
independiente del SHA instalado. El resultado físico
reportado de búsqueda permanece FAIL; la ejecución de
campo no satisface todavía la aceptación integral.
Se recibieron siete capturas privadas reportadas por
Dirección, que deben permanecer fuera de Git, CI,
artefactos públicos y otros canales. No se tuvo acceso
a ellas en este registro; no inferir detalles visuales
ni causas a partir de su mera existencia.

PM/BA concilian los hallazgos informados con las claves
existentes del registro v0.7.0, sin crear nuevos H:

* H22/H29: CAT-03 y CAT-02 transversal, UX-02/03/05,
  SEC-01. Catalog/Search y Library con QA independiente:
  búsqueda, teclado, selección, resultado parcial, retorno
  y foco. Mantener P0 abierto hasta repetir el recorrido.
* H21, H30 y H10/H11/H20: CAT-01/02, UX-02/03/04,
  VID-05, SER-01/02, RES-01. Detail/Catalog y SceneGraph:
  selector de temporadas, identidad, episodios, arte y
  confianza de metadatos; distinguir ficha de reproducción,
  reintento y retorno. Preservar prioridades canónicas.
* H15/H18: UX-02, VID-01/05, SET-01, RES-02,
  AUD-01/02 y SUB-01/02. Audio, Video y SceneGraph:
  menú, pistas solicitadas y efectivas, controles, foco
  y renderización; comprobar audio audible y subtítulos
  visibles sólo en el entorno físico aplicable.
* H23/H33: SEC-01, SET-02, HOME-01, RES-01, SER-01
  y relaciones canónicas de persistencia. Security,
  Library y Settings: lectura/escritura, conteos,
  restauración, privacidad y ámbito; sin autenticación
  propia ni perfiles anticipados.
* H12–H14: VID-01–04, UX-02/04/05, SUB-02, RES-01/02.
  Video/Media y QA: progresión efectiva, duración,
  seek, buffering, retiro y recuperación.

Los recorridos anteriores son criterios de nueva verificación,
no nuevas observaciones individualizadas ni causas demostradas.
Cada responsable caracteriza sobre la fuente vigente,
reutiliza correcciones verificadas y sólo modifica ante
una brecha efectiva. Quality Engineering conserva evidencia
RED/GREEN, pruebas negativas y recorridos independientes;
DoD técnico por revisión exacta, aceptación física por
repetición de incidencia del corte corregido. Se mantiene
la prioridad P0 de acceso a búsqueda; no reclasificar los
demás criterios sin evidencia de bloqueo material.

LAB-0040 conserva PASS local y FAIL físico reportado;
no se trasladan los cambios de búsqueda posteriores a
sus bytes. El candidato LAB-0042 y sus controles continúan
por separado, sin modificar su fuente congelada.
RTM VISTA PREVIA, ancestro y denominadores históricos
conservados; sin generar libro, aceptación no otorgada.

Seguimiento de correcciones físicas LAB-0040
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Se conserva el despacho por H y claves canónicas del registro
anterior. El sucesor integra correcciones verificables para
búsqueda, navegación episódica, controles, reloj, historial y
temporadas; QA compuesto verifica el recorrido con dobles, no
el dispositivo. Los responsables y criterios vigentes permanecen
activos hasta la repetición física de las incidencias.

LAB-0042 conserva su construcción reproducible y el FAIL original
de la campaña Roku. No se admite ni se promueve. El siguiente corte
usa pruebas dirigidas de escenarios independientes, sin ampliar el
plazo de 15 s ni eliminar aserciones. La revisión completa del
sucesor y su huella deberán registrarse con su recibo propio.

No se publica material de las siete capturas. La RTM continúa
como vista previa y el Sprint Goal no se considera cerrado.

El incremento posterior incluye recuperación ordenada de portada
de la ficha y rechazo de avisos de subtítulos del renderer retirado.
La revisión visual de 17 SVG confirma igualdad RGBA local, no
aceptación del dispositivo. Los dos arneses históricos de subtítulos
fuera del carril activo conservan su falla de base documentada en
traceability.rst; no se eliminan ni se contabilizan como aprobados.

Despacho posterior a LAB-0043
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Base operativa local de seguimiento de1457dc. El laboratorio
anterior permanece inmutable; los siguientes trabajos
independientes utilizan las actividades y responsables
existentes, sin crear nuevas claves ni cambiar prioridades.

* H21, SER-01/02, RES-01 y UX-04/05:
  Catalog, Video y Roku Library Engineering, con revisión
  independiente de Quality Engineering, verifican continuidad
  entre temporadas mediante identidad efectiva de serie,
  temporada y episodio, no por etiqueta, posición de fila
  o número inferido. Conservar el propietario y contexto
  de la solicitud, progreso y origen; una respuesta retirada,
  incompleta, duplicada o contradictoria no podrá iniciar
  otro título ni desplazar la selección vigente. El
  siguiente episodio requiere el modo/acción autorizados.
  Reutilizar VodResumeSeason, VodDetailScreen y la navegación
  existente; no crear una ruta paralela de reproducción.
  DoD: RED/GREEN ante fronteras, último episodio, retorno,
  reintento, cambio de configuración técnica y recuperación
  de posición; recorrido compuesto e integración exacta.
* SET-01, UX-02 y UX-05: SceneGraph y Roku Library
  Engineering verifican foco de categorías y acciones
  de SettingsScreen. Cada categoría conserva su selección
  válida al volver; al cambiar categoría, retirar el foco
  anterior y restaurar una acción perteneciente al panel
  vigente. Atrás, diagonales de navegación, cierre de
  diálogo y avisos tardíos no ejecutarán una acción de
  otro panel ni dejarán foco invisible. QA independiente:
  todas las categorías, primer/último elemento,
  restauración de foco y negativos de diálogo retirado.
  DoD: RED/GREEN si hay defecto, regresiones de navegación
  y geometría; no confundir foco simulado con uso físico.
* SUB-01/02, AUD-01/02 y QUAL-01: Quality Engineering
  con Audio/Video verifica los arneses históricos
  run_caption_switch y run_caption_dedup frente al contrato
  vigente. Reproducir la falla en referencia anterior,
  revisar colaboradores movidos, semántica de pistas
  nativas, ID ambiguo y consumidor actual. Corregir sólo
  causas de extracción, fixture u oráculo demostrablemente
  obsoleto; conservar FAIL original y no cambiar criterios
  funcionales para obtener PASS. Si el arnés mantiene una
  obligación vigente, reincorporar su control al carril
  correspondiente; si es histórico, documentar procedencia
  y cobertura canónica sin eliminar evidencia. DoD:
  pruebas positivas y negativas sensibles al defecto,
  regresiones de roster/readiness y verificación independiente.

No se declara ejecución PASS de estos encargos hasta recibir
evidencia de sus cortes. Se conservan las prioridades
canónicas de H21, SET-01, UX-02 y los demás criterios.
RTM VISTA PREVIA; sin modificación de admisión, aceptación
ni cualificación física. Los demás frentes continúan.

El siguiente incremento incorpora la continuidad entre temporadas
con identidad verificable, restauración de foco en Ajustes y
contratos de subtítulos conciliados. Los ensayos dirigidos conservan
sus negativos y límites; la campaña integral del nuevo corte y la
cualificación física siguen siendo verificaciones independientes.

Nuevo P0 de disponibilidad VOD en LAB-0043
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dirección, registro acumulativo de seguimiento v1.0.1
del 31 de diciembre, confirma evidencia física de LAB-0043
2.0.86, corte de1457dc: Películas, Series, Infantil y Anime
presentan error de carga de catálogo; Live conserva lista
de 1034 canales. No se observó ejecución del reintento ni
se acreditó sintonía audiovisual. LAB-0040 2.0.83 había
mostrado 96 títulos en Series y acceso a ficha/episodio;
posible regresión, no causa demostrada ni reproducción
controlada del mismo entorno. No atribuir el fallo anterior
a reproducción a HEVC, red, proveedor, autorización o
migración de componentes sin evidencia.

El FAIL físico de disponibilidad CAT-01/CAT-03/UX-01
(H04/H05/H09/H26/H34, QUAL-01) queda como prioridad P0.
Se conserva el PASS de QA local LAB-0043: 247 fases,
6224 marcadores no únicos, replay 362/362 separado,
verificación pública y doble construcción PASS. Los
recorridos de búsqueda y reproducción VOD no recibieron
nueva revalidación física por el impedimento; no asignarles
otro FAIL específico sin ejecutarlos ni invalidar evidencias
locales. La instalación física por Dirección es posterior
al recibo técnico que conserva NOT_RUN.

Catalog/Search, Portal/Network, Roku Library y Architecture
deben comparar 0040/0043 y candidato vigente: ciclo de carga,
parámetros de solicitud, contexto técnico, admisión de
respuesta, propiedad del transporte, filtro, paginación,
reintento y salida de UI. QA independiente reproduce con
fuentes reales y respuestas saneadas, control Live diferencial,
éxito, vacío legítimo, HTTP/timeout observado, esquema
inesperado, parcial, retiro, cambios de ámbito y cancelación.
Diagnóstico por etapa y correlación no sensible; declarar
causa desconocida cuando corresponda. No capturar credenciales,
tokens, cabeceras, URLs privadas ni datos del proveedor.
DoD: las cuatro categorías y Inicio utilizables con contenido
válido, retorno desde ficha, filtros, páginas y reintento
coherentes, error y vacío diferenciados, Live sin regresión
y restricciones parentales preservadas. RED/GREEN con
revisión independiente y campaña exacta; repetir recorrido
físico del corte corregido antes de aceptación. No reinstalar
ni borrar datos como solución inicial.

Trabajos independientes asociados:

* H23/H30/H33: Historial muestra una entrada sin arte;
  Ajustes declara cero registros. P0 de diagnóstico de
  persistencia, P1 de presentación: Persistence/Catalog/
  Settings y QA contrastan tipo Live/VOD, alcance, fuente
  de conteos, proyección, caché y registro duradero.
  No se acredita pérdida de datos por esa discrepancia.
  DoD: conteo de semántica explícita, lectura/escritura
  coherentes tras cierre/reinicio, arte autorizado por
  identidad y negativos de concurrencia/aislamiento.
* H08/H02: texto de ayuda se solapa con pestañas de
  Favoritos. UX/UI/SceneGraph y Catalog, prioridad P1
  canónica; corregir geometría, foco D-pad, estado por
  tipo y verificar alta/baja duradera. Una lista vacía
  no prueba pérdida ni FAIL de H06.
* H35/H38 y H21: Settings/Media/Video y QA distinguen
  preferencia automática de episodio de acción manual,
  capacidad general AVC/HEVC frente al perfil/nivel
  específico. Dirección informa consulta general HEVC
  positiva y específicas Main/Main10 negativas; no
  inferir incapacidad HEVC ni compatibilidad 4K efectiva
  desde UI/salida 1080p. DoD: parámetros y resultados
  exactos/observables, desconocido explícito si procede,
  variantes y reproducción por perfil, transición manual
  y automática según preferencia persistida. P1 salvo
  bloqueo compatible demostrado.
* H34: Portal/Network/Settings distinguen enlace local,
  estado de Internet guardado, acceso técnico guardado
  no verificado y pruebas directas no ejecutadas. No
  presentar diagnóstico de red/proveedor como observado
  sin probe; error por etapa y recuperación acotada.

No se incorporan imágenes ni localizadores privados.
PM/BA actualizan los trabajos existentes, sin nuevos IDs,
RTM VISTA PREVIA, denominadores y ancestro conservados.
La disponibilidad física de LAB-0043 permanece FAIL
reportado; aceptación integral no otorgada, sin promoción.
La construcción técnica de incrementos independientes
no queda bloqueada por la revalidación física.

Resultados locales del diagnóstico posterior a LAB-0043
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: en el sucesor local se contrastó el recorrido de
propietario de catálogo con respuestas válidas sobre
0940a60d, de1457dc y 9221cc74. No se reprodujo la falla
general de disponibilidad física con esos datos. Esto
no exime la investigación P0 ni acredita contrato real
del proveedor. Los escenarios HTTP 500 y cambio de
contexto podían producir el mismo mensaje genérico;
58eb7d5b diferencia códigos HTTP de servidor reconocidos
y contexto retirado de causas desconocidas o datos
malformados, sin exponer detalles privados ni atribuir
conectividad. RED dirigido 11 PASS/12 FAIL; GREEN
sin FAIL en la campaña ampliada de controles separados.

0847cc0f corrige OK de reintento desde el rail seleccionado:
reintenta página inicial fallida sólo con dueño vigente,
sin duplicación ni modificar navegación ajena. QA
independiente 55/55 PASS. 9beddbf1/ab106dd0 cubren el
recorrido SceneGraph de propietario real con proveedor
sintético, incluyendo scope local válido e identidad de
caché, sin equipararlo con acceso físico. QA local
verifica respuestas y retiro; no reproduce la causa
de disponibilidad reportada.

H23/H30/H33: 8d0cf6f5 rechaza heredar arte cuando
identidades almacenadas son protegidas o contradictorias;
conserva registros sin consumirlos ni borrarlos.
RED 23 PASS/2 FAIL, QA independiente GREEN 25/25.
No acredita conteos físicos ni pérdida previa de datos.

H08/H02: e611d974 conserva indicadores compactos de
capacidad en Favoritos de canales sin superponer resumen
o pestañas y restituye avisos completos en Live. Revisión
local dirigida del layout; pendiente verificación visual
y persistencia física.

H35/H38: 9c9b5f58 muestra consulta general separada de
perfiles HEVC Main/Main10 y niveles exactos HD/UHD;
e7af63c8 amplía el oráculo ante observación positiva,
negativa, faltante, mixta y recuperación de snapshot.
5c5cef0e evita declarar resolución incompatible por una
consulta de nivel fija negativa si evidencia de familia
es positiva o no observada; mantiene límites documentados
y rechazo general consistente. 7 controles de Debug
PASS tras RED 2 PASS/5 FAIL; QA de selección 22/22
separada. Ningún resultado implica reproducción efectiva.

49eb5e2a incorpora regresiones a verificación Roku
existente; control de entrada CI local PASS (7 pruebas).
Los cambios están integrados localmente en 9597c6a4.
La siguiente versión es candidata en preparación;
verificación integral exacta, construcción y CI hospedada
no se acreditan aquí. LAB-0043 conserva FAIL físico
disponibilidad; otros recorridos permanecen pendientes
de revalidación y el P0 sigue abierto.

RTM VISTA PREVIA, aceptación no otorgada, sin datos ni
localizadores privados. Se conservan todos los artefactos.

Regresión dirigida del selector nativo y corte sucesor
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: candidato 2.0.88, fuente exacta
``0b4cfb18b0a5d9aac5df9d003d359195532ae3dd``.
Verificación pública local PASS y dos construcciones
byte-idénticas PASS; campaña Roku integral FAIL en
run_vod_variant_height (other-codec-green). La selección
de recuperación elegía una variante UHD HEVC indeterminada
antes de una HD confirmada. No recomendar ese candidato
para prueba física. Conservar el FAIL, recibos, bytes y
genealogía; el resultado técnico de construcción no
equivale a admisión. No atribuir este defecto al fallo
de disponibilidad de catálogo LAB-0043, que antecede
a reproducción y continúa P0 abierto.

17493f3f agrega diagnóstico local por etapa de solicitud:
contexto, preparación de propietario, observación e inicio,
sin modificar contrato de red ni política de reintento.
QA independiente 95/95 PASS; mensajes acotados y
saneados. No acredita disponibilidad del proveedor real.

Media/Video y QA independiente corrigieron en el candidato
local separado cb0fbe42/7563c028 el orden defensivo de
recuperación nativa. Se prioriza variante confirmada
compatible por delante de indeterminada; si no existe
confirmada en el sufijo, la primera indeterminada sigue
elegible. Se preservan el orden por clase, cursor monótono,
negativos y caso mixto completo original, sin volver a
una variante retirada ni exigir Bridge. RED 28 PASS/
6 FAIL, GREEN 34/34; revisión independiente 33/33,
29/29 y 17/17, poblaciones separadas, e invariantes del
orden productivo verificados. No acredita decodificación
efectiva, reproducción HEVC física ni cierre del P0.

LAB-0046 2.0.89 permanece candidato en preparación:
integración de fuentes, campaña exacta, construcción,
admisión, CI hospedada y cualificación física deben
registrarse por separado. Los resultados dirigidos no
se transfieren al corte 2.0.88 ni se reescribe su FAIL.
RTM VISTA PREVIA y aceptación no otorgada.

Verificación local LAB-0046 y continuidad H30
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: LAB-0046, XuperTV Roku 2.0.89, corte
``c83e5558b17f9753ff43041894907a71bf39fd97``.
Construcción privada Modelo B y repetición independiente
byte-idéntica PASS; SHA-256 ZIP
``8719bfb5f9265dd852e37fd4c9a9e984961ed95b785b571b55c657678ef07a32``.
Verificación pública local PASS y campaña Roku integral
PASS, 252 fases dirigidas y replay histórico 362/362
separado. No sumar poblaciones como cobertura única.

Se conserva el FAIL Roku integral de 2.0.88, fuente
0b4cfb18, candidato no recomendado, junto con sus
evidencias y artefactos. No trasladar la corrección
de selector ni el resultado de LAB-0046 al corte
fallido anterior.

El entorno no dispone de escritura Git autenticada
verificada; CI hospedada de LAB-0046 NOT_RUN. Se
conserva el carril autorizado de transporte. Admisión
NOT_GRANTED; instalación y cualificación física
NOT_RUN. La disponibilidad VOD física de LAB-0043
permanece FAIL reportado y P0 abierto. Las verificaciones
locales no acreditan que se haya restablecido en el
proveedor real. No se concede aceptación ni promoción.

H30: Catalog, Library y Security Engineering mantienen
en curso la verificación de arte con referencias firmadas,
identidad, vigencia y privacidad. QA independiente
contrastará conservación de arte autorizado del mismo
título, ausencia de referencias retiradas/privadas en
persistencia o salida pública, fallback seguro y efectos
en Historial, ficha y episodios. No registrar ni publicar
los localizadores privados. Resultados dirigidos de
este frente se incorporarán por su propio corte, no
como parte del ZIP LAB-0046.

RTM VISTA PREVIA, sin suplir ancestro ni cambiar
denominadores y criterios. El corte de laboratorio y
sus evidencias permanecen inmutables.

H30 y consistencia de Historial: recuperación acotada
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST LAB-0046: Catalog/Library y Security Engineering
avanzan sobre la disposición pendiente de H23/H30/H33
sin modificar el corte anterior. ac20a255 recupera
temporalmente arte Live desde evidencia de categoría
pública vigente en caché y contrato de canales existente.
Limita solicitudes opcionales, exige identidad y contexto
admisibles y retira la referencia visual al vencer la
vista; no escribe una fila de Historial con firma ni
persiste localizadores privados. Los resultados no
acreditan recuperar logos de fuentes no presentes en la
caché Live vigente ni tras arranque frío.

a484a1d9 revalida filas persistidas en el retorno de Ajustes
antes de restaurar Home: conserva vista no modificada y
arte transitorio separado, retira dueños obsoletos y
recupera sólo el contexto comprobado. 78690960 restablece
la hidratación acotada cuando el overlay dueño devuelve
el foco, sin sustituir el snapshot duradero ni reabrir
un contexto retirado. No se deduce la causa física de
los conteos divergentes de LAB-0043.

Controles dirigidos 27/27, 17/17 y 34/34 PASS, cada
población por separado. El carril Roku existente incluye
la revalidación de Historial mediante 06fe42b4;
verificación integral del corte sucesor se mantiene
independiente. La integración final de cambios y sus
regresiones adicionales se registrará por revisión exacta.

LAB-0047 versión 2.0.90 en preparación. No se acredita
todavía construcción ni QA integral del corte. H30
permanece abierto: recuperación sin caché vigente,
verificación visual y persistencia/reinicio físicos no
acreditados. P0 disponibilidad VOD físico LAB-0043
sigue abierto. Admisión y aceptación no otorgadas,
RTM VISTA PREVIA. LAB-0046 permanece inmutable.

H30: recuperación en retorno explícito a Historial
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: abcca466b0c7a1baac3be7a4e7f1021d046d9418 observa
Back consumido al volver de ficha o Live al mismo
Historial dueño, con identidad, contexto y caché Live
pública vigentes. Restaura únicamente arte temporal
admisible; no cambia snapshot durable ni persiste firma.
El alcance no comprende cierre por menú, terminación
automática de reproducción ni recuperación con caché fría.

Se mantiene un límite de 512 filas por respuesta; una
respuesta de más de 512 no se hidrata. No inferir de
los 1034 canales mostrados físicamente que correspondan
a una única columna ni a una única respuesta de catálogo.
QA independiente dirigida 38/38 PASS. 06fe42b4 y
d0aa7fcf mantienen el contrato de revalidación y retorno
(return-green) en el carril CI Roku existente. No se
acredita ejecución física ni se declara H30 cerrado.

LAB-0047, 2.0.90, permanece en preparación, sin
construcción acreditada al registrar. LAB-0046, 2.0.89,
c83e5558, conserva su identificación, artefactos y
verificación local; no transferir esta corrección
posterior a ese corte. El FAIL integral 2.0.88
0b4cfb18 permanece intacto. P0 físico de disponibilidad
LAB-0043 abierto, RTM VISTA PREVIA, admisión y
aceptación no otorgadas.

LAB-0046: nuevo resultado físico de disponibilidad VOD
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: Dirección confirma prueba física de LAB-0046,
versión 2.0.89, corte asociado
``c83e5558b17f9753ff43041894907a71bf39fd97``, Roku
3940MX, Roku OS 16.0.4 build 853, con FAIL reportado
en las cuatro categorías VOD: Películas, Series,
Infantil y Anime. El mensaje observado es:
«Catálogo: La solicitud ya no corresponde a esta vista.
Vuelve a intentarlo.» Corresponde al mensaje asociado
a context_changed en la fuente del corte; no prueba
por sí mismo qué comparación ni etapa lo originó.

Se conserva el recibo de LAB-0046 anterior a esta prueba
(NOT_RUN en ese momento) y su evidencia local PASS
exacta, incluida construcción doble, pública local,
252 fases Roku y replay 362/362 separado. La nueva
cualificación de Dirección no modifica el artefacto,
SHA ni el resultado técnico. Tampoco se altera el
FAIL integral del candidato 2.0.88 no recomendado.
No se acredita verificación independiente de los bytes
instalados ni CI hospedada de LAB-0046.

La comparación de genealogía 0040/0043/0046 identifica
0446e786 como introducción de propietario separado
CatalogScreen y VodPageRequestOwnerAdapter; éste crea
el nodo, asigna generación y obtiene el ticket por
contrato. Es una hipótesis de investigación delimitada,
no adjudicación de causa. Catalog/Library, Portal/
Network, Architecture y QA independiente deben seguir
el contrato real de ticket, generación, identidad,
scope y contexto técnico, observación, retiro, respuesta
y comparación del renderer. Reproducir en el primer
corte divergente con escenario representativo y el
control diferencial Live, preservando aislamiento y
datos privados; no relajar comparación ni admitir una
respuesta retirada para obtener resultados.

El P0 de disponibilidad H04/H05/H09/H26/H34 (CAT-01/03,
UX-01 y QUAL-01) se mantiene abierto. Cierre técnico:
evidencia RED/GREEN que identifique etapa y comparación,
pruebas negativas de retiro, contexto alterado, ticket
erróneo, respuesta parcial, error y reintento; campaña
exacta e independiente del sucesor. Cierre funcional:
las cuatro categorías disponibles en Roku, filtros,
paginación, ficha y retorno coherentes, Live sin
regresión. No exigir instalación o borrar datos
para comenzar diagnóstico.

H23/H33/H30: mantener abiertos conteos, arte, reinicio
y recuperación ya registrados; hidratación transitoria
del sucesor no acredita conteo duradero ni arte físico.
Audio, subtítulos, reproducción y menú se mantienen
por sus criterios originales H12–H18 y relacionados;
la indisponibilidad de catálogo no les asigna nuevo
FAIL individual ni PASS sin recorrerlos. Los frentes
independientes continúan en paralelo.

LAB-0047 2.0.90 permanece en preparación, aún sin
construcción acreditada al registrar. RTM VISTA PREVIA,
admisión y aceptación no otorgadas; no promover.
No se publican capturas ni localizadores privados.

Corrección de frontera de identidad de catálogo
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: sobre el reporte físico LAB-0046, el incremento
local 19944c17/4888c263 conserva en Home el ticket de
página admitido, enlazado a nodo y generación, y
elimina la dependencia de lectura terminal del ticket
desde el componente retirado. Captura una sola vez
scope, contexto técnico y clave de caché coherentes
con la fórmula persistida vigente; rechaza divergencia
posterior. El retiro y una reentrada de Load no
sobrescriben un sucesor. Diagnóstico categórico de la
frontera, sin introducir reintento automático ni
relajar aislamiento.

Se reprodujo localmente que la transición scope/clave
de caché inválidos a válidos diferencia el comportamiento
de 0040 frente a 0043/0046 en el escenario caracterizado.
En la renovación normal, sin embargo, se retira el
propietario anterior. Por tanto, no se acredita que
la transición sea la causa física del context_changed
reportado. Mantener hipótesis e instrumentación
sanitizadas separadas de los resultados demostrados.

c9e82f47 caracteriza transferencia del ticket mediante
llamadas SceneGraph reales del simulador y callbacks
diferidos. QA dirigida wire 115/115, identidad 36/36
y vecinos 95/95, 47/47 y 57/57 PASS en poblaciones
distintas; f5a25c51 incorpora ambos controles de
frontera al carril Roku existente. No equivale a
evaluación de firmware ni del proveedor real.

Catalog/Library, Portal/Network y QA conservan el
P0 físico de disponibilidad. DoD técnico del sucesor:
campaña exacta, negativos de identidad/contexto/cache,
propiedad/retirement, reentrada y control diferencial
Live; cierre funcional por repetición física de las
cuatro categorías. LAB-0047 2.0.90 continúa en
preparación, sin construcción acreditada al registrar.
Menú sigue independiente pendiente de QA; H23/H30 y
conteos de Historial no reciben nueva adjudicación.
RTM VISTA PREVIA, admisión/aceptación no otorgadas.

Recepción técnica local LAB-0047
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: LAB-0047, XuperTV Roku 2.0.90, fuente exacta
``c31db86e7c2d9353804c2957927662a89e783290``.
Construcción privada y repetición byte-idéntica PASS;
SHA-256 ZIP
``fc3eb9099ed5afa2e47bc76a6d65100f2511f6cf364b6389b3e73b74fafbba0d``.
Verificación pública local PASS, campaña Roku integral
PASS 257 fases dirigidas; replay histórico 362/362
separado. No sumar poblaciones. CI hospedada NOT_RUN,
transporte Git UNVERIFIED, físico NOT_RUN, sin
admisión ni promoción. Se conserva el corte construido.

La corrección de frontera de catálogo y los diagnósticos
del corte mitigan identidad incoherente y proporcionan
evidencia observable, sin demostrar causa física del
context_changed observado en LAB-0046 2.0.89.
P0 disponibilidad VOD permanece abierto hasta repetir
en Roku las cuatro categorías, retorno/filtros y Live
como control. Preservar FAIL físico LAB-0046 y FAIL
integral 2.0.88, así como los resultados locales y
recibos de cada revisión.

H23/H30: recuperación de Historial y arte Live transitorio
sigue limitada al contexto y caché pública vigentes,
retorno explícito del dueño y respuesta de hasta 512.
No se acredita arranque frío, cierre por menú,
terminación automática ni conteos, persistencia o
arte visibles físicamente. Menú: candidatos locales
independientes 15bd/468 en QA parcial, todavía no
integrados ni aceptados; mantener su verificación
dirigida con evidencia exacta antes de despachar
integración y campaña sucesora.

RTM VISTA PREVIA, sin regenerar libro ni sustituir
ancestro; prioridades, criterios y evidencias históricas
intactos. Aceptación no otorgada.

Propiedad de acciones de menú en el sucesor de LAB-0047
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: candidato local LAB-0048, versión 2.0.91, revisión
29b03f68, todavía sin construcción acreditada. 15bd1d8d
enlaza cada aviso menuAction a la generación vigente de
reproducción y rechaza avisos ausentes, retirados o
ajenos sin cambiar el contrato de texto. 468e1c7f
captura la época de selección de Home antes del cambio
de fuente, separa Favoritos del cursor grid, verifica
identidad del canal efectivo y rechaza ambigüedad y
restricción parental. 39465cb7 incorpora los controles
de propiedad al carril CI Roku existente.

cbb5b787 corrige el caso de Live directo desde Historial
o Búsqueda sin fila correspondiente en grid: usa sólo
descriptor directo y metadatos de categoría comprobados,
conserva dueño/generación/ámbito y control parental,
no modifica una fila ajena ni el descriptor del dueño.
QA independiente RED 28 PASS/2 FAIL en 468e1c7f, GREEN
30/30 y writer 6/6 PASS, negativos de identidad
contradictoria, dueño no directo y fila restringida.
Son controles separados; no acredita Favoritos duraderos
en dispositivo físico ni audibilidad/reproducción.

La intercalación artificial de eventos de menú no
acreditada queda como residual, no como PASS implícito.
Verificación integral y construcción del siguiente
corte pendientes; no se asigna aceptación física.
P0 disponibilidad LAB-0046 conserva FAIL reportado,
LAB-0047 2.0.90 sigue sin cualificación física.
RTM VISTA PREVIA; prioridades y denominadores intactos.

Recepción técnica local LAB-0048
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: LAB-0048, XuperTV Roku 2.0.91, corte exacto
``7cc20866a270daa4b0a836d65f3e3b780dc11582``.
Construcción privada Modelo B y repetición byte-idéntica
PASS; CRC, inventario, fsck y Git Gate PASS. SHA-256 ZIP
``23a43a7fb9d1efcfdf5ff3d794729e02a73a2024b2c14d2e043158ba534cdafb``.
Verificación pública local PASS y campaña Roku integral
PASS, 258 fases dirigidas; replay histórico 362/362
separado. Control de menú 40/40 y revisión independiente
42/42 PASS, poblaciones distintas; no sumar como
cobertura única ni equiparar a uso físico.

El P0 físico de disponibilidad VOD de LAB-0046 permanece
abierto: ni 2.0.90 ni 2.0.91 acreditan todavía la
repetición física de las cuatro categorías, filtro,
paginación, reintento, ficha y retorno, con Live como
control. Los cambios de frontera y diagnóstico mitigan
el problema caracterizado, no prueban una causa física
única. Conservar el FAIL reportado de LAB-0046, el
FAIL integral 2.0.88 y los resultados locales exactos
de cada revisión, sin modificar recibos históricos.

No se acredita publicación remota ni CI hospedada
del corte; instalación, cualificación física y
promoción NOT_RUN. Admisión NOT_GRANTED, aceptación
no otorgada. Se conservan las limitaciones de H23/H30
y de menú registradas en el despacho previo.
RTM VISTA PREVIA, sin regenerar libro ni alterar
ancestro, denominadores o claves. LAB-0048 inmutable.

LAB-0047: confirmación física del rechazo de vista
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: Dirección reporta FAIL físico en cinco vistas VOD
de LAB-0047, versión 2.0.90, corte asociado
``c31db86e7c2d9353804c2957927662a89e783290``,
con diagnóstico de contexto que incluye «(vista)».
La genealogía del corte verifica en HomeScreen que
la etapa vista corresponde a reason = identity:
CurrentVodPageIdentity devuelve invalid antes de comparar
sección, columna, categoría, página, scope, proveedor
o caché. Se acota el punto de rechazo, no la causa
de esa invalidez. No se deduce que el proveedor, el
firmware, la identidad persistida o una comparación
específica sean culpables.

Dirección confirma asimismo funcionamiento físico anterior
de Series, fichas y episodios en LAB-0040; no se ha
probado físicamente LAB-0048 2.0.91 al registrar.
La comparación permite priorizar regresión entre
cortes sin declarar reproducción controlada equivalente.
Los PASS de construcción, pública local y 257 fases
Roku/replay 362/362 de LAB-0047 se conservan; el recibo
NOT_RUN anterior precede a esta prueba de Dirección.

Brecha concreta de QA: los escenarios dirigidos anteriores
ejercitan transferencia/propiedad, fuentes representativas
y cambios de identidad mediante simulador, pero la
identidad sintética válida no reproduce la condición
física de identidad actual inválida de la vista.
QA independiente y Catalog/Library/Portal deben
caracterizar la formación de identidad real en Home,
no sólo su comparación con un ticket ya formado.
Contrastar cada guardia de página, NAV/categoría/índice,
sección y modo, shelf local, contexto técnico y tipo
de tag; reproducir y localizar la primera condición
inválida con diagnóstico acotado y saneado. No inventar
datos privados ni relajar una guardia legítima para
obtener resultados. Probar llegada de respuesta
vigente y tardía, renovación/retiro, recuperación y
retorno, preservando control diferencial Live.

P0 H04/H05/H09/H26/H34, CAT-01/03, UX-01 y QUAL-01
permanece abierto; el nuevo resultado confirma que
2.0.90 tampoco cerró disponibilidad. DoD técnico
RED/GREEN de la condición concreta, revisión independiente
y campaña exacta; cierre funcional cinco vistas afectadas
en Roku y ausencia de regresión Live. LAB-0046 conserva
FAIL físico, 2.0.88 FAIL integral, LAB-0048 sin
prueba física. H23/H30 y reproducción/menú conservan
su disposición, sin adjudicación adicional.
RTM VISTA PREVIA, sin generar libro, admisión/aceptación
no otorgadas ni publicación.

P0 disponibilidad: carril de diagnóstico desde fuente publicada
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dirección confirma referencia publicada
fix/player-menu-ownership = 699153ff, base 8c09002d,
263 commits preservados y develop intacto. El carril
de instrumentación se deriva de esa fuente exacta,
sin incorporar correcciones funcionales posteriores
no acreditadas físicamente. No se acredita aquí
merge, CI hospedada ni publicación de instalables.

Matriz diferencial de observaciones y genealogía:

* 0940a60d, LAB-0040 2.0.83: Dirección observó Series
  con 96 títulos y acceso a ficha/episodio. Referencia
  física positiva parcial, no aceptación integral.
* 0446e786: introduce CatalogScreen y su adaptador
  como dueño independiente de paginación; cambio
  arquitectónico localizado, no laboratorio probado
  ni causa causalmente adjudicada.
* de1457dc, LAB-0043 2.0.86: FAIL físico de disponibilidad
  en cuatro categorías VOD, Live lista 1034 canales;
  no acredita sintonía audiovisual. Posible regresión
  respecto de 0040, no comparación controlada.
* 699153ff, LAB-0049 2.0.92: FAIL físico reportado en
  Películas, Series e Inicio/Explorar, diagnóstico
  «tipo de página». La fuente rechaza Type(page) fuera
  de Integer/roInt; el tipo y origen efectivos en Roku
  físico no se conocen. PASS técnico y local previos
  se preservan; no confundirlos con disponibilidad.

LAB-0046 conserva FAIL físico context_changed,
LAB-0047 FAIL físico «(vista)». LAB-0050 2.0.93 y
LAB-0051 2.0.94 quedan HOLD/no entregar; conservar
artefactos y evidencias de cada revisión. El nuevo
carril no presume que una hipótesis funcional de
2.0.94 corrige el fallo físico.

Architecture comparó los cuatro OID en 40 ejecuciones
sintéticas: cinco por corte con contexto estable y
cinco por corte con llegada de scope. Las 20 estables
terminaron READY; llegada de scope READY 5/5 en 0940
frente a ERROR 15/15 en 0446/de1457/699. La traza
Create/Configure/Append/CurrentTicket/Take conserva
tipo y valor de página en esos escenarios. La
diferencia scope/cacheKey inválido a válido es
reproducida localmente, no causa física demostrada
del rechazo por tipo de página.

Resultado de frontera sobre 699153ff: revisión
independiente local 50/50 controles originales,
1167 registros diagnósticos no equivalentes a
aserciones únicas; en las fronteras observadas la
página 1 conserva Integer, y un caso adicional
confirma página 2. LongInteger, roLongInteger y
campo ausente reproducen el mismo rechazo mediante
mutación controlada; 54 controles ampliados PASS.
No acredita que alguno sea el tipo físico observado.

P0 CAT-01/03, UX-01, QUAL-01 y SEC-01: Architecture,
Catalog/Library, Security y QA independiente coordinan
instrumentación mínima saneada desde 699. Registrar
tipo efectivo y clasificación de valor de página en
formación, copia, despacho, retorno y comprobación,
estado de dueño/generación/contexto por correlación
efímera no sensible. No registrar payload, URLs,
tokens, credenciales, cabeceras ni identidad privada;
sin enviar datos al exterior. Reproducir en Roku
con las vistas afectadas y Live diferencial, obtener
sólo la primera frontera divergente y contrastar
con la matriz anterior. Instrumentación y prueba
física pendientes; no relajar guardias ni coerción
arbitraria. DoD: evidencia saneada de frontera real
como insumo del siguiente fix verificable, no
aceptación por mera instrumentación.

RTM VISTA PREVIA, sin libro nuevo ni modificar
ancestro/denominadores, P0 abierto y aceptación
no otorgada. Conservar expedientes y FAIL históricos.

Corte de diagnóstico físico de tipo de página
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: corte de diagnóstico
``51a3e640a8c4b0215bc4ca730cfd0e4afd26e872``,
2.0.95, derivado de la fuente publicada 699153ff.
Verificación pública local PASS, dos construcciones
privadas byte-idénticas PASS; SHA-256 ZIP
``1a89d69aaf402d5bbb1703d7d8bbbf052a5cf5305a31236613ef144ebae0b8a9``.
Campaña Roku integral exacta PASS (rc0), 261 fases
dirigidas y replay histórico 362/362 separado.
No sumar poblaciones ni acreditar admisión o entrega
como corrección funcional del P0. Transporte Git:
comprobación agotada a 35 s, sin referencia observada;
no se acredita publicación ni CI hospedada, ni
instalación o cualificación física por el agente.

La sonda 1f79960d/c2e19292 y decodificación acotada
93ac52b9 muestran una línea Diag compacta ante fallo
de filtro, sin modificar la admisión del catálogo.
El propósito es localizar la primera frontera de
tipo/valor de página que diverge en Roku real. No
incorpora la hipótesis de normalización funcional
2.0.94; diagnóstico no significa solución demostrada.

Lectura de la línea: las etiquetas fijas L/i (o I),
C, W, F, B, A, G/g, E, T y M representan carga,
identidad, creación, transferencia, configuración,
almacenamiento, copia Home, consulta/retorno del
ticket, terminal hijo, toma y comparación. Cada
token contiene tipo y entero acotado o indicación
de desconocido/ausente. Códigos de tipo I/i/j =
Integer/roInt/roInteger; L/l = LongInteger/
roLongInteger; F/f = Float/roFloat; D/d/x =
Double/roDouble/roIntrinsicDouble; S/s = texto
(no se muestra su contenido), N = invalid,
B/b = Boolean/roBoolean, O = otro. Sufijo ?
significa valor no mostrado y _ campo ausente;
- representa código diagnóstico no válido. El
compacto sólo presenta indicadores negativos
O-/V-/G-/K- evaluados (dueño, enlace de dueño,
generación y contexto, respectivamente). No inferir
un indicador positivo ni etapa ejecutada si no aparece.

Prueba física requerida: confirmar versión y corte,
abrir las vistas VOD que fallan, conservar resultado
y transcribir únicamente la línea Diag y etapa del
error si aparece; comprobar Live como control
diferencial. Si no aparece Diag, registrar ausencia
sin fabricar un token. Si carga, registrar resultado
de vista y flujo, sin anticipar aceptación general.
Mantener la traza en custodia privada autorizada;
no capturar payload, datos de proveedor, secretos
ni identificadores personales. QA y Architecture
compararán la primera frontera divergente antes
de autorizar un cambio de contrato.

Se identificó FAIL de una aserción Live en los
modos históricos no canónicos terminal green y
four-k-terminal: el mismo FAIL se reproduce en
699153ff, «Current playing stops the startup timer
and commits the channel». No se ha excluido ni
debilitado su aserción. No atribuirlo al nuevo
diagnóstico, ni declararlo PASS; carril integral
exacto se informa por separado.

P0 disponibilidad física sigue abierto. LAB-0049
FAIL físico, LAB-0050/0051 HOLD/no entregar y
FAIL históricos preservados. RTM VISTA PREVIA,
sin libro nuevo. Aceptación y admisión no otorgadas.

Hallazgo físico de la representación roInteger
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: Dirección confirmó capturas de LAB-0052, versión
2.0.95, corte diagnóstico 51a3e640. El registro
adjunto mencionaba 2.0.92 sin Diag, pero la revisión
del artefacto SHA-256 1a89d69a… y la versión visible
2.0.95 con línea Diag concilian la evidencia con
LAB-0052. No se publica el material privado ni
se modifica su procedencia original.

La traza física muestra j?, que en la sonda exacta
significa Type roInteger y valor no medido.
Se localiza rechazo en Home al materializar el
asociativo: el contrato anterior admitía Integer
y roInt pero no roInteger. La genealogía (git log
-S) verifica que 0446e786 introdujo la guardia y
CurrentVodPageIdentity sobre 0940a60d; d05ff67c
añadió diagnóstico de motivo/propiedad, no introdujo
la guardia. LAB-0040 no tenía esa condición.
Esta evidencia identifica una representación
rechazada; no demuestra valor efectivo de página,
ni por sí sola todos los fallos funcionales.

83b21400 centraliza contrato de entero32 positivo
(página, columna, generación) y entero32 no negativo
(total). Acepta Integer/roInt/roInteger, desencapsula
y comprueba rango e integralidad antes de comparar.
Mantiene propietario, generación, scope, contexto,
totales legacy y rechazo de representaciones ajenas;
no admite String, Float, Double o LongInteger sólo
por ser convertibles. Home y CatalogScreen usan el
mismo contrato, sin dependencias externas.

La verificación local dirigida reproduce fallo de
comparación Object/Integer al modelar wrapper en
base. En el sucesor, QA independiente sobre fuente
83b21400 registra controles SceneGraph 175 PASS,
identidad 103 PASS, caché 50 PASS, totales 68 PASS,
retiro13, detalle15 y Portal50 PASS, poblaciones
separadas; no sumarlas como cobertura única. No
declarar identidad del valor físico desconocido a
partir de los dobles. Verificación integral y
disposición de construcción se informarán sólo
cuando estén comprobadas para el corte exacto.

P0 disponibilidad: Dirección reporta arranque
correcto, pero no acredita carga Películas, Series,
Infantil y Anime, búsqueda, reproducción de película
y episodio con audio/video, avance, retroceso o
reanudación. Conservar cada criterio; QA independiente
debe verificar recorrido real, aislamiento y propiedad
sin mezclar ausencia de acceso con resultado positivo
de un recorrido no ejecutado. Comparar Diag del
sucesor y estado de vistas, Live/control diferencial,
negativos de respuestas retiradas. Cierre funcional
sólo con evidencia física suficiente. RTM VISTA
PREVIA; no modificar versiones ni artefactos
anteriores, admisión/aceptación no otorgadas.

Recepción física de la versión 2.0.96
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: Dirección reporta que en 2.0.96 (fuente asociada
7fbaec1f) cargan Películas y Series. Es avance físico
reportado de disponibilidad de esas vistas, no aceptación
integral de catálogo ni confirmación independiente de
identidad binaria instalada. Se reportan además dificultades
de foco, navegación hacia abajo y opciones del reproductor;
temporadas duplicadas y episodios que no cargan; búsqueda
que no carga e Historial sin portada. No se infiere causa
ni se adjudican otros recorridos no reportados.

PM/BA mantienen P0 de disponibilidad VOD abierto. Se
conciliará cada hallazgo con los trabajos existentes:

* H04/H05/H09/H26/H34, CAT-01/03, UX-01 y QUAL-01:
  Catalog/Portal/Library con QA independiente verifican
  carga de las cuatro categorías, Inicio, paginación,
  reintento, retorno y búsqueda; Películas/Series positivas
  no acreditan Infantil/Anime ni todos los recorridos.
* H15/H18, UX-02/05, VID-01/03 y controles de reproducción:
  Video/SceneGraph caracterizan foco, D-pad y opciones;
  navegación descendente y selección conservan propietario
  vigente y no ejecutan otra acción. QA incorpora negativos
  de eventos retirados y confirma controles físicos.
* H20/H21/H28/H30, CAT-01/02, SER-01/02 y RES-01:
  Catalog/Library/Video verifican identidad de serie,
  temporadas y episodios, deduplicación y admisión,
  conservación de lista/foco, recuperación y retorno.
  No inferir identidad sólo por etiqueta o índice.
* H22/H29, CAT-03/CAT-02 transversal, UX-03/05 y SEC-01:
  Catalog/Search reproduce teclado, envío, dueño,
  respuesta, selección de resultados, filtro y retorno.
  Mantener acceso sin autenticación interactiva, propiedad
  y aislamiento de contexto.
* H23/H30/H33, HOME-01, RES-01, SEC-01 y SET-02:
  Persistence/Catalog/Settings verifican identidad y
  alcance del arte de Historial, caché y persistencia,
  recuperación y conteos, sin divulgar firmas ni
  localizadores. La falta de portada no prueba pérdida
  de registro ni establece su causa.

Cada frente caracteriza RED/GREEN sobre fuente exacta,
con revisión independiente y negativos de aislamiento,
propiedad y contexto. DoD técnico y repetición física
se conservan separados; no se cierra P0 por cantidad
de pruebas ni por carga parcial de las vistas. Los
resultados de encargos en curso se incorporarán por
revisión exacta. No se publican capturas ni nuevos
identificadores. RTM VISTA PREVIA, aceptación no otorgada,
denominadores y disposiciones históricas intactos.

Resultados dirigidos del incremento posterior
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: las siguientes correcciones se integraron
localmente después de 7fbaec1f; no pertenecen a los
bytes de 2.0.96 ya probados.

* 8722c1ae: navegación vertical Down hacia Opciones y
  Up al control anterior, sin emitir seek ni pausa;
  conserva navegación horizontal y apertura/cierre
  del menú. Control dirigido 22/22 PASS.
* 6879c0b1: vista de búsqueda permite consulta nueva
  en acceso directo, sin adoptar un snapshot anterior
  no delimitado; retiene el requisito de scope
  verificado para resultados conservados. SceneGraph
  6/6 y navegación35/35 dirigidos PASS separados.
* af466240/a7a98b50: directorios de temporadas con
  identidad contradictoria requieren solicitud explícita
  sin enlazar números contradictorios; no reproducir
  episodios sin vínculo desde raíz cuando directorio
  está sin resolver. Aviso explícito reemplaza tarjetas
  no disponibles y conserva otras temporadas válidas.
  Identidad15/15 y vecinos172/172, tarjetas22/22 y
  detalle48/48 dirigidos PASS por separado.
* cbcfebb8: verifica identidad, tipo, padre y scope del
  sobre externo antes de arte anidado; rechaza controles
  ASCII de URI completa, conserva bytes query legítimos.
  QA envelope40/40, VOD51/51 y cold41/41 PASS separados.
  No acredita arte visible físico, ni divulga las
  referencias privadas. 7131aac9 incorpora controles
  de temporadas y arte/arranque frío en el carril CI
  Roku vigente.

Verificación integral del corte sucesor pendiente;
los ensayos dirigidos no prueban aceptación física ni
la causa de todos los síntomas. P0 disponibilidad
permanece abierto hasta repetir criterios físicos de
catálogo, búsqueda, temporadas, reproducción, controles,
retorno e Historial. No se adjudica nuevo estado de
aceptación ni se modifica 2.0.96.

Ampliación dirigida: buffering y ventana de arte
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: 11b8d763 permite enfocar únicamente Opciones con
renderer VOD instalado en buffering y retirar controles
visibles sin convertir Back en salida de reproducción.
Rechaza transporte de foco obsoleto, renderer terminal
o no instalado; no emite seek/pausa. RED 24 PASS/4 FAIL,
GREEN29/29; vecinos menú7/7, owner14/14 y foco16/16
separados. No acredita estado ni interacción física.

12db8307 drena una única vez la cola de hasta diez
filas de Historial con dueño, tarea única y plazo
existentes, revalidando identidad antes de asignar;
no reintenta una fila fallida dentro de esa vista.
RED 0 PASS/3 FAIL, GREEN3/3; vecinos envelope40/40,
VOD51/51, cold41/41, return38/38 separados.
cbcfebb8 rechaza cinco sobres/URI contradictorios
sin divulgar sus datos; 18be1986 añade cola acotada
al carril Roku canónico. Verificación integral y
física del corte sucesor pendientes; no se concede
aceptación ni se cierra P0.

LAB-0054: construcción técnica y retención por CI local
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: LAB-0054 2.0.97, fuente f324cad3, construido
privadamente dos veces; HOLD/no entregado.
La verificación pública integral registró FAIL en
test_roku_verify_entry, tres pruebas de orquestación:
seis entradas del carril dirigidas no estaban incluidas
en la expectativa exacta RUNNERS. Se conserva ese FAIL
y sus artefactos, sin declarar aceptación ni reusar
el identificador para otro corte.

297b661e agrega las seis entradas exactas:
season-identity, cold-green, vod-green, vod-type-green,
envelope-green y queue-green. Los controles conservan
orden, staging común y fail-fast previo a replay
general; no se alteró fuente productiva ni se
debilitaron aserciones. Revalidación dirigida 11/11
PASS. El resultado no sustituye el FAIL de f324cad3.

El sucesor b0827358 reserva 2.0.98; campañas públicas
e integral Roku exactas todavía pendientes. Mantener
P0 disponibilidad y recorridos físicos pendientes,
RTM VISTA PREVIA y aceptación no otorgada. No
entregar LAB-0054, modificar sus artefactos ni
atribuir resultados de otra revisión.

LAB-0055: retención por extracción de arnés Roku
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: candidato 2.0.98, fuente e6f4650f, construcción
técnica privada, HOLD/no entregado. La campaña Roku
integral registró FAIL en el arnés catalog-state-view:
HandleSearchTypeKey no se incluyó en la extracción
de fuente. El fallo se conserva con su procedencia;
no se acredita defecto funcional a partir de la
omisión de un colaborador del arnés.

37530b60 corrige sólo el arnés: extrae el manejador
real y representa una consulta emitida al verificar
el mensaje de resultado vacío, sin cambiar las
aserciones ni selección histórica de fuentes.
Control dirigido 31/31 PASS, sufijo de campaña
88/88 PASS y prefijo anterior PASS; las poblaciones
se conservan separadas y no sustituyen el FAIL
de la campaña original.

f7a90621 reserva el siguiente candidato 2.0.99,
campañas completas y comprobación física pendientes.
No declarar PASS integral, modificar los artefactos
retenidos ni transferir resultados de otra revisión.
P0 físico abierto; RTM VISTA PREVIA, aceptación y
admisión no otorgadas.

Retención 2.0.99 y distinción de opciones de temporada
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: el candidato 2.0.99 fue construido privadamente
y permanece HOLD/no entregado por etiquetas ambiguas
cuando identidades distintas comparten número de
temporada. No se altera ese artefacto ni su evidencia.

c706ab7c distingue únicamente IDs distintos con el
mismo número visible mediante «Temporada 1 · opción
1 de 2», calculado sobre el rail completo; conserva
orden, foco, ruta y etiquetas de temporadas únicas.
TDD RED 48 PASS/2 FAIL, GREEN51/51; tarjetas22/22
PASS en población separada. No equiparar distinción
visual con resolución de identidades contradictorias
ni con reproducción de episodios.

9faf53d7 reserva 2.0.100; campaña integral exacta y
cualificación física pendientes. P0 físico abierto,
RTM VISTA PREVIA y aceptación no otorgada; se
conservan todos los fallos/artefactos anteriores.

Recepción técnica de LAB-0057
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: LAB-0057, versión 2.0.100, corte exacto
``f66f79df81e613d350c005310246c1ec41e6c3a4``.
Doble construcción privada byte-idéntica PASS;
SHA-256 ZIP
``d349b79e3e41f86b3e31847847e487f119fd6a3e9a9f1f949ca331836d8166f5``.
Replay histórico 362/362 PASS. Verificación pública
local con Node24 PASS, no equivalente al perfil
canónico Node22; éste y la campaña Roku integral
exacta están en curso al registrar. No acreditar
PASS integral ni aceptación hasta sus resultados.

El corte integra correcciones posteriores a la
recepción física 2.0.96: separación de vista de
búsqueda y conservación de scope de snapshot;
foco vertical de Opciones y acceso durante buffering
instalado; identidad explícita y aviso de temporada
no resuelta, etiquetas de opciones de IDs distintos,
formato de ordinal entero 758426ba e identidad
episódica roInteger desencapsulada baf0c7a2 sin
modificar identidades textuales. Recuperación de
arte Historial acotada por dueño, contexto e identidad,
incluido rechazo de sobres contradictorios y
ventana de diez filas. Se conservan las pruebas
dirigidas de cada revisión, no sumarlas ni transferir
al corte anterior.

Dirección reportó Películas y Series visibles en
2.0.96; la búsqueda, controles/retorno, temporadas/
episodios e Historial seguían con incidencias.
No deducir éxito ni causa física del corte nuevo
a partir de esos resultados locales. P0
disponibilidad VOD y criterios de recorrido completo
permanecen abiertos a repetición física; instalación
y cualificación física de LAB-0057 NOT_RUN.
No modificar ni reusar artefactos 2.0.97–99
retenidos, sus FAIL ni recibos. RTM VISTA PREVIA,
admisión/aceptación no otorgadas ni promoción.

Verificación exacta concluida de LAB-0057
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: LAB-0057, 2.0.100, corte f66f79df:
verify.sh full con Node22.16 PASS, además de
la comprobación pública Node24 anteriormente
registrada. roku_verify.sh integral PASS, 267
fases dirigidas y replay histórico 362/362
separado; compilación BSC verificada como
población independiente. No sumar poblaciones
ni trasladar resultado al sucesor documental.

Una ejecución exploratoria paralela cold-green
registró timeout bajo carga concurrente; la
campaña canónica posterior terminó PASS sin
cambiar el límite. Se conserva el timeout y no
se modifica el oráculo por ese resultado.
El commit exclusivamente documental 1fb96963
fue verificado con Gate, fsck, estructura y
cinco pruebas PASS; no cambia la fuente construida.

LAB-0057 permanece inmutable, sin publicación
Git acreditada, cualificación física NOT_RUN.
P0 físico VOD/recorridos abierto, admisión y
aceptación no otorgadas, RTM VISTA PREVIA.

Recepción física 2.0.100 y siguiente incremento
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: Dirección reporta nuevas incidencias en 2.0.100,
LAB-0057, fuente asociada f66f79df: búsqueda sin
resultados visibles (prioridad P0), Historial sin
portada, siguiente episodio abre ficha en vez de
reproducción, menú flotante y control Contraer/Ampliar.
La disposición exige rail principal fijo y controles
integrados; no se adjudica causa física única ni
aceptación de las vistas por estas observaciones.
Conservar la evidencia local previa de LAB-0057 y
el reporte físico positivo parcial 2.0.96 de
Películas/Series. No modificar artefactos ni recibos.

Correcciones locales preliminares posteriores, no
atribuidas al ZIP 2.0.100:

* H21 y reproducción: 5a47bf2c revoca renderer previo,
  publica carga sucesora antes de STOP y rechaza
  terminales/residuales anteriores. RED21 PASS/4 FAIL,
  GREEN25/25; el recorrido siguiente automático/
  manual y apertura efectiva siguen pendientes de
  comprobar físicamente.
* H22/H29, CAT-03 y SEC-01: 3c1708fe reconoce
  roInteger del código de retorno Portal sin coerción
  amplia; RED10 PASS/6 FAIL, GREEN16/16 y nativo16/16
  separados. 652b1336 vincula tarjetas a consulta,
  filtro e identidades visibles para no reutilizar
  resultados obsoletos. 77109b3b rechaza sobres sin
  grupos de búsqueda, conserva filas admitidas en
  continuación inválida, guía inicial y reintento.
  RED33 PASS/10 FAIL, GREEN43/43, regresiones353/353
  dirigidas separadas. No acredita proveedor real
  ni explica por sí solo ausencia física de resultados.
* H23/H30/H33: f06444df conserva identidad externa
  comprobada y evidencia de temporada del sobre
  dueño, valida campos internos y rechaza ausentes/
  contradictorios sin persistir URI privada. QA
  independiente owned-envelope8/8, retorno38/38,
  restart14/14, overlay17/17 y owner18/18 separados.
  Portada visible, persistencia/reinicio físicos
  siguen pendientes.
* UX-02, H15/H18 y navegación: 3e9bc438 ancla
  Opciones en banda inferior con pistas inline, una
  selección rectangular, viewport y región de
  subtítulos conservados; elimina toggle del rail
  en vistas principales y mantiene etiquetas/foco/
  rutas. RED11 PASS/7 FAIL, GREEN18/18 dirigidos.
  Ajustes y ficha están en otro alcance de integración;
  no acreditar su rail ni geometría física todavía.

bd0f5d29 y 07a240f4 amplían controles del carril
Roku existente; entrada CI local 11/11 PASS.
El corte 93e6ed77 reserva 2.0.101; verificación
integral exacta, ZIP y cualificación física pendientes.
P0 búsqueda abierto: Catalog/Search/Portal/Library
y QA deben probar consulta real, resultados visibles
seleccionables, error/reintento, filtros y retorno
sin cruce de contexto; Video/SceneGraph y Persistence
revalidan siguiente, dock/rail e Historial por separado.
RTM VISTA PREVIA, prioridades y claves conservadas,
sin aceptación física, publicación ni promoción.

Retención LAB-0058 y disposición del candidato sucesor
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: LAB-0058, versión 2.0.101, corte exacto
``188afe8ab07616d14016b6f0cc2812189bfa5eba``, doble
construcción privada PASS, SHA-256 ZIP
``5d693cae4f99e82927b2a66791612c8b029183a7cdcfd47129539ec159f6ac33``.
Verificación pública local PASS, campaña Roku integral
FAIL en run_player_options badge-green: el arnés esperaba
cuatro filas simultáneas en una banda de tres. HOLD/no
entregar; preservar artefacto, recibos y FAIL histórico.

0f8bacdb corrige sólo el arnés mediante navegación Down
real para revelar fila no disponible al desplazar ventana,
conserva comprobación inicial y pendiente/confirmada,
rechaza indicador activo falso y verifica que no se
aplica pista. RED 16 PASS/1 FAIL, GREEN17/17;
no modifica fuente productiva ni debilita el contrato.

El corte retenido incluye 2f35079b, Ajustes conserva
rail Home y refluye panel en viewport de contenido
(46/46 dirigidos), y d794dba1, ficha VOD normal
uniforme con rail, retorno de foco y retiro antes de
navegar (9/9 dirigidos). El video nativo retenido y
sus coordenadas conservan excepción; no imponer rail
sobre video ni alterar selección vigente. 188afe8a
incorpora control de ficha al carril Roku. Son pruebas
locales separadas, no inspección visual física. Se
consultaron las referencias oficiales Roku de foco,
Video y teclado para orientar estos contratos;
no se acredita lectura del documento privado de
Dirección en esta ejecución.

LAB-0059 2.0.102, nuevo corte
``0c256076afbcce6eb465dc07de24ad89ec018101``, campañas
pública y Roku integral exactas en curso, construcción
pendiente al registrar. P0 físico abierto, RTM VISTA
PREVIA, admisión/aceptación no otorgadas; no trasladar
resultados ni alterar LAB-0058 o fallas anteriores.

Recepción técnica local LAB-0059
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

POST: LAB-0059, XuperTV Roku 2.0.102, corte exacto
``0c256076afbcce6eb465dc07de24ad89ec018101``.
Doble construcción privada byte-idéntica PASS;
SHA-256 ZIP
``d5f9224b5c03cd271f827abc793af4d3d27f78a05faf81c46aa7f46d63441464``.
Verificación pública full Node22 PASS; Roku integral
PASS, 271 fases dirigidas y replay histórico 362/362
separado. BSC, Git Gate y fsck PASS. No sumar
poblaciones ni atribuir resultado a otro corte.

Físico NOT_RUN; aceptación/admisión NOT_GRANTED.
No se acredita publicación Git: dry-run sin
autenticación efectiva. P0 búsqueda y los recorridos
físicos registrados permanecen abiertos, sin afirmar
corrección física; LAB-0058 HOLD y su FAIL original
se conservan. El registro posterior no altera el ZIP
ni exige reconstrucción. RTM VISTA PREVIA, sin
modificar ancestro ni denominadores.

Incremento de diseño aprobado y siguiente cualificación
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

PRE: Dirección aprueba como implementación las once imágenes de diseño
aportadas en esta ejecución. No concede aceptación física. Base de
gestión e33ae65e; LAB-0059 permanece inmutable y pendiente de cualificación.
Las imágenes y los datos del proveedor permanecen bajo custodia privada;
este registro no reproduce su contenido ni infiere mediciones no obtenidas.

Los incrementos son candidatos locales; las pruebas se atribuyen
exclusivamente a las revisiones y cohortes indicadas, no al ZIP anterior.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Frente y propietario
     - Resultado local
     - Siguiente control de aceptación
   * - Video/Media y QA: seek, pausa, recuperación
     - 4d7ebaee liga rebuffering al seek vigente sin extender plazo;
       RED 15 PASS/3 FAIL, GREEN 18/18. 5a6a61c3 persiste posición
       confirmada al pausar/detener; regresión 55/55.
     - Seek -15/+15, llegada y avance posterior efectivos, pausa,
       buffering, reintento sin VOD-002 prematuro, retiro de intento.
       Reiniciar y comprobar posición guardada, no destino solicitado.
   * - Audio y QA: pistas nativas
     - 38beda34 admite identificadores numéricos de pista sin booleanos,
       conserva dueño e idioma explícito. RED 14 PASS/3 FAIL, GREEN 17/17.
     - Seleccionar idiomas reales sin perder posición; confirmar
       renderer y audibilidad, subtítulos visibles y sincronía por
       separado; no usar sólo el indicador de selección.
   * - Catalog/Series y SceneGraph: temporadas y tarjetas
     - a17b6588/9fee146f proyectan progreso por capítulo/temporada;
       Visto sólo con término registrado, barra sólo con duración
       validada. Dirigido 5/5; arnés de arte mantiene aserciones.
     - Recorrer temporadas por ID y episodios reales, portada
       proporcional, anterior/siguiente correcto y sin autoplay no
       autorizado, estado guardado al reiniciar.
   * - Architecture/Roku: ficha/minirreproductor
     - 17dcd90f presenta panorama propio y oscurecimiento, progreso
       inequívoco y diálogo Continuar/Reiniciar preexistente, mini sin
       fondo sobre la apertura. RED 3 PASS/4 FAIL, GREEN 7/7.
     - Contraste azul y legibilidad, ausencia de recorte, foco/retorno,
       mini/fullscreen con continuidad del mismo intento. Sin panorama
       no inventar fondo; recomendaciones requieren datos reales.
   * - SceneGraph/Settings y QA: Ajustes
     - 11264928 ordena preferencias reales de reproducción antes de
       información del equipo y mantiene acciones. RED 48 PASS/4 FAIL,
       GREEN 52/52.
     - Navegar por categoría, modificar y releer preferencias reales,
       distinguir diagnóstico/capacidades y almacenamiento por ámbito.
   * - Catalog/Search/Portal y QA: búsqueda
     - 46520ba1/75da4967 verifican estados y refrescan controles del
       resultado dueño: carga, vacío, error. RED 9 PASS/4 FAIL,
       GREEN 13/13.
     - Consulta real conocida, resultados seleccionables progresivos,
       filtros, error/reintento, cancelación y retorno sin cruce.
       P0 búsqueda permanece abierto.
   * - Video/SceneGraph: superficie de controles
     - 012af94c/d44833c4 añaden dos filas de controles azules, accesos a
       audio/subtítulos/calidad y vecinos de episodio verificados;
       4e3f1c4f integra localmente la superficie.
     - Mando, foco único, navegación sin seek accidental, opciones
       funcionales, banda y subtítulos libres, retiro del dueño anterior.
   * - Product/Catalog/Persistence y QA: Inicio/Historial
     - Los incrementos de progreso y portada aportan capacidad
       transversal; no acreditan composición integral nueva de Inicio
       ni recomendaciones reales de ficha en este lote.
     - Filas con datos reales; Continuar viendo, favoritos, historial y
       último canal al reiniciar; aislamiento, retorno, portada física,
       caché acotada sin rankings ni recomendaciones inventadas.

cf94ab72 incorpora controles locales seek-before-buffer-green,
episode-progress, cinematic-movie y numeric-green al carril existente.
No equivale a CI hospedada ni a cualificación del candidato exacto.
Quality Engineering conserva revisión independiente, Modelo B,
reproducción nativa y separación experimental. RTM VISTA PREVIA,
aceptación NOT_GRANTED y P0 abierto; no cerrar por conteos o nuevos ZIP.

Referencias complementarias consultadas (Roku Developer Documentation,
consulta 31 de diciembre de 2026, revisión web vigente sin copia
versionada fijada en esta ejecución):

* https://developer.roku.com/dev/docs/video y
  https://developer.roku.com/dev/docs/playing-videos : estado, buffering,
  posición y selección de pistas.
* https://developer.roku.com/dev/docs/poster y
  https://developer.roku.com/dev/docs/data-management : escalado,
  recursos y retiro de nodos.
* https://developer.roku.com/dev/docs/remote-control-events ,
  https://developer.roku.com/dev/docs/keyboarddialog y
  https://developer.roku.com/dev/docs/scenegraph-xml : foco único,
  teclado nativo y composición de vistas.

No acreditan compatibilidad del firmware físico particular. Las
referencias previamente autorizadas Playlet 0.48.11,
Samples-master/samples2, Hydra y SGDEX permanecen identificadas en
el índice de referencias de conocimiento
:doc:`../knowledge-base/references/index`. No se acredita lectura,
versión efectiva ni integridad de sus copias de Library en este despacho;
recuperarlas antes de ampliar implementaciones basadas en ellas.

POST de Dirección sobre LAB-0059 / 2.0.102:
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

En nueva evidencia física, Dirección reporta búsqueda todavía sin
funcionar, falta de acción visible Agregar a Favoritos en fichas de
película/serie, portada de serie repetida y controles antiguos; confirma
visibilidad de catálogo y canales favoritos. Es recepción parcial de
observaciones, no aceptación global; conservar identidad del ZIP y
resultados técnicos previos sin modificarlos. No se atribuyen estas
observaciones al candidato local posterior.

Catalog/Search/Portal y QA mantienen P0 búsqueda abierto hasta
resultados reales visibles y seleccionables con retorno y aislamiento.
SceneGraph/Library/Persistence deben incorporar acción visible y
funcional Agregar/Quitar de Favoritos de película/serie y comprobar el
descriptor persistente, ámbito y restricciones; no habilitar una acción
que sólo cambie el indicador. Series/Detail/Video revalidan arte de
capítulo, proporciones y controles sobre el siguiente corte exacto.
Registrar los resultados físicos de Dirección separadamente, sin
publicar imágenes ni datos del proveedor.


Correcciones locales posteriores a LAB-0059
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

* CAT-02/03: 737ed102 normaliza únicamente índices enteros válidos del
  evento de confirmación de búsqueda. El doble SceneGraph reproduce el
  índice encapsulado y rechaza valores malformados (15/15); la causa
  observada en el doble no se declara causa física única. La respuesta
  real del proveedor y la pantalla en Roku quedan pendientes.
* CAT-01, HOME-01 y SEC-01: 565e877a ofrece Agregar/Quitar de Favoritos
  en ficha de película (derecha desde Reproducir) y serie (arriba desde
  Temporadas), con identidad, restricciones y confirmación de escritura
  existentes. RED 3 PASS/9 FAIL, GREEN 12/12 y vecinos 237/237.
* SER-01/02: 5794bb4d oculta sufijos técnicos de episodio sólo cuando
  temporada y número están corroborados; no modifica identificadores ni
  títulos descriptivos. GREEN 11/11; vecinos 145/145.
* HOME-01/RES-01: e400845d recupera arte Live únicamente desde caché
  vigente del mismo ámbito, sin guardar URL firmadas. RED 25 PASS/1 FAIL,
  GREEN 32/32; sin caché válida se conserva el estado Sin portada.
* SET-01/UX-02: 2c7557eb refleja Ajustes en el rail mientras el
  panel está abierto y restaura la selección anterior al salir. RED 2
  PASS/3 FAIL; dos controles nuevos 5/5 y vecinos 38/38.

El lote físico adicional muestra búsqueda y controles sobre el video,
favoritos de canales, ajustes e historial sin algunas portadas. Las
capturas permanecen en custodia privada. Una captura negra del área de
video no demuestra por sí sola la ausencia de reproducción. Pendientes:
búsqueda y selección reales, acción de favoritos y persistencia, arte
en frío, foco con mando, audio/subtítulos y continuidad de reproducción
en Roku. No se modifica LAB-0059 ni se declara aceptación física.


LAB-0060 en HOLD y sucesor técnico
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El corte 50d58d6d8479a88b46049ff5182ce8fc78f3ccfe produjo dos
construcciones privadas idénticas de 2.0.103, SHA-256
6ea62e227761fe585a5287bb5cbb10c03e708ed3cfdbfd25320c05d02700fa32.
La verificación pública falló: 6 de 98 casos esperaban una lista de
invocaciones anterior. La campaña Roku de este corte se interrumpió
después de detectar el fallo público; no constituye PASS completo.
Conservar LAB-0060 en HOLD, sin instalación ni admisión. El commit
38b32c8d incorpora las ocho invocaciones al oráculo explícito de
entrada, conservando comprobaciones de orden y fallo temprano.
La versión sucesora no reutiliza 2.0.103.

Directiva UX/UI posterior a LAB-0061
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

En el alcance existente de CAT-02/03, VID-05, SER-01/02, RES-01,
HOME-01, SET-01/02, UX-02/04/05 y SEC-01 se coordinan búsqueda,
continuación automática, fichas, Inicio, Ajustes y progreso. Los
responsables de Roku, SceneGraph, Catálogo, Video y Calidad conservan
sus contratos y revisiones independientes. Consultar la
:doc:`../requirements/traceability` para límites y criterios pendientes.

La construcción de un candidato no cierra la cualificación. Mantener
los hallazgos físicos abiertos hasta repetir los recorridos con el
corte y dispositivo identificados. Las capturas se conservan privadas.

Despacho concurrente posterior a LAB-0062
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dirección recibe 2.0.105 como candidato técnico, no como aceptación.
Se conserva su corte 23cbe27f y su evidencia. El siguiente incremento
trabaja sobre los mismos requisitos y registros, sin autorización de
instalación o publicación estable:

* Catalog/Search: CAT-02/03, P0. Reproducir entrada, solicitud, contexto,
  respuesta, clasificación, presentación y apertura; aislar sólo causas
  demostrables. Conservar cancelación y diagnóstico sin secretos.
* Roku Media: VID-01–05 y RES-01/02, P0. Corregir controles,
  posición confirmada, búfer verificable y continuidad. No iniciar un
  episodio sin identidad y propietario vigentes.
* Audio/Subtitle: AUD-01/02 y SUB-02, P0. Revisar pistas nativas y SRT
  externos; persistir sólo preferencias recuperables por identidad
  estable, sin guardar URLs de acceso. Conservar autoridad del sistema.
* UX/UI y Architecture: UX-02/04/05, SER-01/02, HOME-01 y SET-01/02.
  Contrastar las diez referencias pantalla por pantalla; modificar
  componentes reutilizables y contratos sin inventar datos.
* Quality verifica independientemente fuentes, recorridos y controles
  negativos. Build conserva G01/G02, versiones y admisiones separadas.
* Project Management y Business Analysis mantienen la trazabilidad de
  los 15 apartados en :doc:`../requirements/traceability` y los estados
  existentes en `planning/backlog/modular-refinement.json`. Documentación
  actualiza contratos y límites sin publicar capturas privadas.

La búsqueda y la cualificación física no se cierran por compilación,
pruebas sintéticas o construcción del ZIP. Registrar los bloqueos
específicos sin detener los trabajos independientes.

Resultado local del incremento posterior a LAB-0062
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

* Catalog/Search: e161d55a corrige el sobre roString y el callback
  retirado después de decodificar. RED de sucesor tardío y GREEN 36/36;
  vecinos 213/213 separados. Traza por etapas sin datos sensibles.
* Roku Media: fc79177b proyecta el porcentaje nativo de carga sólo para
  el renderer vigente; 30/30 y 218 controles vecinos. No acredita búfer
  temporal ni reproducción física.
* Audio/Subtitle: 28001616 restaura idioma SRT sólo si la licencia nueva
  es inequívoca y hay avance confirmado. GREEN 35/35 y 178 vecinos.
* Architecture: ca1dc49a revalida el ámbito después de lecturas y de
  resolver la reanudación. GREEN 29/29; no se reutilizan datos ajenos.
* UX/UI: 0c45e952, 8a8f4392, 8623c6c7, 4e3c15c7 y fa6ad7ae corrigen
  foco, carga centrada y destacado navegable con identidad real.
  Revisión de diez vistas según descripción; no equivalencia de píxeles.
* Quality revisó 3d0ac156 en ocho fases dirigidas; sin defectos
  bloqueantes observados en esos contratos. El marco retirado se probó
  después. Documentación conserva los estados históricos y los límites
  de acceso a los ejemplos. Build integra el modo de porcentaje al carril
  público sin dispensar controles.
* Siguiente despacho: ejecutar CI integral del corte exacto, construir
  dos veces sólo si pasa y registrar SHA y limitaciones en custodia
  privada. Búsqueda, reproducción, pistas, episodios, retorno, favoritos,
  foco y visuales siguen pendientes en Roku físico. No se concede
  instalación, aceptación ni promoción.

Siguiente ciclo de continuidad
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Se inició sobre 3d92a8fd sin alterar LAB-0063. La directiva permanente se
incorpora a :doc:`governance` y el despacho a :doc:`agent-coordination`.
Catalog/Search corrigió la alternativa Unicode; Media corrigió la salida
de carga y la retirada de un sucesor de temporada; Audio corrigió índices
encapsulados; Arquitectura corrigió retención con contexto técnico y
Portal revalidó la exclusión tras la lectura. Calidad revisó por separado
búsqueda, Media, Portal y el conjunto de retención/pistas. Los OID y límites
se registran en :doc:`/requirements/traceability`.

Pendiente: revisión del corte integrado exacto, controles completos de
construcción y CI hospedada. La entrega privada no equivale a instalación,
aceptación física ni publicación estable. Si Git autenticado no está
disponible, preservar la genealogía con el bundle verificado y registrar
la limitación de transporte; no solicitar secretos por chat.

Adjudicación técnica de LAB-0063
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El corte 3d92a8fd / 2.0.106 conserva pública PASS y Roku FAILED:
tres aserciones antiguas de geometría de carga. No se construyó ZIP.
El expediente privado preserva el log fallido y bundle de 37 commits.
La lectura Git de develop funcionó; el dry-run de publicación falló
sin credenciales del entorno y no cambió referencias remotas.

El siguiente corte incorpora la corrección del oráculo 3c9bcc95,
los modos de índices 8ce784a3 y la lectura de Ajustes dea1b268.
Se requiere verificación integral exacta antes de construir otro
candidato. Mantener 2.0.106 reservado y no modificar su evidencia.

Entrega técnica de LAB-0064
~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dirección recibió el candidato técnico 2.0.107 del corte 7e465161.
Se verificaron el ZIP y recibo reproducibles, la biblioteca embebida y
los controles locales; la evidencia se conserva en custodia privada.
No se publicó el código en Git ni se ejecutó la CI hospedada. La instalación, cualificación
física, aceptación y promoción siguen separadas. El siguiente corte
continúa pistas, Historial, Ajustes y gobernanza sin alterar el anterior.

Construcción técnica de LAB-0065
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El corte 3efc94fbea42263d29e0ab485d855b650515dc99 produjo la versión
2.0.108 del Modelo B en dos construcciones privadas idénticas. La
campaña pública y la campaña Roku local pasaron; 316 fases y replay
histórico 362/362 son poblaciones distintas. El SHA-256 del ZIP es
0d07b671f629401230dc0fadc4dd472f9a25a02e8c6741727140263c105d2477.

No hubo publicación Git, instalación, aceptación física ni liberación.
El siguiente corte conserva estos resultados y agrega el control de
acciones manuales de pistas ante un contexto técnico retirado.

Retiro de ficha y continuidad
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El siguiente incremento conserva el dueño de la ficha y comprueba el
orden de los avisos del reproductor. La revisión independiente debe
confirmar tanto el retiro como el retorno válido antes de construir.
No implica aceptación física ni autorización de publicación.

Entrega técnica de LAB-0066
~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dirección recibió el candidato 2.0.109 del corte 58e8743f. La campaña
pública y la local Roku pasaron, y el ZIP del Modelo B y su recibo se
reprodujeron en dos construcciones privadas. El primer intento rechazó
directorios de custodia ausentes sin crear artefactos. Los registros se
conservan; no hubo publicación Git ni instalación.

El siguiente corte corrige la retención y el retiro de ficha ante cambios
de contexto. La revisión de la frontera de avisos fue independiente.
La cualificación física, aceptación y promoción siguen pendientes.

Relacionados de ficha
~~~~~~~~~~~~~~~~~~~~

Catalog/UX incorporó una fila acotada por género explícito de la página
vigente. No se inventan recomendaciones, imágenes ni consultas nuevas.
El control de tipos rechaza metadatos malformados; la fila conserva foco,
apertura y retorno. Build registra su modo dirigido y Calidad revisa la
frontera de propiedad. La cualificación física permanece pendiente.

Adjudicación local de relacionados
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

La revisión independiente verificó el índice acotado, los tipos y el
retorno en 8ebed4b8. El control CI relacionado está registrado en
f0507244. El corte integrado conserva los cambios originales y debe
superar la campaña completa antes de construir. La prueba física y la
aceptación permanecen pendientes.
