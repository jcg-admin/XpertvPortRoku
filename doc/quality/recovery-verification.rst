Verificación independiente
==========================

Usar el checkout existente en /workspace/XpertvPortRoku. Revisar el estado
y el tablero antes de iniciar una actividad. Para ejecutar las comprobaciones
en un destino nuevo desde la raíz::

   out=$(mktemp -d)
   python3 .agents/tools/verify.py "$out/checks"
   cat "$out/checks/status.json"

Cada comando tiene su propia bitácora. Un código distinto de cero produce
salida global 1 después de completar las otras verificaciones. Un valor
nulo indica que no se obtuvo un código del proceso. El flujo vigente no compara con Manguangua ni construye un ZIP del
producto. Verifica las entradas propias y distingue los resultados de
la campaña histórica, que conserva su interpretación en el corte be8bb8b.

La ejecución de referencia está en research/runs/current. Para comprobar
la captura histórica sin mezclar revisiones::

   old=$(mktemp -d)
   git archive 60dde2a | tar -x -C "$old"
   (cd "$old" && sha256sum -c research/checksums.sha256)
   sha256sum -c research/checksums.sha256

Herramientas
------------

* Linux con Git 2.56.1 y Python 3.12.14 de la imagen. Git recupera la base.
  Python usa zipfile para CRC y contenido, ElementTree para XML sin esquema
  y subprocess para aislar verificaciones. FFmpeg 7.1.5 decodifica el MP3.
* Node 24.22.3 con BrighterScript 0.73.9 y brs 0.45.0 de npm. El primero
  analiza el proyecto sin generar paquetes y el segundo ejecuta funciones
  aisladas. Ninguno sustituye Roku OS.
* Sphinx 8.2.3 y Furo 2025.9.25 de PyPI en /workspace/.roku-tools/venv.
  PlantUML 1.2025.4 de Maven Central usa OpenJDK 21 y Graphviz 2.42.4
  de la imagen. Pandoc 3.1.11.1 se utilizó solo para la migración.
  La compilación HTML comprueba referencias internas, no el comportamiento
  de los dispositivos. Para reproducir la instalación usar el script
  de entorno o ejecutar desde la raíz::

     bash .agents/tools/bootstrap.sh --discover python_docs
     # Cualificar y activar los lotes de documentación antes de continuar.
     XDG_CACHE_HOME=/tmp/xpr-cache java -jar /workspace/.roku-tools/plantuml.jar -tsvg -nometadata doc/architecture/diagrams/channel.puml
     /workspace/.roku-tools/venv/bin/sphinx-build -W -n -E -b html doc /tmp/xpr-html

No ejecutar el publicador completo para probar el ZIP. La prueba auxiliar
verifica la identidad del bloque de empaquetado y utiliza datos sintéticos.
Conservar el registro histórico de M-02 separado del resultado de T01.

Contratos de XPR-EXEC-01
-------------------------

El verificador ejecuta en procesos independientes las pruebas del puente,
ventanas HLS, catálogo y renovación, OTA, subtítulos, sondeo, audio,
instalador, versiones incorporadas, correspondencia de artefactos,
ensamblados y reglas de Git. Para las comparaciones históricas hace falta
el historial completo de la rama. El ZIP de prueba se crea fuera del
checkout. Los ejecutables distribuidos sólo se leen como datos.

Además de las herramientas base se requieren FFprobe y FFmpeg con libx264,
el SDK 8.0.428 de Microsoft con dotnet en PATH y los módulos de análisis
de metadatos descritos en :doc:`/engineering/assembly-detail`. Desde la raíz,
con el SDK disponible, una ejecución aislada se prepara así::

   deps=$(mktemp -d)
   python3 -m pip install --target "$deps" dnfile==0.17.0 pefile==2024.8.26 dncil==1.0.2
   out=$(mktemp -d)
   PYTHONPATH="$deps" python3 .agents/tools/verify.py "$out/checks"
   cat "$out/checks/status.json" "$out/checks/outcomes.json"

El archivo status.json conserva los códigos de salida. En outcomes.json,
cada prueba tiene un resultado independiente.

* **passed** indica salida cero según el contrato de la prueba. Una
  caracterización puede pasar al reproducir una diferencia histórica.
* **different** indica que el comparador informó contenido distinto del
  ZIP Manguangua. Conserva el código 1. Verificar las rutas en compare.log.
* **blocked** identifica requisitos ausentes antes del arranque. La
  bitácora enumera los faltantes. Instalar o restaurar la dependencia.
* **failed** identifica un proceso con salida no satisfactoria. Revisar
  su bitácora para separar fallas de compilación, datos o expectativas.
* **error** identifica una falla de ejecución o el vencimiento del plazo
  de 120 segundos del proceso. No acredita una regresión del producto.

Toda categoría distinta de passed conserva el resultado global 1.
Los bloqueos y errores sin código de salida quedan como null en status.json.

El lote también compara los índices de estructura y transporte y ejecuta
los ensayos de plazo y compilación cruzada. Preparar XPR_NET48 según
:doc:`/architecture/deadline` antes de ejecutar el lote. Las versiones de
SDK y referencias forman parte de la evidencia. No sustituir los EXE
históricos por las salidas temporales de Roslyn.

La verificación loopback usa un puerto TCP efímero exclusivamente local
y datos sintéticos. Requiere permiso de escucha local además de FFmpeg
y Roslyn. El registro de referencia es research/runs/loopback.log.


Nota de cualificación XPR-TSK-ASIS-Q01-01
-----------------------------------------

La recepción por bytes y la comprobación de lote no autorizan instalación ni implican reproducibilidad. Mantener X02 abierta P0, con 37 originales y seis avisos pendientes.

Referencia: ``XPR-TSK-ASIS-Q01-01``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.


Nota de cualificación XPR-TSK-ASIS-Q01-02
-----------------------------------------

Se observó en el candidato un destino parcial sin profile.json y limpieza de staging. No se acredita rollback ni reversión de efectos; preservar evidencia.

Referencia: ``XPR-TSK-ASIS-Q01-02``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.


Nota de cualificación XPR-TSK-ASIS-Q03-02
-----------------------------------------

El kit X02 tiene cinco miembros incluido checksums.sha256 y no contiene originales. La recepción futura requiere hashes, integridad, avisos y custodia verificable.

Referencia: ``XPR-TSK-ASIS-Q03-02``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.

Cualificación residual XPR-TSK-ASIS-Q01-03
------------------------------------------

La custodia experimental del payload se comprobó con archivos sintéticos, ejecutor doble y control adicional de efectos. No se observó ejecución externa ni residuo temporal; el destino parcial sólo se conservó dentro del fixture y no recibió registro de finalización. El guard Python no es una frontera de seguridad general del anfitrión.

Evidencia candidata: ``.agents/workspace/build-engineering/runs/w03-as-is-0002/XPR-TSK-ASIS-Q01-03/evidence.json``. Adjudicación pendiente.


Cualificación discriminante XPR-TSK-ASIS-Q01-04
-----------------------------------------------

Los seis contratos restantes de staging conservan los oráculos de rechazo de adjudicación, destino, licencia e instantánea. La ausencia de una interfaz interna autónoma es estructural y no una frontera de seguridad Python. No acredita rollback ni TOCTOU integral.

Evidencia candidata: ``.agents/workspace/build-engineering/runs/w03-as-is-0003/XPR-TSK-ASIS-Q01-04/evidence.json``. Adjudicación pendiente.

.. _xpr-roku-physical-lab:

LAB-0001: procedimiento dirigido de Roku físico
------------------------------------------------

Este procedimiento prepara la ejecución. No autoriza construir, instalar,
publicar, activar OTA ni ejecutar pruebas físicas. No cambia BLD07 ni
constituye aceptación de C06, del producto o del Sprint.

Puertas y preparación
~~~~~~~~~~~~~~~~~~~~~

#. **Construcción.** Dirección debe autorizarla por separado para la revisión
   exacta y el alcance del laboratorio. Antes de preparar el ZIP, conserva
   el OID completo, las identidades de insumos y herramientas, los resultados
   de las comprobaciones pertinentes y la disposición de Calidad. Registra
   el SHA-256 y tamaño del ZIP resultante junto con su revisión de origen.
   No uses este procedimiento para pasar por alto una guarda de construcción.
#. **Instalación.** Dirección debe autorizar expresamente la carga de ese
   ZIP y el uso del Roku. Antes de reemplazar el canal de desarrollo,
   verifica el SHA-256 del candidato y que esté disponible el ZIP de retorno
   previamente autorizado, también con huella y revisión verificadas.
   Registra modelo, versión y compilación de Roku OS, canal activo y
   condiciones iniciales. Si falta la referencia de retorno, no instales.
#. Carga el ZIP manualmente mediante Development Application Installer,
   sin OTA. Registra si fue instalación, reemplazo o recarga; confirma
   el inicio en el dispositivo antes de correr la matriz. No captures
   credenciales, identificadores privados, URL protegidas ni datos
   personales en el expediente. Usa cuenta y medios autorizados o
   recursos sintéticos; mantén sus identidades técnicas por separado.

Receta de preparación y construcción
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

En Git Bash o Linux, con árbol de trabajo limpio y herramientas privadas
verificadas, el primer comando sólo valida fuentes temporalmente y el
segundo sólo evalúa la admisión. Sobre ``512a5438`` se espera el rechazo
documentado: no se debe cambiar la política ni sustituir esa revisión
sin adjudicación.

.. code-block:: sh

   revision=512a54386f49deda6cdb9924210522527b704d20
   proof=.agents/workspace/build-engineering/runs/coord-roku-lab-preflight
   sh build/roku/plan_package.sh plan "$revision"
   sh build/roku/plan_package.sh check-authority "$revision" "$proof/evidence-for-review.json"

La revisión de corrección propuesta para el laboratorio es
``e79c2c9131831bb86ba0aeb19a9bca3dca6f738d``, distinta de la punta
publicada. Los 121 archivos estaban presentes en Windows; sólo 120 coincidieron.
Al quitar el nodo DebugScreen, ElementTree abría MainScene.xml por nombre
en modo texto y traducía los 24 saltos del XML compuesto a CRLF. La
simulación de esa escritura reproduce exactamente la huella Windows
reportada. El escritor binario conserva UTF-8 y LF y mantiene intactos
el contenido del contrato y el corte propuesto. Falta revalidar en
Windows nativo tras integrar las herramientas corregidas.

Para diagnosticar sin producir un ZIP, conserva los dos inventarios y
valida el contrato de propuesta desde Git Bash o Linux. Usa la ruta del
contrato conservado, incluso si está fuera del worktree de la revisión
probada. Ejecuta los comandos con las herramientas actualizadas, sin
hacer checkout de la revisión de producto para volver a las herramientas
anteriores::

   revision=e79c2c9131831bb86ba0aeb19a9bca3dca6f738d
   proof=.agents/workspace/build-engineering/runs/coord-roku-lab-preflight/corrected-source
   sh build/roku/plan_package.sh check-plan "$revision" "$proof/first-construction-for-review.json"

Se espera código 0, 121 de 121 y las listas ``missing``,
``unexpected`` y ``changed`` vacías. El código 1 indica diferencias
(tamaño, SHA-256 o conjunto de rutas); el código 2 indica que no se
pudo validar el plan o el contrato. No se requiere modificar
``core.autocrlf``.

Conserva la salida y el código del comando. Una coincidencia del plan
no sustituye la autorización expresa de construcción o de instalación
ni acepta la revisión propuesta por sí sola.

Únicamente tras una adjudicación que vincule revisión, evidencias y
huella de contrato se habilita la receta siguiente. El destino debe
ser nuevo, privado, en un directorio existente y con nombre canónico.

.. code-block:: sh

   sh build/roku/plan_package.sh package "$adjudicated_revision" "$adjudicated_evidence" "$adjudicated_contract" "$adjudicated_contract_sha256" "$private_dir/XuperTV-Roku-2.0.57.zip"

