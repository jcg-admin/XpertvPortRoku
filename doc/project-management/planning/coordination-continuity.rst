Continuidad directa de Coordinación
====================================

Disposición vigente del 26 de diciembre de 2026
-------------------------------------------------

Dirección mantiene a XPR-COORD-01 como responsable de coordinación e
integración local. Se reutilizan agentes nativos con especialidades separadas
de Roku, Desktop, Build, Calidad y Documentación. Las definiciones canónicas
están en ``.agents/roles/README.md``; no requieren perfiles de proveedor.
El perfil Project Manager Agile se asigna por separado de Documentación
y Calidad; XPR-COORD-01 conserva la responsabilidad de las fuentes del
Sprint y de la RTM, según :doc:`index`.

Cada encargo utiliza una revisión de partida, rutas exclusivas, evidencia
y criterios verificables. Ningún agente reactiva los despachos históricos.

Para renovar Video, Roku Engineering implementa el montaje y retiro;
otra instancia puede contrastar el contexto de eventos en un nodo
reutilizado sin editar la misma ruta. Calidad reproduce el parche desde
la revisión asignada y revisa fallas de montaje antes de que Coordinación
integre. La instancia temporal concluye al aportar evidencia o un
impedimento reproducible. No se crea un rol permanente para un
contrato cubierto ni una Skill para una prueba puntual.

Las decisiones reservadas de construcción, cualificación física y
distribución siguen a cargo de Dirección. C06, Quality Gate y BLD07
conservan su alcance. La publicación Git se rige por la autorización
vigente y G02; no equivale a distribución ni promoción. La aceptación del
integrador se limita al alcance cualificado. No se autoriza OTA ni se
sustituye el libro operativo.

Conserva el checkout íntegro y continúa por Git. Recupera sólo en caso
necesario desde una base publicada o respaldo autorizado, por avance rápido
y con Git Gate e integridad verificada; conserva la custodia por separado.
Los bundles incrementales y las instantáneas anteriores se conservan según
su propósito. No emitas una nueva instantánea sin necesidad de custodia
o solicitud específica de Dirección.

Conciliación de la publicación informada
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dirección confirmó la publicación de
``c90f2aabb2663c7e248ecb6616965edcd384a1af`` en
``xpr-coord-operational-milestone``, desde ``329cc5b3``,
mediante ocho bundles. Coordinación comprobó en Git local la relación de
ascendencia y los 87 commits del intervalo. El
:doc:`registro de ramas </project-management/repository-branches>`
distingue la confirmación de Dirección de la verificación local.
El 27 de diciembre, Dirección confirmó como punta publicada
``d5191d72e7a2c65a44bcbe44d9d755b68fe192f6``. El intervalo de las dos
entregas confirmadas parte de ``469e840c``; comprobamos sus 25 commits y
la ascendencia en Git local, sin consultar ni modificar el remoto.
Dirección confirmó luego la publicación de
``e54ce0d2b07858ff32bb5c98061db6b05967aa90`` desde ``d5191d72``.
La ascendencia y los 34 commits se comprobaron en Git local; esta
confirmación sustituye sólo la punta publicada, no el historial.
La última entrega anterior a esta tanda termina en
``9e6e8d659616c9ea30275b90d99c7c55973266e1``, 24 commits después de
``e54ce0d2``. Ese SHA es base entregada, no publicada. Los avances
posteriores se conservan sin reenviar esos commits. La publicación de
fuentes no admite construcción, cualificación ni distribución.

Dirección confirmó la integración y publicación de
``8f524480ee02f902e3261b9278ccd577d75cbdc7`` en
``xpr-coord-operational-milestone`` mediante 13 bundles. Coordinación
verificó localmente la ascendencia y los 163 commits desde
``1039035609379e6d3d2190bf8908d1c38f12098d``, sin reescribir la
rama ni volver a entregar los bundles ya integrados. La verificación
Windows de ese corte se conserva por separado y no autoriza
construcción, promoción ni distribución.