La receta coteja inventario, CRC y SHA-256. En la primera construcción
registra los bytes y SHA-256 de salida sin exigir un ZIP previo. Un
rebuild requiere la identidad de salida adjudicada. Utiliza el ID de
laboratorio en el registro y el directorio privado, no en el manifest.
Una salida válida no autoriza instalarla ni acredita algún caso físico.

Matriz de observación
~~~~~~~~~~~~~~~~~~~~~

Propón para el primer despacho: dos arranques con el equipo apagado,
tres cambios de canal con dos minutos de imagen y audio por señal, un
VOD por formato disponible con dos minutos de reproducción y un salto,
una recuperación de catálogo y dos interrupciones controladas de red.
Mide inicio de señal y retorno desde que se restaura la red; usa 30 y
60 segundos, respectivamente, como umbrales propuestos, no como resultados
ni criterios aprobados. Si Windows sirve los medios por loopback para una
prueba auxiliar, sepárala de la prueba física con la computadora apagada.
Dirección deberá fijar los límites y recursos concretos antes de ejecutar. Registra tiempos reales y repeticiones por caso. Para
cada fila conserva revisión, versión instalada, resultado, condición de
prueba y evidencia. Si una precondición falta o no se observa la salida
exigida, no marques PASS: usa NOT_RUN si no se ejecutó o REVIEW si la
evidencia es insuficiente. Un incumplimiento observado es FAIL.

.. list-table::
   :header-rows: 1
   :widths: 22 38 40

   * - Control
     - Ejecución dirigida
     - Evidencia mínima para PASS
   * - Inicio y autonomía
     - Abre el canal con el equipo de escritorio y Bridge apagados;
       comprueba acceso autorizado y reapertura con la sesión prevista.
     - Se abre y carga el catálogo sin Bridge, Installer ni FFmpeg
       externos. Registra tiempo de inicio, y presencia o ausencia de
       solicitud de credenciales sin guardar su contenido.
   * - Catálogo y navegación
     - Recorre Vivo, Películas y Series. Carga otra página y vuelve al
       listado desde detalle; repite con una falla controlada de página.
     - Conserva selección y filas válidas; recupera la página sin
       duplicados. Registra las pantallas y acciones observadas.
   * - Vivo y estabilidad
     - Reproduce una señal autorizada compatible y cambia de canal
       según la matriz. Mantén cada señal el intervalo acordado.
     - Imagen y audio observados; tiempo al primer cuadro y sonido,
       intervalos de interrupción y resultado de cada cambio. Un inicio
       transitorio no acredita estabilidad.
   * - VOD y variantes
     - Abre película y episodio compatibles, pausa, reanuda y salta.
       Prueba una fuente incompatible y, si existe, una compatible alterna.
     - Posición observada antes y después del salto, continuidad al
       reanudar y decisión explícita ante incompatibilidad. No se inicia
       un transcodificador para salvar la variante.
   * - Medios, audio y subtítulos
     - Usa los formatos autorizados de la matriz (MP4, TS progresivo,
       HLS/TS y HLS/fMP4 cuando estén disponibles). Cambia las pistas
       de audio y de subtítulos que anuncia el recurso.
     - Registra formato, variante y pistas por caso. Confirma imagen,
       audio audible y subtítulo visible y sincronizado. Descargar un SRT
       o analizar medios con FFprobe no sustituye la observación física.
   * - Recuperación y permanencia
     - Interrumpe y restablece de forma controlada la conectividad;
       sal con Home y vuelve a abrir. Incluye cambio de red si se autorizó.
     - Registra tiempo hasta recuperación, estado de sesión y reapertura,
       sin dependencia de una IP fija ni pérdida no prevista del canal.
       Distingue reconexión automática de intervención del operador.

Presentación reutilizable de catálogo y VOD
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El indicador LoadingIndicator conserva su contrato SceneGraph.
PlaybackStatusOverlay distingue preparación, buffering y búsqueda
de otra fuente. Sólo muestra Atrás: cancelar mientras se espera en
VOD y Atrás cierra esa espera, no cuando cierra el menú. No presenta
un porcentaje estimado sin un dato vigente de reproducción.

CatalogStateView presenta carga, vacío y error sin tomar propiedad de
filas, selección ni solicitudes. PlaybackErrorDialog muestra códigos
identificados; no presenta URL, credenciales o motivos sin validar.
Atrás y Reintentar quedan en HomeScreen. El detalle conserva el
marcador de póster existente, sin duplicarlo.

Las comprobaciones BrightScript con dobles cubren el control del
indicador, la cancelación de la operación y la restauración de foco.
Animación, alineación y foco físicos requieren un despacho autorizado.
En la siguiente ejecución física autorizada, registra estas observaciones
por separado; un PASS del arnés no sustituye ninguna de ellas:

* Abre una ficha VOD y, después, un recurso sintético que pueda tardar
  antes de entregar el primer cuadro. Comprueba que el aro se detiene al
  terminar la carga de la ficha y que el reproductor distingue preparación,
  buffering y recuperación. Si falta el porcentaje, no lo infieras.
* Abre Opciones durante el buffering. Comprueba que la banda no tapa las
  opciones, que Atrás cierra primero el menú y que el estado visible al
  volver corresponde al intento vigente.
* Comprueba el timeout con una fuente sintética que no entrega datos.
  Distingue recuperación o diálogo terminal de un aro indefinido.
  Repite con Atrás antes del plazo y comprueba que un aviso tardío no
  reabre el reproductor ni cambia el foco o el catálogo.
* Abre el diálogo de error desde un caso de prueba sin credenciales reales.
  Comprueba que Reintentar conserva el contexto y que Atrás recupera el
  foco de la ficha conservada. Provoca por separado una falla de página
  posterior y confirma que las filas ya cargadas siguen navegables.

La restauración de selección recibe filas, fila previa y tipo de
medio explícitos; un código compartido no confunde Vivo con VOD.
La extracción conservó los tres controles dirigidos antes y después,
y pasaron 56 controles de categoría VOD.

Foco y sintonización en la guía Vivo incrustada
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Con el foco en una acción de la vista previa, como Categorías, Arriba
y Abajo no deben cambiar el canal seleccionado, la tarjeta ni el código
del canal que se reproduce, ni iniciar otra solicitud. Ya en la lista
de canales, las flechas sólo cambian el resaltado; OK solicita
explícitamente la sintonización y debe respetar la protección por PIN.

La vista previa presenta los datos del canal sintonizado y aplica
Favoritos al dueño activo. Una acción explícita de la lista usa la
fila resaltada. La transición desde la vista previa a pantalla completa
sólo se permite si se identifica una única fila activa elegible; si
falta o es ambigua, se muestra «Vista previa activa» y no se sintoniza
la fila resaltada. Esto no verifica la navegación en pantalla completa
ni acredita de forma independiente la protección por PIN.

Durante la carga de otra categoría se conserva la tarjeta de la vista
previa pública que sigue activa. La lista indica «Cargando canales»
sin mostrar filas ni acciones de la categoría anterior; OK en la
vista previa no actúa mientras la carga está pendiente. Esta prueba
local cubrió 17 controles, sin cambiar los casos de vista protegida,
sin dueño o pantalla completa.

Si la categoría consultada responde vacía o con error, se conserva la
vista previa pública cuando coincide con el dueño activo y se ocultan
las acciones anteriores. En error, OK reintenta esa misma categoría,
sin pedir una nueva sintonización. Se verificaron 22 controles dirigidos
y 29 de regresión de casos relacionados, sin ejecución física.

En ese mismo estado vacío o fallido, Atrás abre Categorías con el
foco en la selección activa. Las flechas permiten cambiar el resaltado,
sin sintonizar, y otro Atrás vuelve a la barra lateral. La prueba
reprodujo tres fallas en RED; GREEN verificó 25 controles y 29 de
regresión de casos relacionados, sin ejecución física.

La prueba local distingue foco, selección y solicitud con datos
sintéticos. En una prueba física autorizada, registra por separado
la acción, el cambio de tarjeta y la reproducción observada, sin
identificar el canal ni incluir imágenes. Una discrepancia en el
nombre mostrado no prueba que haya cambiado la señal. No se acredita
un nuevo resultado físico.

Al delegar Vivo al reproductor nativo sólo se descarta una ruta
alternativa si coinciden su URL y los valores de sus encabezados.
Se verificaron 12 controles dirigidos y 14 relacionados, con datos
sintéticos.

Diagnóstico si el VOD no presenta imagen
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

La etiqueta H.264 identifica el códec declarado o detectado, no
confirma el contenedor, una respuesta útil del origen ni imagen
decodificada. Registra si la etiqueta aparece en la ficha o al abrir
el reproductor. Anota por separado el indicador del detalle y el
indicador del reproductor; son etapas distintas.

``VOD-005`` indica que la aplicación no abrió un formato compatible,
no que haya medido HEVC ni que el proveedor ofrezca una versión H.264.
Una selección vacía, una intención de reproducir y un error numérico
del nodo Video son tres observaciones distintas. No atribuyas el
problema a decodificación sin la evidencia correspondiente.

Para una ejecución física que Dirección autorice, identifica la
versión instalada y usa un caso anónimo de película y otro de
episodio. Anota el primer mensaje, el tiempo aproximado, si hubo
imagen o audio y si la app se quedó en el reproductor o volvió al
catálogo. Si está disponible el monitor nativo, conserva únicamente
las señales depuradas de formato, intento de salida y código
numérico de Video. Omite consola sin filtrar, URL, encabezados,
cuentas e identificadores de títulos. No reinstales sólo para recoger
este diagnóstico.

Si una sonda alternativa del intento vigente responde que el recurso
no es un medio, ese resultado no reemplaza una clasificación previa
de error de formato del decodificador. Un rechazo de acceso sigue
siendo terminal. El cambio se limita a la alternativa del intento
vigente y conserva sus límites. Se verificaron 12 controles dirigidos
y 120 de regresión local.

Al cambiar la calidad, si la variante nueva no aporta evidencia, se
retiran las observaciones de códec, contenedor y audio de la variante
anterior. Se verificaron 44 controles locales; los datos retirados
no se atribuyen a la variante nueva.

Si no se puede crear la tarea de Portal, la preparación termina con
el estado ``transport_error`` sin enviar ninguna solicitud. Se verificaron
cuatro controles dirigidos y 41 de regresión relacionados.

Si el índice o la URL del aviso SRT VOD ya no coincide con la
selección vigente, se descarta sin efectos. Se verificaron siete
controles dirigidos y 64 de regresión local. En Portal, una respuesta
de aplicación malformada no provoca renovación ni consume su
intervalo de espera; se verificaron diez controles dirigidos y
siete relacionados. Estas pruebas usan datos sintéticos y no
acreditan ejecución física ni una renovación real.

Si el proxy Vivo vigente ya muestra un error, un aviso de preparación
encolado no inicia otra entrega: el callback de error conserva esa
responsabilidad y actúa una sola vez (13 controles dirigidos y 26
relacionados). Play, OK en el menú y el callback de transporte comparten
la política de pausa del dueño vigente: no envían comandos a intentos
retirados o terminados y permiten reanudar desde pausa (7 y 40).
Catálogo conserva los 56 resultados antes y después de mover
``VodPageValidationError`` al módulo de datos de página; el reintento
sigue dirigido a la página válida exacta. No se usó un proveedor real.

En Bridge, los avisos de sesión encolados comprueban al ejecutarse
que la época siga vigente, y «Transmitiendo» también coteja el SID:
el reemplazo o STOP no muestran avisos obsoletos (8 controles de
enlace y cola; 4 de dueño ante fallas, 21 de interfaz y 8 de plazo,
todos en Linux, sin ejecución nativa Windows).

La extracción de ``NativeAudioLanguageRank`` conservó 138 controles
con resultados idénticos byte por byte; las escrituras siguen en el
dueño existente. Catálogo reutiliza la admisión de capítulos y la
imagen de respaldo de la serie para la ficha inicial y por temporada:
44 resultados idénticos antes y después y 16 controles de propiedad.
La fila de un episodio y la ficha resuelven sus alias de título con
la misma regla; pasaron ocho controles dirigidos y 27 relacionados.

Un código de respuesta Portal vacío o con sólo espacios no activa
renovación ni consume el intervalo de espera: 12 controles dirigidos
y 29 de regresión. Bridge deja de esperar al productor si observa que
salió antes de tener HLS listo, sin depender del aviso encolado. Una
salida limpia con HLS ya listo conserva su comportamiento: 14 controles
C# 5 en Linux; el arnés net48 compiló y no se ejecutó.

ManifestProxy conserva los encabezados explícitos de la ruta
alterna; un mapa vacío es válido y no hereda los de la primaria
(cinco controles). Durante el arranque VOD, retroceder desde la
posición cero no escribe en Video.seek ni cancela la reanudación
programada (12 controles dirigidos y 72 relacionados). Estas
comprobaciones no acreditan ejecución física.

Una discrepancia entre dos idiomas conocidos impide asignar por
posición una pista de idioma desconocido, sin perder el reconocimiento
de alias equivalentes (23 controles dirigidos y 138 de regresión).
Al retroceder durante la recuperación VOD, el avance desde el punto
anterior no cancela el temporizador: se verifica primero el aterrizaje
y después el avance (18 y 87). En Vivo, una lista inicial compuesta
sólo por segmentos EXT-X-GAP no se admite; puede elegirse una alternativa,
sin descartar una lista mixta con segmentos reproducibles (8 y 94).
Los controles fueron locales, sin proveedor ni dispositivo físico.

La ficha de un episodio muestra «Sinopsis de la serie» sólo si
hereda ese texto. La sinopsis propia tiene prioridad y no recibe la
etiqueta (11 controles dirigidos y 33 de regresión). En audio,
un identificador numérico en ``currentTrack`` se normaliza con la
misma regla que el inventario (10 y 161); esto no identifica el
tipo que entrega un Roku físico.

Si el origen Vivo principal cambia después de la primera ventana a
una lista con EXT-X-MAP o a un máster, el proxy conserva la última
ventana y señala que puede ser necesaria la recuperación nativa,
sin publicar un error inmediato. Una alternativa reproducible
retira esa señal (44 y 131). Durante la conexión a Portal, si no
se pudo programar otro intento, ya no se muestra actividad; se
conserva el diagnóstico sin cambiar la política de reintentos
(9 y 35). Son controles locales sin dispositivo ni proveedor real.

Al iniciar VOD, un aviso de retroceso encolado sólo actúa si el
origen real sigue correspondiendo (13 controles dirigidos y 87
relacionados).

La decisión de progreso de la página se extrajo como cálculo puro.
Se conservaron 59 resultados idénticos antes y después y pasaron
169 controles relacionados. No acredita navegación física.

Un aviso de posición de un reproductor retirado no registra
progreso de reanudación para otro título o serie. Se verificaron
17 controles dirigidos y 77 relacionados. La prueba integral de
menú quedó fuera de ese resultado: ya fallaba en la base sin cambios.

Matriz sintética para discriminar VOD
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

Sólo para un despacho físico autorizado y un corte identificado.
Registra tiempos desde la selección hasta fin de preparación, entrega
a Video, primer cuadro y primer audio, cuando se observen.

En una revisión con la nueva marca, el monitor registra ``play_intent``
antes del traspaso y ``vod_handoff`` cuando el código de VOD ya asignó
la fuente a ``Video`` y solicitó ``play``. La segunda señal no confirma
descarga, decodificación ni primer cuadro. ``vod_player_event`` se
registra por separado. No se infiere que dos señales correspondan al
mismo intento sólo por su proximidad. El silencio del monitor, por sí
solo, no significa que faltó una fuente; versiones previas no incluyen
la marca y una captura parcial puede perderla. La marca no contiene
URL, identificadores, títulos ni credenciales.

La captura descarta respuestas ECP recibidas después de su corte, igual
que excluye de la cronología las líneas de consola que llegan fuera de
la ventana. Un avance entre consultas no demuestra continuidad entre
dos títulos ni reproducción física. En el producto, una alternativa
VOD borra el error anterior sólo cuando consigue un temporizador con
observador válido; si no hay alternativa o no se pudo programar,
conserva el error del intento terminal para el diagnóstico.

El control de posición no envía un salto a un nodo Video en estado
de error, detención o fin, aunque conserve su contenido. El salto
durante pausa sigue disponible. Se verificaron 13 controles dirigidos
y 28 de regresión con el reproductor simulado.

En la entrada VOD por URL explícita, un aviso con un valor distinto de
la URL vigente o posterior al borrado de ese campo no puede reemplazar
la fuente ni avanzar la generación. Esta guarda de valor no identifica
dos avisos con una URL idéntica. Para separar las ventanas del monitor,
se conserva el orden de recepción incluso si dos observaciones caen
en el mismo milisegundo; el JSON sigue expresando milisegundos enteros.
Esto no vincula por sí solo una muestra ECP con un título.

.. list-table::
   :header-rows: 1

   * - Caso
     - Condición sintética
     - Qué distingue
   * - S01: control compatible
     - H.264/AAC conocido, con respuesta y medios completos.
     - La fuente llega a Video; imagen y audio confirman por separado.
   * - S02: se agota la preparación
     - Respuestas de preparación lentas o incompletas, sin entregar
       una fuente reproducible a Video.
     - El plazo termina antes de la entrega. No es espera del
       decodificador ni incompatibilidad del códec.
   * - S03: espera después de la entrega
     - Formato compatible entregado a Video, pero el medio necesario
       para iniciar imagen no llega a tiempo.
     - Hay entrega sin primer cuadro. Distingue buffering, espera y
       error numérico, sin atribuir ausencia de bytes al decodificador.
   * - S04: incompatibilidad explícita
     - Variante que el perfil probado rechaza; alternativa compatible
       si el despacho incluye probar recuperación.
     - Registra rechazo explícito o elección de la alternativa.
       Una pantalla negra o un timeout no prueban incompatibilidad.

Antes de considerar exitoso el arranque VOD, verifica un cuadro, audio
cuando corresponda y avance sostenido. Anota el código VOD-002 y el
texto que distingue resolución de fuente e inicio de video; un aviso
playing a 0:00 no acredita reproducción. Si el caso usa reanudación,
registra el salto esperado y dos posiciones posteriores del mismo
intento: llegar a la posición del salto no cuenta como avance por sí solo.

Para aislar la recuperación antes de la primera imagen, prueba con dos
variantes nativas previamente autorizadas: la primera abre la sesión
pero queda sin avance; la segunda entrega medios completos. Distingue
un cambio automático de una pulsación de Reintentar. Con una sola
variante, confirma un error recuperable y salida del indicador. Ante
rechazo explícito de acceso no corresponde intentar otra variante.
Al cotejar dos capturas no atribuyas a la segunda fuente los avisos de
la primera; conserva el orden y, cuando se disponga, el contador de
intento, nunca las URL o las credenciales.

La propuesta de preparación Portal es 72 segundos, superior a seis
solicitudes de hasta 11 segundos. Los 6 segundos de preparación TS
son otro límite, no el plazo Portal ni el tiempo a imagen. Coteja
ambos en la revisión autorizada; no los declares medidos en Roku.

Conserva sólo revisión, ID sintético, etapa, tiempos, estado y código
numérico si existe. Sin fotografías, títulos, URL, encabezados ni
credenciales. Hasta autorizar y ejecutar, el resultado es NOT_RUN.

Cobertura por capacidad, no por una sola codificación
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

H.264 con AAC estéreo queda como control positivo, no como condición
de entrada. La matriz registra por separado protocolo, contenedor,
video (códec, perfil y resolución), audio (códec y canales), modelo y
firmware. Consulta las `especificaciones de Roku
<https://developer.roku.com/dev/docs/media>`_ y la capacidad que reporta
el dispositivo en `ifDeviceInfo
<https://developer.roku.com/dev/docs/ifdeviceinfo>`_. La sonda no
sustituye el primer cuadro ni la salida audible.

.. list-table::
   :header-rows: 1

   * - Familia de casos
     - Comparación dirigida
   * - Live y VOD en HLS
     - Probar TS y fMP4. En una lista mixta AVC/HEVC, verificar que la
       selección conserve el grupo de audio de la variante elegida.
   * - VOD progresivo
     - Probar MP4 y MKV con códecs identificados por separado. Seleccionar
       el contenedor no acredita que el equipo pueda decodificar su contenido.
   * - HEVC y AV1
     - Probar HEVC Main y Main10 en el equipo que lo admita. Probar AV1
       en DASH donde se declare compatible. En un equipo que rechace el
       perfil, probar la elección de una alternativa nativa autorizada.
   * - Audio y subtítulos
     - Aislar AAC, AC-3 y E-AC-3 según capacidad del equipo y salida;
       verificar pista seleccionada, audio audible y subtítulos por separado.
   * - Sin alternativa nativa
     - Con Bridge apagado, explicar la incompatibilidad o la falta de
       evidencia. Probar conversión sólo en un despacho separado, con
       Bridge configurado y un ejecutable Windows cualificado.

En el Roku Express de referencia sólo consta el rechazo del perfil HEVC
probado; no se extrapola a todos los perfiles ni a otros modelos. Cuando
el origen no ofrece alternativa y el equipo no puede decodificar la
fuente, una app no agrega por sí sola ese decodificador. Bridge es opcional
y la conversión tiene alcance acotado: la salida de la receta actual es
HLS/TS con H.264 y AAC estéreo. No se anuncia como disponible sin una
ruta Windows verificada.

Selección declarada y verificación del decodificador
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

Para una variante independiente anunciada como AVC a 1920×1080,
comprueba URI, dimensiones declaradas y grupo de audio correspondiente.
Seleccionarla no demuestra que se haya reproducido a esa resolución.
Para el Express 3930 conocido, el control rechaza opciones AVC o HEVC
con altura declarada superior a 1080; no clasifica las de metadatos
desconocidos ni sustituye la selección adaptativa nativa de un máster
HLS opaco con variantes mixtas. No deduzcas AVC, HEVC ni resolución
efectiva sólo del máster.

En un despacho físico autorizado, separa la selección declarada del
primer cuadro, audio audible y avance efectivo. Para acreditar 1080p
real, identifica la representación activa mediante evidencia del flujo,
o usa una fixture con una sola variante conocida y verifica su
identidad. Una etiqueta de ficha no basta.

Bridge se verifica por separado y sólo en Windows autorizado. Los seis
controles con dobles distinguen QSV y NVENC reportados de una oferta sólo
AMF, que selecciona libx264. El arnés net48 compiló, pero no se ejecutó.
Estos resultados no prueban disponibilidad de GPU, uso físico de
codificador ni reproducción Roku. Para un pase Windows posterior,
conserva elección de software o hardware, resultado de la prueba del
encoder, fallback si ocurre y códec/contenedor de la salida sintética.
No mezcles este resultado con la aceptación del ZIP Roku.


Para la disponibilidad inicial de Bridge comprueba la lista y el
primer segmento. Un tamaño distinto de cero no es suficiente: Bridge
debe poder abrir el archivo en modo compartido y leer al menos un byte.
Si el archivo no se puede leer temporalmente, el inicio sigue pendiente
según el sondeo y plazo existentes. Esta comprobación no valida el
contenido del segmento ni acredita decodificación o comportamiento NTFS.


Un primer segmento TS de hasta 2048 bytes puede admitirse únicamente
si la lista está cerrada, el segmento se puede leer y sus paquetes
cumplen la alineación y sincronía TS. Con una lista abierta se
mantiene el umbral anterior. El control incluyó un segmento sintético
de 1504 bytes generado por FFmpeg. No acredita una sesión Windows:
su ejecución nativa permanece NOT_RUN.

La lectura HLS de Bridge comprueba además que el productor pertenezca
a la sesión activa. Rechaza una salida no cero observada y admite al
productor que sigue en ejecución o al que terminó correctamente al
completar una salida finita. Se verificaron diez controles locales;
no se acredita ejecución Windows ni reproducción Roku.