Dirección confirmó como nueva punta integrada y publicada
``a125877b8920fcedec143e87ebdf57d3feb64839`` en la misma rama, con
árbol limpio y controles Git aprobados. Los seis bundles de la
confirmación comprenden los 83 commits posteriores a ``7b58ca63``;
Coordinación cotejó ese intervalo y su ascendencia en Git local.
No se transfieren a la punta los resultados nativos de cortes anteriores.


Dirección confirmó la publicación de
``92eb592d09440cc8a266228fa9e6197ac5ebc1f8`` en
``xpr-coord-operational-milestone``, desde ``a125877b``. Los tres
bundles comprenden 52 commits, cifra y ascendencia comprobadas en Git
local; no se repite la publicación. La nueva campaña Windows con Node
privado y el adaptador versionado deberá adjudicarse sobre ese corte a
partir de su propio expediente. Los dos resultados acumulados de
``7b58ca63`` permanecen históricos.


Dirección confirmó la integración y publicación de
``512a54386f49deda6cdb9924210522527b704d20`` en la misma rama. Los
dos bundles desde ``92eb592d`` suman 30 commits; se cotejaron su
genealogía y huellas en Git local. Ésta es la base exacta de preparación
de XPR-ROKU-LAB-0001; la autorización no abarca empaquetado,
instalación, promoción, distribución ni OTA. Código posterior y
resultados históricos no cambian la base del laboratorio.

Dirección confirmó como punta publicada
``c6342256bc385d63b148a6d5da8364eee1842d67`` en la misma rama.
La publicación no selecciona por sí sola la revisión del laboratorio.
La propuesta de corrección de XPR-ROKU-LAB-0001 permanece en
``e79c2c9131831bb86ba0aeb19a9bca3dca6f738d``; no se sustituye por
la punta publicada ni se transfieren pruebas entre ambas revisiones.

El plan Windows reportó 121 archivos, 120 coincidentes. El XML
compuesto se escribía con saltos de línea del anfitrión; la corrección
necesita una nueva comparación Windows con ``check-plan``, según
:ref:`xpr-roku-physical-lab`. La construcción y la instalación requieren
autorizaciones separadas y siguen pendientes. No hay ZIP construido,
instalación, ejecución física ni OTA acreditada por este control.

Dirección confirmó la publicación de los 13 commits hasta
``3d78fdfe671a35552af65ef81f1ed58e7c1975eb``. En un worktree limpio
de Windows se conciliaron 121 de 121 insumos y los bytes del contrato.
Se adjudicó construir sólo LAB-0001 con fuentes ``e79c2c91`` y esas
herramientas. El resultado privado no acredita instalación, publicación
oficial ni construcción de Bridge.

Contraste local con referencias Roku
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Recuperamos por lote las copias canónicas de Playlet 0.48.11 y
SceneGraphDeveloperExtensions de ``Library/Roku/References/``. Las huellas
SHA-256 coinciden con el recibo histórico (Playlet ``02a5a487``, SGDEX
``0b127d10``). En ``VideoPlayer.bs`` de Playlet, el trabajo de contenido y
el seguimiento del reproductor anterior conservan identidades de nodos
distintas. Esto define una prueba futura de propiedad, no una atribución
de eventos iguales en el mismo nodo de XuperTV. En SGDEX, ``ContentManager``
cancela cargas al cerrar y ``ViewManager`` preserva el foco de la vista
anterior; son referencias para pruebas de navegación. No se copiaron
fuentes ni se añadieron dependencias.

Aplicación de Search Existing
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

La revisión de Library no agregó otro coordinador. En Thyrox, se usaron
las distinciones entre reserva de rutas, recuperación, ejecución completada
y aceptación. Las notas 16 y 17 de Modern Agent aportan la separación de
contextos y el estado de trabajo, no la necesidad de duplicar el plan.
Las notas 7 y 10 de LLM Architect consultadas tratan inferencia y atención;
no se trasladaron a la orquestación de XPR. La plantilla de trazabilidad
distingue matriz y reporte de cobertura: aquí se conserva esa distinción
en los registros existentes, sin copiar ni sustituir el libro.