Bridge asocia cada ruta con sus encabezados por el índice de entrada
antes de omitir las URL vacías. Las rutas duplicadas conservan sus
encabezados propios; si falta un mapa útil, se usan los encabezados
comunes sin mezclar mapas. Pasaron seis controles C# 5 en Linux
con sondeo y lanzamiento simulados, sin red, FFmpeg ni Windows.

Si falta un archivo HLS, Bridge espera como máximo cuatro segundos
medidos por reloj monotónico. Tras el plazo devuelve 404 si el archivo
sigue ausente. Cada espera comprueba el dueño y el productor activo;
un retroceso del reloj civil no extiende el plazo. Pasaron 32 controles
C# 5 en Linux; el arnés net48 sólo compiló.

Si falla la apertura del listener o el inicio de su trabajador,
Bridge libera su propio candidato. STOP desvincula el listener
antes de cerrar el socket. Se verificaron 13 controles C# 5 y nueve
en loopback; el arnés net48 compiló, pero no se ejecutó.

La extracción de la política de dueño y plazo de Bridge conservó
diez resultados byte por byte y ocho controles D02 en el arnés local.
No acredita ejecución nativa.

La salida por software se probó con video sintético: 1080p60 se redujo
a 30 fps con AVC High 4.1 y AAC estéreo. Las cadencias 29.97, 25
y 23.976 se conservaron en los casos probados. Se cotejaron las
duraciones y el desfase inicial de audio y video. Esto no acredita
el comportamiento de todos los flujos de cadencia variable, de QSV
o NVENC ni la ejecución del producto en Windows.

El campo ``errorInfo.category`` del `nodo Video
<https://developer.roku.com/dev/docs/video>`_ separa HTTP o DRM de los
errores de formato. Un rechazo HTTP o de licencia no activa la ruta de
conversión por palabras coincidentes. No se prueba contenido restringido
ni se altera su autorización.

Observación física acotada de LAB-0004
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

En LAB-0004, revisión ``66786217``, Dirección observó imagen y avance
visibles en una película y confirmó por testimonio que escuchó audio
en el televisor. Se vio texto de subtítulos en algunas capturas;
no se verificó la sincronización. Tampoco se verificaron la pista,
el idioma audible, el estado de Bridge ni la reproducción de un
episodio.

La observación se limita a esa película y a esa revisión. Los controles
con dobles o con un servidor externo de loopback verifican sus propias
condiciones técnicas, no el sonido audible en el televisor.

Retorno manual
~~~~~~~~~~~~~~

Detén la prueba ante pérdida de acceso, fallo de instalación u otro umbral
de interrupción acordado. Conserva primero el resultado y el estado
observado. Si Dirección autorizó el retorno, verifica nuevamente la
huella del ZIP de referencia y cárgalo manualmente por Development
Application Installer, sin OTA. Registra inicio y reapertura, y documenta
si el estado previo no se recuperó. No borres datos o sesiones para
forzar la restauración. El retorno restablece una referencia controlada;
no borra resultados ni convierte esa referencia en un producto aprobado.

Cualificación física de arranque embebido
-----------------------------------------

LAB-0007 es el siguiente objetivo de cualificación física del arranque
de Modelo B. No se traslada aceptación de LAB-0005 ni de LAB-0006.
En LAB-0006 se observó la carga de la biblioteca y la creación de
``LibraryRoot``, pero ``ActivateLibraryUi`` no confirmó un valor
booleano y se reportó ``BOOT-006``. Estos hechos no acreditan la
activación ni la aparición de la interfaz. La prueba física de
LAB-0007 queda ``NOT_RUN`` hasta contar con evidencia propia.
Esta matriz complementa, no sustituye, las compuertas de construcción e
instalación anteriores y el contrato de
:doc:`/architecture/roku-task-domains`. Sólo se ejecuta tras admitir la
revisión y el perfil exactos, construir bajo las adjudicaciones interna
y exterior, verificar la huella del anfitrión y de la biblioteca incluida
y recibir autorización expresa para instalar. Conserva LAB-0004 como
referencia de retorno manual, previa verificación de su huella y
autorización del retorno. No modifiques su expediente ni atribuyas
aceptación de LAB-0007 a ese antecedente. Cualquier variante negativa
instalable requiere también su propia admisión; no alterar el ZIP
autorizado. Si no existe esa variante, el caso físico queda ``NOT_RUN``.

#. **Control positivo.** Instalar solamente el anfitrión autorizado.
   Usar manualmente Development Application Installer por la LAN,
   sin OTA. Cerrar el canal tras la instalación y, antes de iniciar la
   observación, bloquear Internet para el Roku sin interrumpir la LAN
   necesaria para la consola. Mantener Bridge apagado y registrar
   ambas condiciones. Reiniciar el Roku, abrir el canal desde Home y
   registrar si la biblioteca embebida llega a
   ``ready``, si se crea y activa exactamente un ``LibraryRoot`` y si
   aparece la vista inicial. En el corte ``74f6e75c``, el anfitrión
   observa el estado de activación publicado por la biblioteca mediante
   campos SceneGraph, no por el retorno de ``ActivateLibraryUi``;
   además arma el plazo del cargador antes de asignar el URI.
   Registrar esos hechos por separado:
   ``ready`` por sí solo no acredita creación, activación ni interfaz.
   Después vuelve a Home y reabre el canal sin reinstalar, con la
   misma condición de red. Registra por separado el arranque frío y
   la reapertura, cualquier aviso local y la presencia de una ruta
   alternativa plana o remota. No des por observado un evento que
   la consola u otra evidencia no permitan distinguir.
#. **Controles negativos.** Con variantes admitidas por separado,
   verificar ausencia del recurso embebido y versión incompatible.
   En cada caso registrar el aviso local, ausencia de activación y
   ausencia de retorno a la escena plana o a una descarga alterna.
   Si el rechazo ocurre antes de que Roku inicie el canal, reportarlo
   como rechazo de instalación, no como aviso observado en pantalla.
   Distinguir rechazo de activación (``BOOT-006``), vencimiento del
   plazo de activación (``BOOT-007``) y error de configuración
   (``BOOT-008``). No atribuir el diagnóstico histórico de LAB-0006
   a la nueva implementación. El arranque anterior sólo sirve de
   caracterización independiente.
#. **Evidencia.** Por caso, conservar revisión, perfil, huellas, modelo,
   versión y compilación de Roku OS, condiciones de red y Bridge,
   estados, conteo de creación/activación y tiempo transcurrido.
   Según la copia de Library ``dev-doc-v2.0``,
   ``docs/REFERENCES/scenegraph/control-nodes/componentlibrary.md``,
   desde Roku OS 9.4 los mensajes de compilación de bibliotecas del
   canal cargado manualmente aparecen en la consola de desarrollo
   local 8085. Guardar sólo el extracto depurado, sin URLs, tokens,
   credenciales, contenido ni identificadores privados. Una consola
   silenciosa no se interpreta como aprobación.

La referencia Playlet 0.48.11 usa un URI ``pkg:/lib/...`` en
``playlet-app/src/manifest``; su composición se revisa en
``playlet-app/src/components/BootstrapScene/BootstrapScene.bs``
y en la escena principal de ``playlet-lib/src/components/``.
XPR conserva la carga local y verifica por separado la activación
confirmada por la biblioteca; no adopta las alternativas remotas ni
el registro de URLs. Esta matriz verifica únicamente que el arranque
no necesita Internet ni Bridge. Autenticación Portal, catálogo y
reproducción en vivo o VOD con un proveedor son casos separados, con
conectividad y autorización propias. Están fuera de este resultado aun
si el arranque sin Internet se verifica.

Seguimiento de observaciones de LAB-0009
---------------------------------------

El catálogo fue accesible. Vivo mostró 1034 elementos y una región
de reproducción vacía antes de sintonizar; esto no confirma una falla
de sintonización. Se observó un marcador superpuesto al encabezado y
una insignia HEVC incompatible seguida del reintento genérico
``VOD-005``. Dirección reportó que seleccionar inglés conservó el
audio original, que los subtítulos no aparecieron y que Ajustes
estaba incompleto. No se cuenta con observación visual de Ajustes.

Matriz de seguimiento priorizada
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

* **P0 · Live Engineering.** Separar carga, selección y sintonización
  explícita. Verificar en frío con Bridge apagado que una selección no
  confirmada no se confunda con un error y que, al confirmar un canal
  autorizado, se observe inicio de imagen, audio y avance o un error
  específico con fin de carga.
* **P0 · Detalle y Media Engineering.** Reproducir HEVC incompatible
  sin alternativa y con alternativa compatible. Distinguir ese caso
  del transporte, mostrar aviso específico y no ofrecer un reintento
  genérico ``VOD-005`` para la incompatibilidad confirmada.
* **P0 · Audio Engineering.** Cambiar del audio original a inglés y
  regresar. Comparar la pista solicitada con la informada por el
  reproductor y el sonido audible confirmado; verificar que no se
  muestre una pista como activa si el cambio no se aplicó.
* **P0 · Subtítulos Engineering.** Probar una pista disponible en una
  escena con intervalos conocidos. Confirmar texto visible y
  sincronía, apagado y recuperación tras cambio de fuente; no
  acreditar visibilidad por la sola presencia de una pista.
* **P1 · Detalle y SceneGraph Engineering.** Reproducir el marcador
  en carga y al resolver el contenido; verificar que no cubra el
  encabezado ni bloquee navegación, foco o cancelación.
* **P1 · Settings Engineering.** Inventariar las opciones y estados
  observables contra el alcance vigente, reproducir cuáles faltan y
  comprobar acceso, foco y persistencia aplicable. El reporte por
  sí solo aún no identifica opciones defectuosas.
* **Quality Engineering.** Reproducir las fallas con controles sobre
  código productivo; registrar aparte dobles, integración y Roku
  físico. Para cada caso conservar revisión, condiciones depuradas,
  resultado y evidencia observable. Los criterios de corrección
  anteriores siguen pendientes de comprobación y aceptación; no se
  acredita construcción ni se requiere publicar evidencia privada.

Seguimiento físico de LAB-0009
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Esta observación corresponde a LAB-0009, no a LAB-0008 ni a las
pruebas de corrección sobre fuentes. El equipo observado fue un Roku
3900RW con Roku OS 16.0.4, no el 3930 referido en pruebas anteriores.
La interfaz mostró 720p; ese dato no determina la capacidad máxima
de decodificación del equipo. Se mostró un aviso de H.265 no
compatible y el intento VOD quedó bloqueado; el aviso no demuestra
que todas las fuentes disponibles sean incompatibles.

* **Media y Detalle (P0):** confirmar la variante seleccionada, su
  compatibilidad real y si el proveedor autorizado ofrece una
  alternativa reproducible. Separar incompatibilidad de transporte.
* **Audio (P0):** el OSD presentó filas de audio como opciones de
  calidad y mostró español e inglés. Dirección reportó que no
  escuchó un cambio. Verificar nombres de pista, selección efectiva
  y sonido audible; el idioma mostrado no acredita el recibido.
* **Subtítulos y SceneGraph (P0):** el OSD mostró cuadros en lugar de
  caracteres, incluso en la opción de subtítulos. Dirección reportó
  que no aparecieron subtítulos. Verificar glifos del menú y, por
  separado, texto sincronizado de una pista conocida y disponible.
* **Calidad:** mantener por separado los resultados físicos de cada
  laboratorio, testimonios y pruebas sobre fuentes. No trasladar
  aceptación a otro corte ni marcar estas correcciones como aceptadas
  sin evidencia específica.

Selección efectiva de subtítulos nativos
---------------------------------------

Con brs verificado, ejecuta
``sh tests/roku/verify_caption_selection.sh /ruta/absoluta/brs``
sobre las fuentes productivas. El fixture distingue una pista solicitada
de ``currentSubtitleTrack``, descarta identidades duplicadas y revalida
la pista vigente antes de aplicar la selección. El doble conserva la
posición anterior; no valida que los subtítulos sean visibles en Roku.

El RED detectó tres expectativas incumplidas. El GREEN terminó con 15
controles dirigidos y 362 regresiones de reproducción en el árbol
transitorio de caracterización. El Modelo B y LAB-0009 no se modificaron;
la cualificación física requiere un corte y autorización posteriores.

Selección y visibilidad de subtítulos
------------------------------------

Una prueba sobre fuentes puede comprobar qué pista solicita el
reproductor y cómo reacciona cuando no recibe confirmación. No
acredita que el dispositivo dibuje el texto ni que esté sincronizado.

Para verificarlo en Roku, usa un medio autorizado con una pista
conocida y un intervalo de referencia. Registra revisión exacta,
modelo y versión del sistema, pista solicitada, pista confirmada
y si el texto se vio en el intervalo previsto. Si el equipo no
confirma la selección o no aparece el texto, conserva ambos
estados por separado; no marques la selección como efectiva por
la sola presencia de la opción en el menú. No incluyas títulos,
URL ni credenciales en el informe.

LAB-0010: preparación de la campaña física
-----------------------------------------

Dirección conserva la adjudicación. Esta planificación toma como
referencia de fuentes ``66626460`` y excluye el frente experimental
de procesamiento multimedia. Build prepara sólo el cotejo preliminar
de receta, revisión exacta e inventarios Modelo B; no emite contrato
ni ZIP. Coordinación y Análisis registran criterios, recursos, riesgos,
alcance y resultado por caso; Calidad revisa de manera independiente.
Construcción, instalación y cualificación siguen ``NOT_RUN``.

Antes de ejecutar, acordar dispositivos HD y 4K, versión del sistema,
medios sintéticos o autorizados, casos repetibles y presupuesto nativo
de arranque, reanudación y cambio de pista. El presupuesto sigue sin
adjudicar: no trasladar a Roku los tiempos de host, dobles ni
emulación. Registrar detección de capacidades por dispositivo, sin
inferirlas de la resolución mostrada en Ajustes. Conservar SHA e
inventarios del paquete anfitrión y de la biblioteca sólo cuando
existan y se hayan adjudicado. Ejecutar únicamente después de obtener
las autorizaciones separadas correspondientes.

* **Roku y Media (P0):** arranque frío y reapertura de Modelo B;
  distinguir carga, activación y vista usable. Bridge apagado.
  Verificar imagen, audio y avance en Vivo tras sintonización y en
  película y episodio. Anotar contenedor, códecs, resolución y
  variante observados. Probar alternativa compatible y ausencia de
  alternativa para HEVC/4K; separar incompatibilidad de transporte.
* **Audio y Subtítulos (P0):** distinguir calidad de idioma. Cambiar
  audio, confirmar pista efectiva y oír el cambio; activar y apagar
  subtítulos, comprobar texto sincronizado y volver a comprobarlo
  tras una transición de fuente. La etiqueta no acredita sonido ni
  la lista de pistas acredita texto visible.
* **Video y SceneGraph (P0):** cambiar calidad conservando posición
  según el caso, verificar avance posterior, cancelar un intento y
  comprobar que un evento previo no modifica el actual. Validar
  foco al abrir y cerrar menús, glifos, guía Vivo sin resintonización
  involuntaria y ausencia de carga indefinida.
* **Calidad (P0):** anotar resultado, modelo, versión del sistema,
  condiciones de red y Bridge, tiempos y evidencia depurada por caso.
  Separar pruebas físicas HD/4K, dobles e integración. Un caso
  ejecutado sin evidencia suficiente queda en revisión; uno no
  ejecutado permanece ``NOT_RUN``.

LAB-0009 permanece como referencia de retorno, no como evidencia de
aceptación de LAB-0010. Si Dirección autoriza la reversión, verificar
primero la huella custodiada y usar el procedimiento manual anterior.
No modificar su expediente ni incorporar fotos, credenciales ni
datos del proveedor a Git.

.. _xpr-lab0010-physical-return:

LAB-0010: retorno físico parcial de Dirección
---------------------------------------------

Dirección reportó la instalación manual de LAB-0010, Modelo B 2.0.57,
corte productivo 828ee74687246b2a69266b4aae5c7f09410cec69,
en Roku Express 4K 3940MX, Roku OS 16.0.4 build 853. La fuente
de este registro es el testimonio de Dirección del 29 de diciembre de
2026, recibido después de los PR 17, 18 y 19; las capturas originales
son privadas y no se incorporan. No se reproducen ni se reconstruyen
archivos privados. El estado de la campaña en conjunto es PARTIAL,
sin aceptación funcional integral. Este retorno posterior no modifica
el expediente de construcción ni traslada resultados a otra revisión.

.. list-table:: Resultados físicos de LAB-0010
   :header-rows: 1
   :widths: 28 12 60

   * - Criterio
     - Estado
     - Alcance observado o límite
   * - Instalación manual
     - PASS
     - Dirección confirmó la instalación de este laboratorio.
   * - Inicio del Modelo B
     - PASS
     - El canal inicia y permite acceder a sus vistas. No consta ensayo
       frío sin Internet, estado de Bridge ni cronología de LibraryRoot.
   * - Acceso al catálogo
     - PASS
     - Acceso observado; no acredita completitud, Recomendados ni paginación.
   * - Acceso a fichas
     - PASS
     - Acceso observado; no acredita portadas o exactitud de metadatos.
   * - Acceso al reproductor
     - PASS
     - Acceso observado; no equivale a reproducción efectiva.
   * - Arranque VOD
     - FAIL
     - VOD-002 por agotamiento del tiempo de carga. Se desconoce
       causa, variante, contenedor, avance previo y respuesta del CDN.
   * - Reproducción de VOD integral
     - PARTIAL
     - Se llegó al reproductor y se observó al menos un fallo de
       arranque; no se acredita imagen, audio o avance de una fuente.
   * - Descubrimiento SRT
     - PASS
     - Aparecen opciones SRT; no hay confirmación de carga ni renderizado.
   * - Identificación individual SRT
     - FAIL
     - Dos opciones Español (SRT) sin diferenciación suficiente.
   * - Activación y visibilidad SRT
     - FAIL
     - Las pistas disponibles no se activan ni se visualizan correctamente;
       causa, descarga HTTP y sincronización no quedaron determinadas.
   * - Exactitud de calidad anunciada y disponible
     - FAIL
     - Inconsistencia entre resoluciones de ficha y reproductor.
   * - Estado de capacidad en Ajustes
     - FAIL
     - En el dispositivo 4K la página informa 1080p sin distinguir
       capacidad máxima, salida, interfaz y fuente. La salida real
       y capacidad efectiva de decodificación no quedan demostradas.
   * - Recomendados
     - FAIL
     - Error de carga observado; sin diagnóstico de red, Portal o CDN.
   * - Portadas y arte de episodios
     - FAIL
     - Portadas faltantes y arte de serie/reproductor ausente en fichas.
   * - Distribución y legibilidad visual
     - FAIL
     - Superposición, truncamiento, espacios y tipografía/iconos
       inconsistentes; no hay calificación por todas las resoluciones.
   * - Ordenamiento y localización
     - FAIL
     - Temporadas sin orden claro, géneros/metadatos sin localizar,
       identificadores técnicos como aac_adts expuestos.
   * - Menús de pistas, HEVC y carga
     - FAIL
     - Opciones ambiguas e indicadores de compatibilidad y carga
       inconsistentes; no demuestra incompatibilidad HEVC.
   * - Ajustes integral
     - PARTIAL
     - La página está disponible, sin materializar todas las opciones
       previstas. Persistencia y aplicación efectiva no verificadas.
   * - Cambio de idioma de audio
     - NOT_RUN
     - El antecedente de mezcla de idiomas y resoluciones no acredita
       ejecución ni cambio audible en esta campaña.
   * - AVC/HEVC, HDR, 4K, FPS y contenedores
     - NOT_RUN
     - Sin identificación de fuente efectiva ni observación por formato.
   * - Vivo, cancelación, recuperación, posición
     - NOT_RUN
     - Sin casos y resultados físicos individualizados.
   * - WebVTT, pistas embebidas, sincronización, retorno
     - NOT_RUN
     - No informado en el retorno.
   * - Autonomía sin Bridge y otros dispositivos
     - NOT_RUN
     - No se informó condición de Bridge ni resultados en Roku HD.
   * - Publicación estable
     - NOT_RUN
     - No autorizada por este resultado.

El PR 18 en 13f1514c contiene cambios posteriores al corte productivo
de LAB-0010: 3a46a7a3 había corregido límites temporales SRT antes
del corte; c4f651ff distingue pista nativa y modo de captions en el
menú, pero no prueba que se cargue una pista SRT o se renderice.
843c2fbe aplica el límite de resolución de los Express 3900/3930,
no el de 3940MX. Las correcciones de búsqueda/observadores
ace4a218 y 1acec69f no explican por sí mismas el error de Recomendados.
420e92af y f2cf856c protegen ownership de overlays y arranque del
host; no corrigen portadas, distribución visual ni preferencias.
Los ensayos dirigidos y las regresiones correspondientes se
registran en el backlog modular. La evidencia física de las fuentes
posteriores permanece NOT_RUN: no se reinstaló ni se actualizó el
LAB-0010 para probarlas.

.. _xpr-lab0011-physical-matrix:

LAB-0011: matriz de cualificación propuesta
-----------------------------------------

Preparar una nueva campaña de Modelo B sobre el corte productivo
integrado y admitido. La construcción, el ZIP y su SHA sólo se registran
después de comprobar la receta y el inventario exactos de cada fase;
este documento no los concede ni modifica los anteriores. El estado
inicial de cada caso es NOT_RUN en ambos dispositivos. No se suman
cohortes de pruebas de host, dobles, QEMU y Roku físico. Las pruebas
deben incluir medios sintéticos o fuentes autorizadas sin credenciales,
URL, nombres de contenido, fotos ni capturas en el expediente público.