La prueba de la adaptación fue integrar resultados aislados por revisión
y huella, y volver a reproducir cuatro fallas Roku en un worktree de
sólo prueba antes de comprobar las correcciones en el árbol combinado.
Se verificó por separado el caso Bridge sobre el escritor productivo,
sin ejecutar el producto Windows. No se copiaron logs de otras iniciativas
ni se considera automática la recuperación de una instancia.

Lección 09: rondas y verificación independiente
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

La lección `Agent Swarm de LLM Architect
<https://chatgpt.com/library?file_id=libfile_2d41d4ebddbc819187edc738545aa069&account_id=personal>`_
(``lecture09-notes.es-mx.tex``, líneas 302–385) sí cubre colaboración
multiagente. Las notas 7 y 10 no representaban todo el curso.
La copia recuperada por lote se contrastó en esas líneas. Se reaprovechan
sus rondas acotadas: integrar y repetir los controles de un lote listo
sin esperar todos los frentes y reasignar una ruta ya liberada.
La integración volvió a ejecutar HLS y Live mientras se revisaban
Portal, búsqueda y la verificación del complemento. No se incorpora
el scheduler, el modelo de evaluación ni una dependencia del proveedor.
La latencia se puede comparar sólo si se registran los dos hitos;
la duración de las pruebas aisladas no mide tiempo de espera.

Especialidades temporales de Roku
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

En la ronda posterior a ``cc2fbb12``, Video conservó en exclusiva
el ciclo del nodo de reproducción; Audio, la elección nativa de pistas;
y Red, el sondeo VOD. Cada cambio tuvo una copia aislada. Quality
repitió los RED/GREEN sin producir los cambios. Se reasignó a un
revisor de eventos para fortalecer el doble y a Audio y Red para
contrastar sus contratos con el SDK. No hubo un nuevo rol permanente.

Se usaron la lección 09 de LLM Architect (líneas 302–385) para
rondas y verificación, Thyrox (secciones 6–7) para propiedad y
aislamiento, y la lección 09 de Modern Agent (líneas 119–172 y
247–296) para delimitar la recuperación de referencias, no para
programar agentes. La plantilla de análisis de negocio conserva
distintos matriz y reporte de cobertura. No se incorporó un
ejecutor, índice RAG ni material privado de esos proyectos.

Antecedente de continuidad directa
----------------------------------

El control del 24 de diciembre se preserva como antecedente de la retirada
de Workers históricos, no como prohibición de delegar a los agentes actuales.

:Control: XPR-COORD-SNAPSHOT-0001
:Fecha: 24 de diciembre de 2026.
:Agente ejecutor: XPR-COORD-01.
:Assignment: XPR-COORD-A0001.
:Estado: continuidad directa; candidato local no promovido.
:Base: coord-0036, b1995ac69a0ef9e1514610f72d2092c6e16d0a20.

Disposición de aquel corte
~~~~~~~~~~~~~~~~~~~~~~~~~~

Por instrucción expresa de Dirección se cierra la modalidad de trabajo con
Workers. No se enviarán los despachos CHARACTERIZATION-0002 (W01),
CHARACTERIZATION-0005 (W02) ni QUALIFICATION-0005-EXECUTION-0002 (W03);
quedan sin efecto operativo. No se eliminan sus documentos ni se alteran
las asignaciones, adjudicaciones o checkpoints históricos. Los trabajos
pendientes pasan a ejecución directa de Coordinación. Este control
prevalece sobre las instrucciones de despacho anteriores, sin extender
permisos de publicación, intervención externa ni OTA.

Integración y custodia
~~~~~~~~~~~~~~~~~~~~~~