.. list-table:: Casos de la siguiente campaña
   :header-rows: 1
   :widths: 18 47 20 15

   * - Caso
     - Oráculo observable
     - Responsable operativo
     - HD / 4K
   * - MODEL-B
     - Instalar anfitrión con biblioteca incorporada; iniciar, ir a Home,
       reabrir y cerrar sin instalar por segunda vez; registrar etapas y
       ausencia de descarga obligatoria de biblioteca.
     - Roku App / Quality
     - NOT_RUN / NOT_RUN
   * - NATIVE-AVC
     - Imagen, audio y avance con variante AVC conocida, por MP4 y HLS;
       distinguir contenedor, fuente y formato realmente observado.
     - Video / Media
     - NOT_RUN / NOT_RUN
   * - NATIVE-HEVC
     - Elegir variante HEVC sólo cuando el equipo indique capacidades
       efectivas; registrar perfil, nivel, profundidad, resolución y FPS.
       Si falla, distinguir incompatibilidad de transporte.
     - Video / Media
     - NOT_RUN / NOT_RUN
   * - ALTERNATE
     - Ofrecer mejor alternativa nativa o menor resolución compatible,
       conservar diagnóstico cuando no exista; no exigir Bridge.
     - Media / Video
     - NOT_RUN / NOT_RUN
   * - VOD-002
     - Resolver fuente, conexión, carga, buffering y progreso por intento.
       Probar timeout y cancelación acotados, rechazo de callback tardío,
       recuperación y posición cuando corresponda.
     - Video / Network
     - NOT_RUN / NOT_RUN
   * - TRACK-AUDIO
     - Separar calidad de idioma; solicitar dos pistas de idiomas
       distintos, confirmar identidad efectiva y escuchar cada cambio.
       Conservar posición y preferencia.
     - Audio / Quality
     - NOT_RUN / NOT_RUN
   * - TRACK-QUALITY
     - Confirmar calidad efectiva al variar y mantener audio, subtítulos
       y posición; distinguir resoluciones ofertadas y observadas.
     - Media / Video
     - NOT_RUN / NOT_RUN
   * - TRACK-SRT
     - Dos pistas del mismo idioma identificables por identidad;
       verificar descarga/respuesta, parseo, selección solicitada,
       cargada, activa, visible y cambio efectivo. Activar/desactivar;
       rechazar evento de otra sesión.
     - Audio / Video
     - NOT_RUN / NOT_RUN
   * - TRACK-TIMING
     - SRT, WebVTT y pista embebida con texto conocido y cronología
       controlada; verificar presencia visible en intervalos, seek,
       tamaño, posición, caracteres, sincronía y cambio de fuente.
     - Video / SceneGraph
     - NOT_RUN / NOT_RUN
   * - DEVICE
     - Mostrar capacidad máxima, resolución de salida, interfaz y
       fuente por separado; informar dato desconocido como tal.
     - Architecture / Roku
     - NOT_RUN / NOT_RUN
   * - PREFERENCES
     - Aplicar y restaurar calidad, audio, subtítulos y formato; comprobar
       navegación, persistencia, privacidad, favoritos, historial y
       control parental; confirmar operación destructiva sin ejecutarla
       cuando no haya permiso.
     - SceneGraph / Quality
     - NOT_RUN / NOT_RUN
   * - CATALOG
     - Recomendados, búsqueda y paginación; sólo el dueño vigente
       cambia filas y foco. Recuperar errores temporales sin presentar
       datos inválidos ni repetir filas.
     - Portal / Catalog
     - NOT_RUN / NOT_RUN
   * - DETAIL
     - Revisar portadas y marcador, fallback de arte de episodio,
       sinopsis, orden de temporadas y episodios, géneros y etiquetas
       localizadas contra metadatos conocidos.
     - Catalog / SceneGraph
     - NOT_RUN / NOT_RUN
   * - VIEWPORT
     - Medir distribución en HD y Full HD: encabezados, contadores,
       tarjetas, fichas, controles, legibilidad, iconos y foco; verificar
       escalado en equipo 4K sin asumir interfaz 4K, conservar azul XPR.
     - SceneGraph / Quality
     - NOT_RUN / NOT_RUN
   * - LIVE
     - Sintonizar, observar imagen/sonido/avance y cambiar canal sólo
       por intención explícita; cancelar, recuperar foco y probar
       HLS después de discontinuidad.
     - Video / Network
     - NOT_RUN / NOT_RUN
   * - AUTONOMY
     - Iniciar y reproducir fuente conocida con Bridge apagado;
       cambiar red o recuperar conectividad y conservar estado válido.
       No depender de ejecución multimedia externa.
     - Roku / Quality
     - NOT_RUN / NOT_RUN

Clasificar PASS únicamente cuando se observe el oráculo completo,
FAIL cuando se constate su incumplimiento, PARTIAL cuando sólo parte
esté demostrada y NOT_RUN cuando no se haya ejecutado o informado
una prueba individualizada. Registrar modelo, revisión y versión
del ZIP, resultado por paso, entorno y tiempo; si falla, distinguir
primera capa observable y condición desconocida. No publicar evidencia
privada. Cualificación final y publicación estable siguen reservadas.

Extensión de oráculos UX para un futuro laboratorio
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

La siguiente extensión de la matriz conserva el resultado histórico de
cada laboratorio. LAB-0012 es inmutable: su ZIP privado y recibo se
vinculan únicamente a la fuente 2629b7a4 y herramientas 06d7791b.
No se le atribuyen las correcciones posteriores. El corte ce13b73c
sólo prepara criterios para el siguiente candidato; LAB-0013 no está
seleccionado, construido, admitido ni autorizado para instalar.
Antes de ejecutar, Calidad debe confirmar el nuevo SHA de fuente,
herramientas, admisiones y archivos Modelo B, y Dirección debe
autorizar instalación y eventual retorno por separado. No reutilizar
las huellas anteriores para validar otro ZIP.

.. list-table:: Casos adicionales de observación individual
   :header-rows: 1
   :widths: 16 44 30 10

   * - Criterio
     - Secuencia y oráculo
     - Registro mínimo
     - Estado
   * - UX-03/04, VIEWPORT
     - Reproducir un VOD compatible y observar avance; volver a ficha
       desde fullscreen. Observar una sola pausa efectiva, imagen
       retenida visible dentro de apertura 16:9 (sin poster en lugar
       del frame), fondo opaco fuera de ella y ausencia de OSD residual.
       Navegar con D-pad por acciones/ficha sin mover el Video ni
       emitir transporte. Volver explícitamente a fullscreen: recuperar
       foco, geometría y avance desde posición retenida; cerrar ficha
       sin audio oculto. Realizar en HD y FHD si el equipo permite
       ambos; medir recorte/z-order, zona segura y legibilidad. No
       clasificar como mini en movimiento una imagen pausada.
     - Modelo, OS, resolución de interfaz y salida separadas, posición
       observada antes/tras volver, control focal, frame visible,
       ausencia de audio oculto y continuidad. Si no hay HD o FHD
       disponible, ese caso queda NOT_RUN.
     - NOT_RUN
   * - UX-05, RES-01, SEC-01
     - Usar dos configuraciones técnicas autorizadas A/B con los mismos IDs
       de contenido/episodio y progreso diferencial. Guardar progreso,
       favorito y último canal en A; cambiar a configuración B sin login;
       repetir su mismo ID y verificar que no aparece dato, imagen o
       fila de A. Cambiar contexto técnico durante carga de catálogo y durante
       modal PIN; respuesta/confirmación retirada no debe actuar en B.
       Volver a A y comprobar su estado sin migrar legado ambiguo.
       Reabrir con la misma configuración sin ID de usuario verificable:
       progreso, favoritos e historial deben persistir sin login;
       renovar sesión técnica no cambia la identidad estable. Esta
       última regla requiere un nuevo oráculo dirigido y físico.
     - Alias A/B y C1 (no identidades reales), marcas de posición
       observadas, filtros/filas, modal retirado, instante relativo de
       cambio y resultado por acción. Si los contextos no comparten ID,
       dejar NOT_RUN el control de identidad coincidente.
     - NOT_RUN
   * - LIVE-01
     - En A y B confirmar canales distintos, cerrar y reabrir por
       separado. El último canal pertenece sólo a su contexto vigente;
       si el canal no es elegible, no sintonizar automáticamente.
       Cambiar contexto técnico durante la petición y observar que la
       respuesta retirada no sobrescribe el canal confirmado. No usar el nombre de
       tarjeta como prueba de sintonía: confirmar imagen/sonido/avance.
     - Alias de canal, contexto, selección/foco, propietario observado
       y avance previo/posterior; no copiar ID de proveedor ni URL.
     - NOT_RUN
   * - SET-01/02
     - En A, comprobar memoria de progreso/favoritos/último canal y
       cancelar el borrado explícito: sin cambios. Sólo con datos de
       prueba y autorización de borrado, confirmar la operación de A
       y volver a B: conservar sus registros. Regresar a A y comprobar
       únicamente lo que la acción anuncia que borra. Si existe
       legado, no migrarlo ni borrarlo; no sustituir esta prueba por
       una limpieza indiscriminada ni una restauración general.
     - Alias de contexto, campos observados antes y después,
       confirmación/cancelación, conservación de B y legado.
       Si no se autoriza borrar, la confirmación queda NOT_RUN.
     - NOT_RUN
   * - SER-02
     - Con episodios consecutivos y permitidos de una misma temporada,
       confirmar que con preferencia desactivada no aparece oferta
       automática al finalizar. Activarla, terminar episodio y probar
       Cancelar (foco inicial en Cancelar, sin nuevo intento). Repetir
       y aceptar explícitamente: destino exacto y una sola petición,
       progreso del anterior conservado. Cambiar contexto técnico o salir
       mientras se ofrece: no activar destino del dueño retirado.
       Último episodio o destino restringido: sin oferta ficticia.
       Seleccionar explícitamente modo temporizado: observar 10 s
       de cuenta regresiva y una transición sólo al expirar; repetir
       cancelando antes del plazo, cambiando el modo o retirando el
       dueño antes de expirar, sin nuevo intento. Comprobar que un
       temporizador retirado no activa el sucesor; repetir en modo
       manual y desactivado. No adjudicar por simulación la precisión
       temporal del equipo. En temporadas adyacentes ya cargadas,
       probar anterior en el primer episodio y siguiente en el último,
       con padre+hijo inequívocos: una sola transición al destino
       permitido exacto y progreso por temporada. Destino ambiguo,
       ausente o restringido no debe iniciar otro intento. Por separado,
       cuando se conoce la temporada adyacente aún no cargada, confirmar
       el destino y observar una única solicitud de detalle del dueño;
       al responder, comprobar identidad padre/hijo, orden y modo
       vigentes antes de iniciar. Cancelar durante la espera o sustituir
       contexto/título: retirar la petición; ningún aviso tardío inicia
       reproducción ni cambia progreso. Si el dato es inválido o no
       hay hijo permitido, no inventar un destino. Repetir con metadatos
       explícitos contradictorios o un capítulo restringido o ambiguo
       ubicado en el extremo original: no saltar ese límite. Ausencia
       de metadatos opcionales no implica conflicto. No atribuir el
       PASS sintético a respuesta real de proveedor ni a Roku.
     - Preferencia/modo antes/después de reabrir, opción focal, tiempo
       observado de expiración/cancelación, posición final, número de
       transiciones y destino por alias.
     - NOT_RUN
   * - SER-01, CAT-02
     - Recorrer temporadas horizontalmente: las flechas cambian foco,
       OK confirma una temporada y sólo entonces solicita sus filas.
       Volver a un resultado VOD validado por la mismo contexto técnico, columna
       y género dentro de 120 s; verificar contenido, foco y estado:
       elegir una tarjeta única, desplazar filas y regresar, comprobar
       identidad y offset dentro de la ventana. Con ID duplicado o
       ausente, foco inicial en la primera fila válida; nunca inferir
       identidad por posición anterior. No inferir ahorro sin observar
       la petición. Variar más de cuatro
       contextos o 128 filas y dejar expirar el lapso; la caché no debe
       sustituir una petición/reintento vigente ni cruzar contextos.
     - Alias de temporada y página, foco, número de solicitudes
       observado (sin URL), tiempo frío/caliente y expiración.
       Si no se puede observar tráfico autorizado, el acierto de
       caché o la reducción de solicitudes queda NOT_RUN.
     - NOT_RUN
   * - AUD-01/02, SUB-01/02
     - Con fuente de prueba multitrack y SRT conocido, alternar pistas
       de película y episodio. Distinguir inventario, selección
       solicitada, pista efectiva y audio realmente oído (idioma
       reconocible mediante contenido de prueba). Seleccionar SRT,
       observar glifos visibles (incluidos acentos), contraste y zona
       segura, cambio de tamaño y sincronía de cue con posición real.
       Seek adelante/atrás, cambio de origen y desactivación: texto
       retirado desaparece; reloj desconocido no muestra cue de cero.
       Si el equipo no permite confirmar pista efectiva, no inferirla
       por etiqueta ni por silencio.
     - Alias de pista/cue sin transcripción del contenido, tiempo
       observado, configuración de subtítulos, audio oído, glifo,
       concordancia temporal y estado tras seek.
     - NOT_RUN

XPR no exige login ni registro ni cuentas propias. A/B son
configuraciones técnicas autorizadas, no cuentas humanas.
El caso previo al cambio de contexto debe emplear registros de prueba,
no datos de un contexto ajeno ni credenciales divulgadas. No provocar
fallos mediante acceso a redes o servicios no autorizados. Si el
equipo pierde acceso, la aplicación se cierra, aparece contenido de
otro contexto o no puede confirmarse la integridad del candidato,
detener el recorrido afectado y preservar el hallazgo. No forzar
reintentos ni reinstalaciones para convertir una prueba fallida en
PASS; registrar cada intento con resultado y alcance.

Para cada ejecución conservar el SHA del ZIP autorizado, fuente y
fecha, perfil de dispositivo (modelo/OS/resolución), caso y pasos,
resultado PASS/FAIL/PARTIAL/NOT_RUN con motivo, propietario de la
observación y revisión independiente. No almacenar IP, serial,
identidad real, contraseña/PIN, URLs, tokens, títulos privados, capturas
o audio del contenido en el repositorio. La evidencia puede quedar
en expediente privado con huella y descripción depurada, previa
autorización. El replay local y los arneses no reemplazan estos
oráculos de imagen, mando, sonido, persistencia ni aislamiento físico.

Procedimiento manual reproducible en Git Bash
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Tras autorizar la instalación de LAB-0011 y recuperar su expediente
privado, designa las rutas locales y la IP del dispositivo propio.
El siguiente control es de sólo lectura y no instala ni contacta
ningún servicio externo. Obtén el SHA esperado del recibo privado
cuyo OID y versión coincidan con la admisión; no lo deduzcas del ZIP
que se va a comprobar. No uses una ruta fija de laboratorio.

.. code-block:: sh

   (
       set -eu
       : "${XPR_LAB_ARCHIVE:?Ruta del ZIP privado}"
       : "${XPR_EXPECTED_SHA256:?SHA-256 del recibo aprobado}"
       : "${ROKU_IP:?IP local del Roku autorizado}"
       actual="$(sha256sum "$XPR_LAB_ARCHIVE" | cut -d ' ' -f 1)"
       test "$actual" = "$XPR_EXPECTED_SHA256"
       unzip -t "$XPR_LAB_ARCHIVE"
       device_info="$(curl -fsS --noproxy '*' --connect-timeout 5 --max-time 10 \
           "http://$ROKU_IP:8060/query/device-info")"
       printf '%s\n' "$device_info" |
           grep -Eo '<(model-number|software-version|software-build|developer-enabled)>[^<]*</(model-number|software-version|software-build|developer-enabled)>'
       unset device_info
   )

Si ECP no responde, registra el impedimento y diagnostica la
conectividad local y Developer Mode mediante la pantalla del equipo.
No desactives controles de acceso ni automatices un reinicio. No
incluyas salida completa de device-info (puede revelar identificadores)
ni detalles privados de configuración. Verifica el acceso a
Development Application Installer en el navegador local; introduce
la contraseña directamente allí, nunca en el shell, registros o chat.
Selecciona manualmente el ZIP verificado, instala sólo bajo la
autorización independiente y observa el resultado. Confirma la
aplicación y versión mostradas; abre por Home y ejecuta la matriz.

Si la instalación no termina, se pierde el acceso o el arranque
falla, detén el ensayo y conserva el dato depurado antes de
considerar un retorno. LAB-0010 se conserva como referencia de
reversión: vuelve a verificar su SHA según su expediente, y utiliza
Development Application Installer sólo si se autorizó el retorno.
No borres sesiones ni ajustes para acreditar un arranque; no hay
instalación automática ni OTA en este procedimiento.

Resultado de construcción y custodia de LAB-0011
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El paquete privado Modelo B fue construido con fuentes
a96de4d9c7893300acdf9b39b021ad15b641cc16 y herramientas
ad16176ed9c8cb13745e701919df6deb856ab41c. Se aprobaron las
admisiones de empaquetado y laboratorio supervisado de ambas
fases, 13 RED esperados y 19 GREEN en cada fase de manera
independiente. Se verificaron cuatro formatos, 72 solicitudes
loopback y diez rangos; la reconstrucción del delta se repitió
con planes iguales por bytes. Se comprobaron 122 miembros de
la biblioteca y diez del anfitrión, CRC e identidad de la
biblioteca embebida. Retorno privado de cinco archivos PASS.
El PR 21 integró las fuentes y herramientas públicas con CI
aprobada en 00044746100210af829022a01aa5c85d52fc19c3.

Dirección conserva la instalación independiente: la prueba de
admisión física sin autorización fue rechazada con código 2.
La matriz HD/4K anterior permanece NOT_RUN para este laboratorio.
No se acreditan audio audible, subtítulos visibles, reproducción
AVC, HEVC o recuperación física, ni publicación estable.
El expediente y SHA-256 del paquete se conservan fuera del
repositorio público; LAB-0010 no fue modificado.

.. _xpr-redesign-physical-extension:

Extensión física del rediseño integral (LAB-0013 y cortes posteriores)
---------------------------------------------------------------------

Este complemento reutiliza la matriz histórica de LAB-0011 y sus
oráculos UX, sin alterar resultados, expedientes o referencias de
retorno anteriores. Cubre las funciones posteriores del rediseño
v1.0.0. No concede construcción, instalación, retorno ni promoción;
la admisión exacta de Modelo B y la autorización de instalación
se comprueban independientemente. Todas las observaciones iniciales
de esta extensión son NOT_RUN hasta recibir evidencia individual.

Antes de una sesión física autorizada, confirmar SHA-256 del ZIP
instalable contra el recibo independiente del laboratorio y los
OID de fuente y herramientas, versión, identidad de la biblioteca
embebida y admisiones realmente aplicables al corte. Reutilizar
el procedimiento manual Git Bash anterior con estas identidades,
no introducir el SHA histórico de LAB-0011 ni presumir que el
retorno a LAB-0010 esté autorizado para un laboratorio sucesor.
Ante fallo de instalación o arranque, detener el recorrido;
cualquier retorno requiere su propio expediente verificado y
autorización.

Realizar cada recorrido en HD y FHD cuando el equipo permita esas
configuraciones; probar separadamente decode HD/4K en dispositivos
con capacidades apropiadas. No confundir resolución de interfaz,
salida y fuente con capacidad de decodificación. No forzar una
configuración incompatible para obtener PASS ni sumar diferencias
entre dispositivos como si fueran una ejecución única. Emplear
fuentes de prueba o contenido autorizado, sin exponer metadatos
privados. Con Bridge apagado, las funciones nativas deben operar
sin ejecución multimedia externa ni descarga obligatoria de la
biblioteca embebida.

.. list-table:: Recorridos físicos complementarios
   :header-rows: 1
   :widths: 17 48 25 10

   * - Criterios
     - Secuencia y oráculo adicional
     - Registro mínimo
     - Estado
   * - UX-01, QUAL-01
     - Iniciar el único canal instalado con biblioteca local,
       llegar a Home sin login, cerrar y reabrir. Interrumpir
       y recuperar conectividad autorizada; distinguir arranque,
       sesión técnica y disponibilidad real. No borrar estado
       para acreditar recuperación.
     - OID/SHA/versión, etapas, equipo/OS, tiempo, Bridge
       apagado, resultado por intento.
     - NOT_RUN
   * - UX-02, HOME-01, CAT-01
     - Entrar en Continuar viendo, Vistos recientemente y
       Explorar catálogo. Usar el conmutador de rail compacto
       en catálogo; navegar y regresar por D-pad con foco
       visible único, alternar favoritos Live/VOD y comprobar
       geometría fija del preview Live sin sintonía. Revisar
       azul, texto largo, iconos, bordes, carga/ausencia/error
       de arte y tasas de recorte en zona segura.
     - Resolución interfaz/salida, alias de fila seleccionada,
       foco, región, retorno y si inició transporte.
     - NOT_RUN
   * - UX-03, SER-01, CAT-02/03
     - Abrir ficha panorámica, expandir/contraer sinopsis, recorrer
       temporadas y tarjetas de episodios con retorno exacto.
       Buscar mediante teclado, filtrar Todos/Películas/Series,
       aceptar sugerencia de un título admitido del historial
       vigente o cancelar sin petición. Cambiar ámbito o dejar
       vencer resultados; conservar consulta y exigir actualización
       explícita cuando corresponda. No inventar popularidad.
       Observar páginas próximas/visibles, parcial/reintento,
       deduplicación y estado de caché sin inferir ahorro.
     - Alias de temporada/episodio, consulta de prueba,
       foco/offset, solicitudes observables sin URL, frío/caliente,
       vista exacta y caducidad.
     - NOT_RUN
   * - VID-01/02/03/04
     - Con VOD compatible y avance real, pulsar Play/Pause con
       OSD oculto y visible: una operación efectiva, sin menú
       obligatorio. Seek adelante/atrás y ráfagas: observar
       burbuja de destino, llegada, tolerancia correspondiente
       al medio y continuidad. Repetir en pausa o búfer; probar
       tiempo límite, cancelar y reintentar cuando proceda.
       No inferir llegada por destino proyectado en UI.
     - Posición antes/destino/después, duración observada,
       intervalo tipado, estado, tiempo relativo y tolerancia
       justificada según fuente.
     - NOT_RUN
   * - VID-05, RES-02, UX-04/05
     - Verificar AVC/HEVC real en dispositivo adecuado y rutas
       MP4/HLS/TS compatibles cuando disponibles. Alternar
       calidad, audio y subtítulos manteniendo minuto confirmado
       y pausa del dueño; comprobar recuperación de error
       autorizado sin sustituir datos. Volver a ficha con frame
       retenido, no póster, una pausa efectiva, sin audio oculto
       ni OSD residual. Retornar a fullscreen únicamente por
       acción explícita; conservar foco y avance.
     - Formato/perfil/resolución observados, posición/estado,
       pista antes/después, frame y audio oculto; capas
       de fallo diferenciadas.
     - NOT_RUN
   * - AUD-01/02, SUB-01/02
     - En una película y en un episodio multitrack elegir dos
       idiomas reconocibles e inspeccionar todos los idiomas
       realmente ofertados. La preferencia Automático/Español/
       Inglés no restringe inventario. Distinguir pista solicitada,
       activa efectiva y audible. Seleccionar SRT/WebVTT/
       embebida cuando exista, verificar glifos y acentos,
       tamaño y sincronía con posición real, seek y cambio de
       fuente; Off debe retirar texto. No usar la etiqueta
       seleccionada como evidencia de audio oído o texto visible.
     - Alias de pistas/cues, preferencia, activa observada,
       audio oído, visibilidad, tiempo real y estado Off,
       sin transcribir contenido.
     - NOT_RUN
   * - SER-01/02
     - Recorrer episodios anterior/siguiente, incluso límite
       de temporada; destino permitido exacto. Comprobar barra
       cerca de final, aviso y modo desactivado/preguntar/
       temporizado 10 s; cancelar o retirar dueño antes del
       plazo y no iniciar otro episodio. Último episodio,
       ambigüedad o restricción no deben inventar sucesor.
     - Alias padre/hijo, modo, posición, foco, tiempo de
       aviso/cancelación y número de inicios efectivos.
     - NOT_RUN
   * - LIVE-01, SEC-01
     - Buscar canal por nombre en categoría actual sin reemplazar
       catálogo o sintonizar por foco. Probar vacío, cancelar,
       cambiar categoría o contexto durante diálogo y volver;
       restaurar identidad/offset y foco exactos. OK sintoniza
       deliberadamente; verificar imagen/sonido/avance, cambio
       y recuperación del último canal elegible tras reabrir.
     - Alias canal/categoría/contexto, foco, instante de
       solicitud, estado/avance y retorno tras cancelar.
     - NOT_RUN
   * - SET-01/02, RES-01
     - Ajustar formato, calidad inicial compatible y primera
       acción de reanudación; reabrir Ajustes y comprobar
       lectura y efecto real. Cambiar preferencia no reproduce
       ni borra progreso; confirmar diálogo de continuar o
       desde inicio. Cancelar limpieza de caché y comprobar
       conservación; con autorización de borrado de datos de
       prueba, confirmar limpieza sólo de caché recreable,
       mantener vista, progreso, historial, favoritos y
       preferencias. Leer estado Portal/Video; no inferir
       DNS/HTTP/CDN sin observación directa.
     - Valores antes/después/reapertura, resultado de confirmación
       y efectos observados; datos preservados, estado técnico
       observado o desconocido; no atribuir bytes liberados.
     - NOT_RUN
   * - SEC-01, RES-01/02, UX-05
     - Repetir contenido/episodio de prueba con ID coincidente en
       contextos técnicos autorizados A/B. Aislar historial,
       favoritos, progreso, último canal y restricciones.
       Cambiar ámbito con diálogo PIN o solicitud activa:
       callback retirado no concede acceso ni afecta B.
       Retirar sólo progreso elegido (con confirmación
       autorizada), conservar historial/favoritos y demás
       episodios/contextos. Volver a A y reabrir sin login.
     - Alias A/B y título, posición, marcado PIN sin valor,
       acción confirmada/cancelada, datos preservados y
       ausencia de acceso o audio no autorizados.
     - NOT_RUN