* Roku: candidato eeff970cc62aa9134d4f416ade1135fcfe906dac integrado.
  352/352 aserciones locales y 11 suites reproducidas por Coordinación;
  no se duplican las 274 previas. Falta cualificación física y perfil
  contractual Node 22.16.0/npm 10.9.2.
* Desktop: candidato fe0f2358a082e5e602ac4fe86d4671dafd2c65ab integrado.
  Tres fallas ZIP corregidas; 70 PASS, 1 FAIL, 42 NOT_RUN portables.
  113 casos net48 compilados, 113 NOT_RUN en Windows.
* Build y calidad: no hay entrega posterior de QUALIFICATION-0005.
  El candidato privado ASIS-0006, 1f85c5d94991b1ecf504f6b09853d13f88839d3d,
  se restauró con historia completa y fsck estricto; sus 45 adiciones
  frente al padre privado ya existen con igualdad de bytes en coord-0036.
  No se importa de nuevo ni se declara cualificación nueva.
* Los expedientes originales y los bundles de custodia se conservan en la
  instantánea, fuera del árbol de construcción. Las genealogías privadas
  no se fusionan ni se reconocen nuevos checkpoints de Workers.

La evidencia previa permanece en
``.agents/workspace/product-characterization/runs/coord-roku-desktop-characterization/``.
El manifiesto de la instantánea contiene identidad íntegra del proyecto,
estado Git, controles de custodia, evidencia y fuentes de reproducción.
No hay sustitución de los ZIP y EXE históricos.

Orden de trabajo directo
~~~~~~~~~~~~~~~~~~~~~~~~

#. Corregir D05: retiro seguro por identidad de archivo y recuperación
   durable. Reproducir sustitución de ruta, fallo y reintento, acceso
   denegado, renombre, interrupción y recuperación; conservar RED/GREEN.
   No eliminar objetos ambiguos ni declarar equivalencia nativa falsa.
#. Correlacionar D02/R02: estados de sesión, SID, época, propietario,
   cancelación, STOP, respuesta/segmento tardío, URL nueva y escritura en
   curso. Ejecutar pruebas discriminantes sobre las fuentes reales y
   conservar las suites anteriores.
#. Cualificar perfiles Node/npm, brs y BrighterScript; .NET SDK, Roslyn,
   referencias net48, ILSpy y entorno Windows aislado; verificar las
   distribuciones X02 sin confundir recepción y cualificación.
#. Conciliar la discrepancia preexistente de auditoría documental:
   postimagen de traslado distinta. Preservar hashes y auditar historial
   de traslado y ediciones de
   :doc:`doc/architecture/audio.rst <../../architecture/audio>`.
#. Cualificar físicamente Roku y nativamente Windows sólo cuando existan
   los requisitos y autorización correspondientes. Registrar NOT_RUN
   cuando proceda. Conservar estado y límites de cada prueba.

Se mantiene XPR-COORD-LOCAL-ENGINEERING-0001, el estándar de calidad,
las cuatro variables Git, Tim Pope y Git Gate. No se modifica BLD07 ni
la referencia institucional coord-0031; no se promueve una versión,
no se realiza push, OTA o despliegue físico.

Relevo de la ronda de publicación protegida
------------------------------------------

La base de asignación es ``bb6163d`` y el resultado previo de verify
alojado se documenta en :doc:`/engineering/ci-cd`. La condición
establecida por Dirección y su resultado de alcance acotado se
consultan en :ref:`xpr-dec-0002`, :ref:`xpr-act-0002` y
:ref:`xpr-iss-0002`. La ejecución de stage aún no se acredita.

Coordinación mantiene la prioridad P0 de video y audio nativo.
Los frentes independientes usan las asignaciones vigentes en
:doc:`../registers/actions/index`; cada relevo conserva identidad
Git, reserva de rutas, evidencia y revisión independiente.
No se mezclan la integración de producto, la prueba sintética,
la construcción privada, la ejecución física ni la publicación.