Para cada equipo conservar una fila por recorrido e intento,
con modelo/OS, corte exacto, SHA del ZIP autorizado, entorno
y condiciones, pasos, hora relativa, resultado, primera capa
observable de fallo y revisor. Aplicar PASS sólo al oráculo
completo; PARTIAL si faltó una observación, FAIL ante defecto
constatado o NOT_RUN por medio/equipo/permiso no disponible.
No repetir hasta convertir el fallo en PASS ni sumar arneses
de Linux, QEMU, código fuente, CI o empaquetado como resultados
físicos. Evitar identificadores, contraseñas/PIN, URLs, fotos,
audio y títulos privados en evidencia pública.

Quality y Business Analyst vinculan las observaciones a las
27 etiquetas / 19 claves del rediseño en
:doc:`/requirements/traceability`, con 23 criterios P0 aún
sujetos a aceptación integral y cuatro P1 conservados. Este
complemento no introduce una condición circular de construir
el ZIP ni permite que una evidencia se conceda su admisión.

Propuesta de corte posterior a LAB-0014
---------------------------------------

El candidato de fuente ``3e1abdc1208702243550ef11ce0f1c3e3f7f3554``
se compara con ``27f945e5a0079c95dc5e2e776267335639bbee19``.
``build/roku/lab-followup-candidate.json`` registra una propuesta,
no un perfil admitido ni un nuevo laboratorio. La inspección sin red:

.. code-block:: sh

   python3 -B build/roku/laboratory_candidate.py \
     --revision 3e1abdc1208702243550ef11ce0f1c3e3f7f3554

Sólo verifica identidad de commit y ascendencia; sin ``--baseline``
la huella del paquete de referencia queda NOT_RUN. Un archivo privado
local puede cotejarse con ``--baseline /ruta/absoluta`` sin copiarlo.
El resultado mantiene NOT_GRANTED: no ejecuta las cohortes de
cualificación ni construye o instala un ZIP.

Para una construcción futura siguen siendo necesarios un perfil de
laboratorio revisado para el corte exacto, evidencia nueva de las
cohortes funcionales, integración multimedia y delta reproducible,
herramientas y baseline verificados en custodia privada, y la autoridad
independiente del contrato de paquete. No se reutilizan evidencias de
LAB-0013 ni se altera la disposición NO-GO de LAB-0014. La aceptación
física y la publicación estable son decisiones separadas.

Para inspeccionar un nuevo corte ya comprometido, entregar un manifiesto
externo con el mismo esquema, estado PROPOSED y OID exacto:

.. code-block:: sh

   python3 -B build/roku/laboratory_candidate.py --revision OID \
     --candidate /ruta/privada/candidate.json

La ruta debe ser absoluta, directa, externa al checkout y de un archivo
regular acotado; no se aceptan enlaces ni claves JSON duplicadas. Esta
entrada no modifica el árbol fuente para registrar su propio OID, no
reemplaza la propuesta histórica y no confiere admisión.

Resultado técnico LAB-0015, versión 2.0.58
-----------------------------------------

El corte ``1823c808f574ce916ba8659c7d21fd78644785ed`` se construyó
privadamente mediante el Modelo B. Dos ejecuciones independientes
generaron bytes iguales. La huella SHA-256 del ZIP y la del recibo
se cotejaron en custodia privada del expediente XPR-ROKU-LAB-0015.
Resultado de construcción técnica: PASS; admisión: NOT_GRANTED.
La verificación exacta de CI hospedada sigue pendiente.

El expediente permite revisar identidad y repetibilidad, no
adjudicarse la propia admisión. Instalación en Roku, cualificación
física y promoción estable permanecen NOT_RUN. No se modifica el
NO-GO histórico de LAB-0014. Este registro es posterior al corte
construido y no constituye una nueva construcción.

Resultado técnico LAB-0016, versión 2.0.59
-----------------------------------------

XPR-ROKU-LAB-0016 identifica la construcción del corte
``dfd839223f9db0f95a464a10c03497473d5e9498``.
Dos ejecuciones independientes produjeron bytes idénticos;
el resultado técnico es PASS y el artefacto se conserva
privadamente bajo esa identidad. Esta anotación posterior
no cambia el corte ni reconstruye el ZIP.

Admisión NOT_GRANTED; CI hospedada del corte exacto pendiente.
Instalación, cualificación física y promoción NOT_RUN.
La comparación de bytes no acredita aceptación funcional ni
reemplaza la revisión independiente de admisión. Se conserva
LAB-0015 inmutable y el NO-GO histórico de LAB-0014.

Resultado técnico LAB-0017, versión 2.0.60
-----------------------------------------

El corte ``95e8d8ec5a827d5f972ac2ef63cf67dfdf407e3d`` se
construyó privadamente bajo la identidad XPR-ROKU-LAB-0017;
dos construcciones independientes produjeron bytes iguales.
Construcción técnica PASS, artefacto en custodia privada.
La anotación es posterior al corte construido y no lo modifica.

Publicación y CI hospedada del corte exacto pendientes; admisión
NOT_GRANTED. Instalación, pruebas físicas y promoción NOT_RUN.
La CI aprobada del PR #68 no se transfiere a esta revisión.
No se alteran los artefactos previos ni se concede aceptación.

Resultado técnico LAB-0018, versión 2.0.61
-----------------------------------------

El corte ``e58cfb02dce6727d1088f1bac7311c1706f46f93`` corresponde
a XPR-ROKU-LAB-0018. Dos construcciones técnicas independientes
generaron bytes idénticos; resultado PASS. La huella SHA-256 del
ZIP fue comprobada y el artefacto permanece en custodia privada
bajo la identidad del laboratorio. Este registro posterior no
modifica el corte ni constituye otra construcción.

Admisión NOT_GRANTED, instalación, cualificación física y
promoción NOT_RUN. CI local seguía en ejecución al consultar;
CI hospedada exacta y publicación pendientes. No se transfieren
resultados de la CI del PR #68 al corte nuevo. LAB-0015 a
LAB-0017 son inmutables y LAB-0014 conserva su NO-GO histórico.

Resultado técnico LAB-0019, versión 2.0.62
-----------------------------------------

XPR-ROKU-LAB-0019 identifica el corte
``46c0b86b88becf53386818c221588b19d7975d8f``. Dos construcciones
técnicas independientes produjeron bytes iguales. Construcción
PASS y artefacto conservado en custodia privada. Esta actualización
es posterior a la construcción; no cambia el código ni el ZIP.

CI integral local en ejecución al registrar, CI hospedada exacta
y publicación pendientes. Admisión NOT_GRANTED; instalación,
cualificación física y promoción NOT_RUN. No se transfieren
resultados hospedados del PR #68 ni se altera la identidad
o disposición de los anteriores laboratorios.


Resultados técnicos LAB-0020 y LAB-0021
---------------------------------------

LAB-0020 versión 2.0.63, corte
``c8e3d4d81355edcee3453dea4e798888d82be46d``, conserva dos ZIP
byte-idénticos y verificación pública local PASS. LAB-0021
versión 2.0.64, corte ``580f9050bb6fafc0a6cfe89d153ea98101198f64``,
registra un ZIP técnico privado y pruebas dirigidas sin fallas
en navegación Live, recuperación, Portal y recorrido VOD.
Registrar la repetibilidad y verificación integral de cada
revisión sólo al contar con el resultado de sus ejecuciones.

La construcción técnica no concede admisión. En ambos cortes:
admisión NOT_GRANTED, instalación, cualificación física y
promoción NOT_RUN; CI hospedada exacta y publicación pendientes.
Esta anotación posterior no cambia los cortes construidos ni
constituye una nueva construcción.

Estado del corte técnico LAB-0022, versión 2.0.65
-------------------------------------------------

XPR-ROKU-LAB-0022 corresponde a
``c9dc673f4f45c8926af204baa22f89e332089322``. Las pruebas de
retorno de vistas vacías de Continuar viendo y Favoritos
no reportaron fallas. Se conserva por separado la repetición
byte-idéntica de dos ZIP de LAB-0021. La construcción de LAB-0022
y los resultados integrales pendientes de los cortes se acreditan
únicamente al concluir y confirmar cada ejecución.

Admisión NOT_GRANTED; instalación, cualificación física y
promoción NOT_RUN. CI hospedada exacta y publicación pendientes.
No se transfiere evidencia entre revisiones ni se reconstruyen
paquetes anteriores.

Verificación técnica LAB-0023 y LAB-0024
----------------------------------------

La verificación pública de LAB-0022 terminó PASS; la primera
campaña integral Roku terminó FAIL por ETIMEDOUT bajo carga.
Se conserva la evidencia, repetición pendiente. No se convierte
el FAIL en PASS ni se confirma un defecto del producto únicamente
por el timeout.

LAB-0023 versión 2.0.66, corte
``d9a0dc17c7a4485928055db5ace0e5464e91239a``: construcción
doble y revisión independiente PASS; verificación pública
e integral Roku en ejecución.

LAB-0024 versión 2.0.67, corte
``d5a023311771f3a3a34714ee366c262e266722a0``: controles
dirigidos PASS, construcción técnica en ejecución. Actualizar
sólo con evidencia de su resultado exacto. No se confiere
admisión, instalación, aceptación física ni promoción.


Verificación técnica LAB-0025 a LAB-0028
----------------------------------------

LAB-0025, 2.0.68, conserva pública PASS y primer Roku FAIL por
ETIMEDOUT. La repetición se registra sin borrar ese intento. LAB-0026,
2.0.69, obtuvo pública y Roku local PASS. LAB-0027, 2.0.70, obtuvo
pública PASS; la campaña Roku integral sigue pendiente al registrar.
LAB-0028, 2.0.71, ``efd6d4018604acca9a3f8b95fc6511d8d10fcc5b``, pasó
las pruebas dirigidas de permiso Live por configuración técnica,
49/49, y Git Gate 87/87. Cada par de construcciones técnicas
LAB-0025 a LAB-0028 coincide byte a byte dentro de su propia revisión.

La verificación física, audibilidad, subtítulos visibles, instalación
y promoción permanecen NOT_RUN; admisión NOT_GRANTED. No utilizar
resultados locales como sustituto de CI hospedada o cualificación.


Verificación técnica LAB-0029
-----------------------------

LAB-0029, 2.0.72, corte
``093a7f70f30b848715274b54254eed00377a3f75``: dos ZIP y recibos
idénticos byte a byte, CRC del paquete anfitrión y biblioteca
embebida PASS. Git Gate 92/92 y revisión dirigida PASS.
Search admission-boundary 46/46; Live mixed-admission 21/21,
presentación 13/13 y propietario Live 33/33. El arnés propietario
original fallaba antes de las aserciones por un helper omitido;
el arnés corregido pasa también sobre la base.

La verificación integral local y CI hospedada se registran para
este corte exacto sin trasladar evidencia de otros. Admisión
NOT_GRANTED; instalación, cualificación física y promoción
NOT_RUN. No inferir audibilidad, visibilidad de subtítulos o
respuesta del mando físico de la simulación.

POST LAB-0029: la verificación pública local y la campaña integral de
fuentes/replay Roku terminaron PASS para el corte 093a7f70.
Los resultados físicos, admisión y promoción continúan independientes;
no se ha ejecutado CI hospedada para este corte.
