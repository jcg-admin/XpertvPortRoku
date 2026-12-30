Construcción y recuperación de candidatos
==========================================

Preparación vigente del ZIP Roku y Bridge opcional
--------------------------------------------------

El ZIP propio es el distribuible principal. Bridge EXE es el segundo
entregable del sprint y un complemento opcional en operación; Roku no
depende de Bridge para iniciar, cargar el catálogo ni reproducir fuentes
compatibles.
El Installer Desktop y sus fuentes son históricos, no un entregable ni
puerta de aceptación. No existe obligación de OTA.
Para resolver referencias y ejecutar los arneses en Windows sin
construir el producto, consulta :doc:`/quality/windows-verification`.

Fija el OID completo, versión, herramientas, dependencias y pruebas.
``sh build/check_sources.sh`` comprueba la estructura sin compilar.

El Modelo B usa la entrada canónica ``BootstrapScene``: el host
contiene la biblioteca local embebida, y la admisión interna y la
exterior requieren sus respectivos contratos y evidencias. La receta
y sus condiciones están en :doc:`/engineering/ci-cd`; la cualificación
se registra por separado en :doc:`/quality/qualification-register`.
La receta plana ``sh build/roku/plan_package.sh plan OID`` y el perfil
implícito ``owned-roku`` corresponden al contrato histórico plano
de LAB-0001, no a una preparación del Modelo B. El perfil plano
rechaza la entrada canónica embebida.

Para reproducir los ensayos locales de la proyección plana desde las
fuentes actuales, selecciona de forma explícita el perfil de análisis::

   python3 -B build/roku/prepare_sources.py --profile development-flat-replay \
       --revision OID --proof RECIBO DIRECTORIO

Usa destinos nuevos, directos y separados, fuera de ``dist/``.
El recibo registra ``source_profile=development-flat-replay``,
``package_generated=false`` y ``native=NOT_RUN``. Esta proyección
no es el Modelo B instalable ni una ruta para empaquetarlo.
``node build/roku/compile_sources.mjs --toolchain DIRECTORIO`` sólo verifica
fuentes; el recibo identifica rutas, bytes y opciones mediante SHA-256.
Los controles locales cotejan árboles sintéticos independientes,
cambios de código o recurso y renombres con bytes idénticos.
Cambiar sólo un recurso fuera de las rutas incluidas no cambia el recibo.
La huella no identifica un paquete ni acredita ejecución nativa.


Verificación continua sin dependencia de proveedor
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

La lógica de verificación pertenece al repositorio. El proveedor de CI
sólo selecciona la revisión, prepara el entorno y llama los mismos
puntos de entrada usados en local. En la raíz del checkout::

   sh build/ci/verify.sh [BASE_REVISION]

Sustituye ``[BASE_REVISION]`` por el OID base cuando corresponda; los
corchetes indican un argumento opcional, no se escriben en el comando.
Conserva revisión, base de comparación, códigos de salida y entorno.
Un pase de verificación no acredita ejecución física ni construcción
del producto. La verificación usa las guardas Git y de estructura y compara
el contrato público de propuesta de LAB sin instalar herramientas del
producto. Para revisar los scripts con una copia verificada de ShellCheck
0.11.0, ejecuta ``sh build/ci/lint.sh SHELLCHECK_EXECUTABLE``. La huella
del archivo Linux x64 está fijada en ``build/ci/shellcheck-linux.sha256``;
GitHub la valida antes de extraer el ejecutable.

El flujo de verificación pública por push usa privilegios de sólo lectura.
No tiene credenciales de publicación, acceso a ejecutores privados ni a
insumos privados del laboratorio. La adaptación GitLab se limita a invocar los
puntos de entrada del repositorio y conservar sus resultados; no replica
reglas de admisión en la configuración del proveedor. El flujo público
no construye un ZIP, publica artefactos del producto ni despliega.

El flujo privado de laboratorio se ejecuta bajo supervisión de
Dirección, fuera de la automatización pública. Usa el OID completo,
el expediente de evidencia, el contrato de autorización y su SHA-256,
más un destino absoluto privado, nuevo y fuera del checkout::

   XPR_EXECUTION_LANE=private sh build/ci/lab.sh FULL_COMMIT EVIDENCE_JSON AUTH_JSON AUTH_SHA256 OUTPUT

Usa sólo una copia local de confianza que contenga las herramientas
revisadas y la política de admisión custodiada por Dirección. No
registres esa admisión privada ni los archivos de salida en el repositorio
público. La variable de carril selecciona el entorno, no concede autoridad.
El directorio padre de salida debe existir. La receta ejecuta primero
las guardas vigentes de admisión; ante un rechazo conserva el diagnóstico
y no empaqueta. Sólo una autorización de construcción ya registrada y
vinculada a esos insumos permite crear el ZIP; la receta no concede esa
autorización. Tampoco instala, publica ni despliega. Dirección autoriza
la instalación por separado; consulta :ref:`xpr-roku-physical-lab`.


Verificación reproducible en Git Bash para Windows
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

Dirección reprodujo el RED en Windows con Git Bash: el carril público
no resolvía correctamente las rutas entregadas entre el shell y Python.
La comprobación de la corrección con un doble de rutas en Linux no
sustituye la ejecución de estas pruebas en Windows.

Selecciona Python instalado y verifica el ejecutable real en la sesión
de Git Bash. No uses el alias de WindowsApps. Si ``python3`` no resuelve
a la instalación prevista, no sigas hasta tener una sesión con el
intérprete aprobado. No cambies el PATH del usuario o del equipo::

   python3 -B -c 'import sys; print(sys.executable); print(sys.version)'

En un checkout limpio del candidato revisado, conserva el OID, las
versiones, stdout, stderr y el código de cada orden. Ejecuta primero
las pruebas dirigidas; si pasan, verifica el intervalo completo desde
la punta publicada ``3d78fdfe`` (ésta es la base de comparación, no
el checkout donde se ejecuta la receta nueva)::

   XPR_EXECUTION_LANE=public python3 -B -m unittest discover -s tests/ci -v
   XPR_EXECUTION_LANE=public sh build/ci/verify.sh 3d78fdfe671a35552af65ef81f1ed58e7c1975eb

Si el diagnóstico de CI señala una diferencia en el contrato de
propuesta, inspecciona el archivo sin modificarlo::

   contract=.agents/workspace/build-engineering/runs/coord-roku-lab-preflight/corrected-source/first-construction-for-review.json
   git ls-files --eol -- "$contract"
   git check-attr text eol -- "$contract"

Dirección observó ``i/lf w/crlf attr/text eol=lf`` después de avanzar
por fast-forward: la regla estaba vigente, pero la copia de trabajo
conservaba bytes anteriores. El blob autorizado tiene 18066 bytes y
SHA-256 ``5ae38a26f83ddfcc0c4ffe7fa3b21d2b7e8908f4a89774ad242a5bedb18703d8``;
la copia CRLF observada tenía 18558 bytes y
SHA-256 ``c24ece7377c1f44c4905beaaf98a913653303ca7dad7967fa84e64729d82c594``.
Un checkout nuevo con ``core.autocrlf=true`` respetó la regla ``eol=lf``.
No cambies la configuración global ni normalices el contrato
externo para forzar una coincidencia. Conserva ambas observaciones
y repite la validación pública sobre el candidato revisado.

El contrato de rutas valida destinos absolutos y privados fuera del
checkout. En Git Bash se aceptan formas absolutas como ``D:\datos\archivo``,
``D:/datos/archivo`` o ``/d/datos/archivo``; encierra en comillas cualquier
ruta con espacios. La conversión con ``cygpath`` se limita a Windows.
Se verifica el directorio padre físico antes de entregar rutas nativas
a Python. No se admiten rutas relativas, rutas relativas a una unidad
(``D:archivo``), destinos UNC, dentro del checkout o indirectos que no
acrediten su ubicación física. No sustituyas esta guarda mediante
variables globales de MSYS o Git. No se construye, instala ni publica
el producto durante esta verificación.
Alcance y controles antes de la entrega
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Esta vista de preparación no cambia estados ni duplica el backlog. Los
criterios vigentes siguen en la fuente
:download:`del Sprint de distribución propia <../project-management/planning/backlog/own-distribution-sprint.json>`.
Un control local acredita sólo el escenario, entorno y revisión de su
recibo; no acredita la cualificación del ZIP o EXE.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Frente
     - Hecho y evidencia local
     - Pendiente y criterio verificable
   * - Roku: módulos y nombres
     - Separación en fuentes, pruebas y preparación; la norma
       :doc:`/standards/roku-naming` distingue código propio e historia.
       Ocho fixtures de transporte se migraron sin cambiar sus bytes;
       69 aserciones dieron la misma salida antes y después. Otros siete
       fixtures de navegación conservaron sus bytes y 57 controles
       produjeron la misma salida antes y después. En un lote posterior,
       seis fixtures de transporte conservaron su comportamiento en
       23 controles equivalentes. Tres fixtures VOD vigentes se
       renombraron sin cambiar sus bytes; 27 controles conservaron
       la salida. Los fixtures de posicionamiento VOD con duración
       finita y errores Live también pasaron a PascalCase: ocho
       resultados equivalentes, sin ampliar cobertura. Otros tres
       fixtures de avisos pasaron a PascalCase y conservaron 14
       resultados. La preparación reconoce un solo
       sitio de loopback Live en la ruta versionada correspondiente y
       rechaza sitios duplicados y otros literales privados: 15/15 y
       validación real de preparación, sin generar ZIP. Un control
       posterior amplió la suite a 17/17: el CLI exige un commit local
       exacto y rechazó un identificador de árbol real antes de generar
       salidas. El control previo de loopback se conserva en
       ``.agents/workspace/build-engineering/runs/coord-owned-live-transport-stage/checks.log``.
       La preparación del corte ``e319ebdd`` verificó 115 miembros
       y 112 entradas de compilación, con exclusiones comprobadas.
       El verificador distingue una importación duplicada del
       uso compartido del mismo script entre componentes (18/18).
       Sin distribuible ni despliegue.
     - Los nombres con guion bajo ya no aparecen en los scripts de
       producto de este corte; todavía quedan pruebas propias con esa
       grafía, por ejemplo ``bridge_transport.brs`` y
       ``catalog_timeout/catalog_fixture.brs``. Conciliar sus consumidores
       activos y auditar altas y renombres en el índice. Verificar
       compilación, miembros del ZIP y ausencia de componentes OTA retirados
       en la revisión exacta, sin reescribir evidencia.
   * - Roku: catálogo, navegación y recuperación
     - Hay controles dirigidos en ``CatalogViewportTests.brs``,
       ``LiveCatalogErrorOwnerTests.brs`` y
       ``tests/roku/catalog_timeout/run_attempt_lifecycle.mjs``.
       ``LiveRemoteNavigation.brs`` separa cinco rutinas de navegación
       Live a pantalla completa: menú, foco y favoritos, retorno, cursor
       y selección. Ocho controles dieron salida idéntica antes y
       después; otros diez controles de guía existentes conservaron sus
       resultados al apuntar al módulo nuevo. Al volver de Ajustes,
       VOD conserva filas, filtro y página de reintento sin dejar una
       carga pendiente: 15/19 y 20/21 en RED, 19/19 y 21/21 en GREEN.
       Dos pruebas adicionales verificaron el reintento exitoso de la
       primera página sin encadenar otra solicitud (23/23).
       ``SearchCatalog.brs`` separa la propiedad de solicitudes de
       búsqueda: 20 controles equivalentes, más ocho de barra de
       navegación y diez de retorno de Ajustes. En timeout o página
       inválida de VOD filtrado termina la carga sin perder filas ni
       reintento: RED 27/29; GREEN 29/29. En búsqueda, OK en la
       cuadrícula reintenta el término vigente; sin término, abre el
       teclado: RED 23/26; GREEN 26/26. Al cerrar el teclado
       vigente se envía su texto final, no el valor encolado;
       se conserva cancelación y foco: RED 9/10; GREEN 10/10.
       Confirmar una búsqueda cierra primero la vista previa Live;
       cancelar o confirmar vacío la conserva: RED 10/11; GREEN 11/11.
       El catálogo conserva imágenes válidas con metadatos opcionales
       malformados y mantiene el orden de prioridad. RED: un control
       válido y aborto; GREEN: cinco controles, sin descargar imágenes.
       El detalle de series omite entradas inválidas y conserva los
       episodios válidos en orden. RED: ocho controles de propiedad
       y aborto del callback; GREEN: doce controles, incluida la
       salida de carga tras una respuesta mixta.
       ``CatalogPosterArtwork.brs`` separa el estado y la recuperación
       de imágenes del catálogo: nueve controles equivalentes.
       ``VodCatalogPageData.brs`` separa la fusión de filas y la
       validación de totales sin mover la propiedad de solicitudes de
       HomeScreen: 53 controles equivalentes. Cambiar filtros tras el
       error de primera página conserva el reintento hasta que se
       solicite: RED 39/41; GREEN 41/41.
       Live distingue lista ausente de lista vacía explícita: no
       guarda la ausente en caché y permite reintentar las columnas
       con OK. RED 8/11; GREEN 11/11. Al entrar a Ajustes se retira
       la búsqueda pendiente y al regresar queda disponible el
       reintento: RED 14/16; GREEN 16/16. El regreso a Live tras
       interrumpir una lista en Ajustes permite reintentar sin perder
       el contexto: RED 20/22; GREEN 22/22. Cambiar el filtro VOD
       mientras llega la primera página conserva el estado de carga
       y la solicitud vigente: RED 37/38; GREEN 38/38.
       Una carga tardía sólo entra a la sección seleccionada con OK,
       no a la que el usuario resaltó después: RED 4/5; GREEN 5/5.
       Al iniciar otra búsqueda no se muestran filas de la anterior,
       y filtrar no oculta la carga vigente: RED 4/6; GREEN 6/6.
       ``LiveStartupRecovery.brs`` separa el arranque y la recuperación
       de Live: ocho controles dirigidos y cuatro de arranque
       conservaron su salida. El arranque omite canales sin código y
       conserva restricciones parentales: RED 8/12; GREEN 12/12;
       cuatro controles de recuperación de proveedor fueron verificados.
       Historial distingue Vivo de VOD aunque compartan identificador:
       RED 2/4; GREEN 4/4, con el mismo orden y límite de diez entradas.
       Borrar Historial retira también las
       filas base antes de recibir un filtro tardío; quedan vacíos
       ambos estados: RED 9/11; GREEN 11/11. Si el catálogo está
       cargando o en error, terminar la sonda de códec no oculta
       ese estado: RED 6/8; GREEN 8/8. Una respuesta diferida no
       Los resultados de sonda sólo pintan directamente el indicador
       de la edición exacta (RED 6/9; GREEN 9/9). No cambió el uso
       de pistas históricas ni la política de compatibilidad.
       abre la ruta sólo resaltada (5/5), y un temporizador retirado
       no borra un aviso de filtro vigente (RED 1/4; GREEN 4/4).
     - Confirmar catálogo Live/VOD, selección y retorno de foco con control
       remoto, recuperación tras cambio de red y respuesta tardía sin
       sustituir el estado vigente. Separar silencio de red, rechazo y
       recuperación; no atribuirles éxito físico por los dobles.
   * - Roku: rutas de Portal
     - ``PortalRouting.brs`` separa el conjunto de hosts, la preferencia
       guardada y el orden de rutas sin cambiar hosts predeterminados:
       12 controles de inventario y seis de límites equivalentes.
       ``PortalRetrySchedule.brs`` separa la programación de
       reintentos: 11 controles equivalentes, sin acceso real.
     - Verificar transporte, renovación y entrega al dueño vigente.
       La extracción no acredita acceso real.
   * - Roku: Live, VOD, audio y subtítulos
     - ``LivePlaybackRecovery.brs`` agrupa siete rutinas de recuperación
       de Live. Los 20 controles locales de transición y vigilancia
       tuvieron salida idéntica antes y después de la extracción.
       ``LiveManifestTransport.brs`` separa el arranque y la propiedad
       del proxy Live y su retiro al pasar a VOD: 15 controles
       equivalentes, sin cualificar el transporte nativo.
       ``VodPlaybackWatchdog.brs`` separa la vigilancia de VOD:
       49 controles conservaron su salida, sin afirmar continuidad
       física ni propiedad de eventos con el mismo estado.
       Al cambiar la fuente VOD, la posición fraccionaria se
       normaliza a segundos para reanudar y mantiene separado el
       reloj fraccionario de subtítulos: RED 6/8; GREEN 8/8 escenarios.
       Los recibos locales sin OTA separan regresiones, loopback y
       compilación. Un master inicial sin ventana reproducible entrega
       la URL y encabezados originales por la ruta nativa; no cambia una
       ventana útil. La decisión (5/5) y el aviso único (8/8) se probaron
       con dobles. VOD también bloquea posición y formatos del Video
       anterior antes de instalar el sucesor. Sigue sin atribuir avisos
       escalares iguales después de instalarlo. El resultado en ``stale_player_modal.green.log``
       (11/11 controles locales) cubre aviso terminal legítimo, duplicado,
       retorno y reintento. Un error retirado no cierra el título activo,
       un aviso de formato retirado no cierra el título en búfer y un error
       en cola no reabre la ficha cerrada. El caso posterior
       ``vod_retired_terminal.green.log`` agrega seis controles:
       ``stopped``, ``closed`` y ``finished`` sólo cierran VOD si
       corresponden al estado vigente. Los 17 controles VOD volvieron
       a pasar tras la extracción Live. No prueba decodificación nativa.
       ``ApplicationSubtitles.brs`` separa selección, dueño de tarea,
       caché y renderizado de subtítulos de aplicación: 16 controles
       equivalentes y 13 controles adyacentes locales. No acredita
       subtítulos visibles, audibilidad ni sincronía en Roku físico.
       ``CaptionTrackSelection.brs`` separa la selección de pistas:
       25 controles locales conservaron su salida.
       ``NativeAudioPreference.brs`` separa la observación de pistas
       nativas y la selección automática de idioma: 12 controles
       equivalentes, sin acreditar audibilidad física.
       ``VideoViewportLayout.brs`` separa geometría, formato y zoom:
       ocho controles equivalentes, con dobles de campos SceneGraph.
       No acredita la geometría en pantalla física.
       ``PlaybackTransportControls.brs`` separa reproducción/pausa,
       movimiento temporal y ajuste de subtítulos: 29 controles
       equivalentes; no cambia la atribución de avisos.
       ``VodProgressPresentation.brs`` y ``PlaybackMenuRows.brs``
       separan la proyección de duración/progreso y filas de menú.
       Cada extracción conservó 19 controles locales antes y después,
       sin cambiar transiciones, búsqueda temporal ni comandos.
       Favoritos conserva el foco y el comportamiento al perder el
       último elemento (18 controles); la política de retorno de Atrás
       se separó de render y foco (11 controles). El catálogo VOD
       filtrado que queda sin coincidencias después de reintentar
       permite solicitar la siguiente página con OK y lo anuncia si
       corresponde (52/52 controles dirigidos).
       ``TsProgramTables.brs`` separa el manejo de PAT y PMT de los
       sockets. Se conservaron 45 controles de pistas e idioma y
       14 casos sintéticos con 113 paquetes en el flujo FFmpeg/brs.
       ``TsAudioPlayback.brs`` separa la propiedad del proxy, el manejo
       de pistas y la alternativa directa: ocho controles equivalentes
       sin verificar transporte ni reproducción físicos.
       Un aviso tardío ``playing`` no confirma la selección Live
       retirada cuando la selección vigente no está reproduciendo
       (RED 18/20; GREEN 20/20). VOD descarta avisos con identidad
       de título reemplazada o eliminada (RED 6/8; GREEN 8/8).
       Los errores de un nodo Live retirado se descartan incluso con
       la misma generación, y un error Live no interrumpe VOD:
       RED 6/8; GREEN 8/8. Una respuesta exitosa de una tarea Live
       retirada no se aplica a otra selección ni durante VOD:
       RED 4/8; GREEN 8/8. ``VodDurationProbe.brs`` separa la
       sonda de duración: ocho controles equivalentes atribuyen
       un dato al nodo de origen aun con el mismo valor y generación.
       Avanzar en un video de dos segundos o menos no lo devuelve
       a cero ni anuncia un salto inexistente: RED 7/9; GREEN 9/9.
       Se conservan la pausa y el retroceso explícito.
       ``VodVariantRecovery.brs`` separa el temporizador de alternativa:
       diez controles conservaron su salida. Cuatro controles de
       diagnóstico de portada conservaron su resultado y el registro
       dejó de emitir sus URLs (dos emisiones pasan a cero).
       Al mostrar el OSD VOD se conservan posición y duración, pero
       ya no se registra la URL de portada (cinco controles, 1→0).
       ``VodSourceProbe.brs`` separa el despacho de la sonda de
       fuente VOD: ocho controles conservaron su salida. Un
       temporizador retirado de avisos de audio/video no oculta el
       aviso vigente: RED 1/6; GREEN 6/6. STOP retira además el
       temporizador activo y limpia el mensaje de audio/video:
       RED 2/4; GREEN 4/4. ``PlaybackStatusProjection.brs`` separa
       la presentación del estado: 56 controles conservaron su
       salida; la proyección no demuestra origen de la transición.
       La selección de ruta VOD exige URL e índice coincidentes,
       incluso con direcciones duplicadas: RED 9/11; GREEN 11/11.
       El reemplazo VOD descarta estados anteriores mientras no
       instala la fuente: RED 7/10; GREEN 10/10.
       En otras notificaciones aún falta atribuir avisos escalares
       idénticos del mismo título e intento aparente.
     - En el Roku objetivo, reproducir Live y VOD compatibles sin Bridge,
       distinguir primer cuadro/audio de continuidad, cambiar fuente o
       canal, y comprobar pista de audio, subtítulos y recuperación.
   * - Bridge: interfaz y HTTP/TCP
     - El proyecto net48 contiene WinForms y un listener TCP; la prueba
       ``tests/desktop/bridge_http_loopback/replay.py`` es local y acotada.
       ``BridgeHttpResponse.cs`` separa la escritura HTTP, no el listener:
       13 controles portables equivalentes y Restore/ResolveReferences
       fuera de línea con cinco fuentes y 12 referencias.
       Los 29 controles de rutas Desktop incluyen las fuentes Bridge
       separadas y el Installer histórico, sólo como fixture local.
       ``BridgeUiUpdates.cs`` separa el despacho de etiquetas y registros
       del formulario: cuatro controles equivalentes con dobles, sin
       ejecutar WinForms. La presentación de STOP se separó del
       retiro del listener y la transmisión: cinco controles
       equivalentes, con dobles de presentación y recursos.
       Se preservó por TCP local el contrato positivo de ``/ping``
       al separar la composición del estado del despacho HTTP.
       ``BridgeTcpListenerLifecycle.cs`` separa
       enlace, despacho y parada del listener: tres controles
       equivalentes con dobles. Seis controles adicionales ejecutaron
       sockets Linux de loopback con puerto efímero, incluidos dos ciclos
       consecutivos de parada, espera y reinicio. El worker conserva
       el listener que lo inició: cinco controles con dobles y seis
       de loopback secuencial. Un cliente ya encolado antes de
       parar no se despacha después: RED con cinco controles y
       fallo de parada; GREEN 7/7, más 6/6 en loopback.
       La nueva caracterización suma tres controles a los seis
       secuenciales: con parada ordinaria, el handler sintético ya
       despachado conserva su socket y puede leer tras finalizar el
       hilo de aceptación (9/9). En una prueba independiente, un
       ``GET /ping`` válido pasó por el lector, el handler y el escritor
       productivos sobre TCP Linux, con adaptador de serialización JSON.
       Ese resultado no cubre la protección de una sesión sucesora.
       No acredita parada y arranque de UI concurrentes. El preflight
       verificó once fuentes y 12 referencias net48 fuera de línea;
       se conservaron 29 controles de disposición, sin generar EXE.
     - Verificar el parser HTTP y el listener TCP en Windows sin alterar
       el contrato. Loopback Linux sólo cubre el caso positivo de ping.
       La equivalencia del escritor no acredita esa separación ni
       el funcionamiento de WinForms en Windows.
       Con el EXE propio en Windows, abrir/cerrar la UI e iniciar/detener
       el listener; verificar una solicitud válida y el rechazo de una
       inválida, sin confundir respuesta HTTP con operación cumplida.
   * - Bridge: sesión, STOP y recursos
     - Stage 2 comprobó Late Segment y Deadline con controles
       portables en Windows; véase
       :doc:`/project-management/planning/execution-populations`.
       No probó el runtime net48 ni la sesión HTTP completa.
       Los casos ``SessionResponseCharacterization.cs`` y
       ``SessionSequenceCharacterization.cs`` son evidencia de
       caracterización, no prueba del EXE de este Sprint.
       ``BridgeSessionPolicy.cs`` separa predicados de STOP, epoch y SID:
       14 controles C# portables equivalentes.
       ``BridgeSessionRetirement.cs`` separa la decisión y desvinculación
       bajo bloqueo del retiro posterior. Los 16 controles portables
       conservaron su salida; no ejecutaron el cierre real del proceso.
       La caracterización del retiro del productor conservó ocho
       controles y agregó dos, de salida natural y excepción al
       terminar, mediante dobles (10/10); no terminó un proceso real.
       La rutina productiva de retiro también rechaza las épocas de
       admisión STOP y productor retiradas ante un sucesor con el
       mismo SID: diez controles preservados y dos dirigidos (12/12).
       La separación posterior de la liberación del productor conservó
       los mismos 12 resultados portables byte por byte, sin cambiar
       la propiedad, los límites del bloqueo ni el orden de limpieza.
       ``BridgeTempWorkspace.cs`` separa parte de la gestión del
       espacio temporal: dos controles equivalentes y 12 controles
       D02. El preflight resolvió 12 fuentes y 12 referencias net48
       sin conexión. No se usó el parser HTTP ni Windows.
       La verificación fuera de línea de Restore y ResolveReferences
       reunió siete fuentes y 12 referencias, sin generar el EXE.
     - Queda verificar la ejecución real del retiro y su limpieza
       en Windows. Falta contrastar también solicitudes HTTP productivas
       en curso y reinicio concurrente desde la interfaz.
       Abrir dos sesiones sucesivas; verificar
       que STOP de una no retire
       a la otra, que las respuestas tardías no mezclen sesiones y que el
       proceso, sus streams y recursos temporales efectivamente se liberen.
   * - Bridge: FFmpeg, audio y HLS
     - ``BridgeAudioMapping.cs`` y ``BridgeEncoderArguments.cs`` separan
       el mapeo de audio y la construcción de argumentos de FFmpeg en
       fuentes explícitas de MSBuild. Se mantiene el tipo parcial para
       conservar los consumidores existentes. Las pruebas C# 5 y la
       conversión sintética local no acreditan WinForms ni audio en Roku.
       ``BridgeFfmpegDiscovery.cs`` separa la búsqueda del binario:
       tres controles equivalentes con rutas de prueba, sin ejecutar
       FFmpeg ni cualificar su instalación en Windows.
       ``BridgeFfmpegLifecycle.cs`` separa la observación de la salida:
       tres controles equivalentes distinguen proceso retirado, código
       de salida vigente y código no disponible con dobles. No se
       ejecutó ni terminó un proceso FFmpeg en esos controles.
       Restore y ResolveReferences fuera de línea verificaron ocho
       fuentes y 12 referencias, sin construir el EXE.
       ``BridgeHlsReadiness.cs`` separa el predicado de preparación de
       playlist, con nueve controles C# 5 equivalentes antes y después.
       Después se corrigieron siete falsos positivos: la duración debe
       ser positiva y corresponder al segmento inicial esperado, no a
       un comentario u otra entrada. Pasaron los 17 controles locales.
       El productor C# habilita la escritura temporal de FFmpeg. Con
       FFmpeg 7.1.6 y entrada sintética en Linux se observó creación y
       cierre del temporal antes de moverlo al nombre definitivo. El
       endpoint HLS sólo sirve nombres M3U8 y TS: seis controles D02
       cubren, entre otros, rechazo de dos temporales antes de leer y
       respuesta M3U8 válida; cuatro controles separan el SID reutilizado.
       ``BridgeHlsFileReads.cs`` separa la lectura de listas y segmentos.
       En Linux, tras 32 lecturas repetidas quedaron cero descriptores
       del fixture y 32 en la variante que no los libera. Ocho controles
       D02 preservaron la propiedad y el acceso bajo STOP. El preflight
       exacto de Bridge resolvió nueve fuentes y doce referencias net48
       con Restore y ResolveReferences offline, sin construir el EXE.
       No demuestra entrega de extremo a extremo, política en NTFS ni
       separación del servicio HLS o del proceso.
       La repetición D03 en Linux usó argumentos productivos y material
       sintético: cuatro escenarios vigentes y cuatro contrastes
       históricos, con tres segmentos por escenario. No modificó el
       código ni acredita Windows, hardware o cualificación Roku.
       :doc:`/architecture/bridge` conserva los límites del diagnóstico.
     - Separar el ciclo de vida del proceso y el servicio HLS sin cambiar
       su contrato. En Windows, fijar binario y huella de FFmpeg; comprobar
       encoder efectivo y pista seleccionada con material sintético. Verificar
       playlist y segmentos de la sesión activa y cierre de HLS tras STOP.
       La capacidad anunciada no demuestra el encoder utilizado.
   * - Quality Gate y cualificación
     - Los controles de preparación se mantienen separados de la decisión
       de admisión. ``90d68237`` y su expediente son históricos; no hay
       candidato activo ni admisión de empaquetado.
     - Está suspendida la generación o actualización de propuestas y
       contratos de construcción hasta nueva instrucción de Dirección.
       Continúan los controles de ingeniería local sin alterar el Gate.
       Cuando corresponda, vincular resultados y huellas a revisión y
       acción exactas. Cualificar por separado el ZIP en Roku físico y el
       EXE en Windows por SHA-256, sin heredar otra campaña.

Antes de construir, ``sh build/roku/plan_package.sh check-authority OID
EVIDENCIA_JSON`` comprueba el Gate de empaquetado para esa revisión. Se
distinguen pruebas funcionales RED/GREEN, multimedia loopback y delta
reproducible; la política con ``admission: null`` rechaza el empaquetado. Un
PASS del Gate no sustituye la decisión explícita de Dirección. El plan
Desktop ``python -B build/desktop/crossbuild.py --revision OID --version
A.B.C`` es inerte y planifica sólo Bridge. La entrada es
``xupertv-desktop/bridge/XuperTvBridge.csproj`` (SDK/MSBuild, ``net48``),
sin ZIP Roku embebido y con cualificación Windows independiente.

El plan de Bridge 2.0.57 coteja 18 unidades de compilación en orden,
cada una con tamaño y SHA-256; no confunde ese inventario con las
12 referencias net48 que resuelve MSBuild. El ejecutable
``XuperTV-Bridge-2.0.57.exe`` no es un instalador ni sale del carril
de laboratorio Roku. La autorización de un ZIP Roku tampoco autoriza
compilar, entregar o publicar Bridge.

Después de la construcción expresamente autorizada, verifica el
ejecutable y su versión, conserva la huella y el recibo, y prueba en
Windows con .NET Framework 4.8, ``ffmpeg.exe`` verificado por separado y
medios sintéticos. La opción de conversión sólo se considera disponible
después de comprobar WinForms, producción HLS, recepción en Roku y
limpieza tras STOP. Consulta :doc:`/quality/windows-verification`.

Con la decisión de Dirección registrada, ejecuta la receta Roku así:

.. code-block:: sh

   sh build/roku/plan_package.sh package OID EVIDENCIA_JSON AUTH_JSON AUTH_SHA256 DESTINO

El Gate vincula el contrato AUTH_JSON a la acción, la revisión y su
SHA-256 adjudicado. Para la primera construcción, el contrato identifica
versión, perfil :literal:`owned-roku` e insumos exactos, con modo
:literal:`first_construction`; no exige un ZIP de referencia. La receta verifica
miembros y CRC y genera la huella observada. Una reconstrucción sí coteja
la huella previa. El nombre del destino deriva del manifest y debe ser
nuevo; no sustituyas la referencia física 2.0.56. La receta no adjudica
cualificación ni distribución.

El preflight Bridge debe completar Restore y ResolveReferences
sin red, con SDK 8.0.428, las referencias net48 1.0.3 verificadas y un
NuGet.Config sin fuentes externas. Conserva los caminos resueltos y
sus huellas antes de aprobar la compilación. En Linux, la ejecución con SDK 8.0.428 corrigió NuGet-Migrations
al definir un directorio ``XDG_RUNTIME_DIR`` privado y escribible
(0700), conforme a la guía oficial de Microsoft_. El preflight de 2.0.57
restauró con una fuente local vacía y resolvió 12 referencias del net48
fijado. Build, CoreCompile y CopyFilesToOutputDirectory permanecieron
bloqueados sin autorización. Este preflight no equivale a una ejecución
Windows ni acredita un EXE.

.. _Microsoft: https://learn.microsoft.com/en-us/dotnet/core/compatibility/core-libraries/11/named-mutexes-unix-default-scope

Al autorizar construcción, las salidas se conservan fuera de Git, en
``dist/``: ``XuperTV-Roku-<version>.zip``, ``build-manifest.json`` y
``checksums.sha256``, junto al ``XuperTV-Bridge-<version>.exe``.
El verificador activo exige exactamente las dos salidas y el manifiesto
en la cobertura de checksums:

.. code-block:: sh

   python -B build/verify_distribution.py dist --revision OID --repo RUTA_REPO

Registra versión, tamaño, SHA-256, OID, herramientas, dependencias y
resultados por salida. No crees un Installer de relleno. La comprobación
del objeto Git es local; un recibo consistente no acredita una autorización
ni funcionamiento nativo. Para el PE/CLR Bridge, usa
``python -B .agents/tools/desktop_check.py --bridge RUTA_EXE``.

Entrega versionada y cualificación
----------------------------------

El contrato ``build/distribution-layout.json`` reúne los dos productos
del Sprint. Bridge es un entregable separado y opcional **en operación**;
su cualificación no prueba ni condiciona la autonomía del canal. El
Installer Desktop no se entrega ni se cualifica como parte de este flujo.

* Antes de construir, fija la revisión de fuentes, versión adjudicada,
  pruebas del corte y resultado del Gate, y conserva la decisión
  explícita de Dirección. El plan de empaquetado Roku y el plan MSBuild
  Bridge no son pruebas de construcción; no generes ni distribuyas
  salidas en esta etapa.
* Tras una construcción autorizada, emite primero
  ``build-manifest.json`` y después ``checksums.sha256``. La lista cubre
  ambos distribuibles y el manifiesto, no se incluye a sí misma.
  Comprueba el recibo con el verificador anterior y el OID esperado.
  Mantén los archivos exactos en custodia versionada fuera de Git.
* Cualifica el ZIP en Roku físico mediante carga manual, registrando
  OID, versión, SHA-256, modelo y Roku OS, y los resultados por
  criterio. Comprueba inicio, catálogo y reproducción compatible sin
  Bridge. Cualifica el EXE Bridge de forma independiente en Windows
  con la misma identificación por recibo y sus pruebas net48. La
  inspección PE/CLR no sustituye estas ejecuciones.
* La decisión de entrega o publicación es posterior y separada de la
  verificación. No interpretes un Git Gate, una compilación o un recibo
  consistente como aprobación de distribución. No se requiere OTA.

Instalación, reemplazo y reversión manuales en Roku
---------------------------------------------------

La guía oficial de Roku_ documenta el Development Application Installer
en el navegador. Roku indica que sólo puede haber una aplicación de
desarrollo cargada a la vez; cargar otra sustituye la anterior. Esta guía
no autoriza una operación real.

Antes de una sesión autorizada, confirma modelo y Roku OS, versión,
OID y SHA-256 del ZIP entrante. Conserva un ZIP anterior ya adjudicado
con su recibo. La persona autorizada selecciona el ZIP verificado en
el Development Application Installer y registra si abre el canal.
Instalación, arranque, catálogo, reproducción y permanencia en el menú
son comprobaciones distintas.

Si se autoriza volver a la versión anterior, comprueba de nuevo su
SHA-256 y compatibilidad, y vuelve a cargar ese ZIP manualmente con el
mismo instalador oficial. Comprueba la revisión que abre y registra el
fallo y el resultado del retorno. No es una reversión automática ni
garantiza conservar datos locales; no requiere Installer Desktop,
Bridge u OTA.

En la distribución propia, el runtime debe usar los recursos del ZIP
cargado y no debe solicitar ni aplicar actualizaciones OTA del port
histórico. Ignorar un kit OTA previamente guardado no implica borrar
archivos ni preferencias del dispositivo. Este límite no impide las
operaciones de red autorizadas que forman parte del funcionamiento del canal.
Las referencias históricas en Git no son destinos de actualización vigentes.

.. _Roku: https://developer.roku.com/dev/docs/developer-setup

Retiro de referencias de la raíz
--------------------------------

El commit ``15c9f554`` retira las cuatro rutas raíz después del preflight
sin ellas. Sus identidades permanecen en el recibo
``.agents/workspace/build-engineering/runs/coord-legacy-root-retirement/receipt.json``.
El integrador admite únicamente la baja de esas rutas exactas cuando
existían en la base publicada y permanecen ausentes al final. Conserva
el bloqueo sobre incorporaciones, modificaciones, reintroducciones,
traslados y demás rutas restringidas. Dirección verificó 32/32 pruebas
en Windows/Git Bash y publicó la cadena hasta ``608e7050`` sin reescribir
la historia. Esa aceptación no autoriza construir ni distribuir productos.

El expediente del retiro debe identificar el commit anterior y el commit
que elimina las rutas. Debe comprobar que las comprobaciones de fuentes
funcionan sin los cuatro originales y que sus objetos siguen recuperables
desde Git, sin reescribir historia. La revisión anterior de referencia
``f36f6e55c7b4870d1217e74a16c17caf0f7f607f`` conserva estas rutas:

* ``XuperTV-Instalador.exe``
* ``XuperTV-Puente-PC.exe``
* ``XuperTV-v3-fixed.zip``
* ``XuperTV-vManguangua-fixed.zip``

La ausencia de estas rutas en una copia no acredita por sí sola un retiro
verificado. El retiro de las rutas históricas tampoco satisface el criterio
de publicación o sustitución funcional: siguen pendientes, por separado,
los distribuibles propios autorizados, su procedencia y la cualificación
aplicable. Los avisos de atribución de la raíz y del canal se conservan.

Registro histórico XPR-EXEC-02
------------------------------

Las instrucciones restantes documentan evidencia anterior al retiro, no
el flujo vigente. Las herramientas retiradas se conservan en Git en
be8bb8b59372c4b737f1e7587cbab1f64882c25f y en los cortes de sus recibos.
build/recover.sh usa el corte histórico seleccionado y no forma parte de
la admisión vigente.

XPR-EXEC-02 · WS19 a WS24. La versión experimental 2.0.50 combina
el SHA completo y el perfil. La evidencia se guarda en una revisión
posterior a la entrada que identifica.

.. image:: diagrams/build.svg
   :alt: Dos clones, validación del paquete integrado y comparación binaria

Recuperación desde objetos Git locales
--------------------------------------

Con los prerrequisitos de :doc:`/engineering/toolchain`, desde la raíz en Bash::

   # Adjudicar e instalar los lotes necesarios según toolchain.
   bash .agents/tools/bootstrap.sh --discover dotnet_and_net48
   # XPR_ACTIVATION y XPR_ACTIVATION_SHA256: valores adjudicados.
   source build/env.sh
   rev=977f4dad21ab4b706a2e883cf3ead0f6d82cc866
   bash build/recover.sh "$rev" optimized
   bash build/recover.sh "$rev" diagnostic

La recuperación usa un clon independiente del repositorio local, sin
consultar un remoto. Para preparar sólo las fuentes, añadir el argumento
``prepare`` después del perfil. No equivale a construir ni a validar
artefactos. Cada ejecución informa dónde conserva el clon y los resultados.
Verifica las ocho huellas de build/manifests del perfil seleccionado.
Para crear otro candidato desde una revisión limpia y confirmada::

   python3 -B build/candidates.py
   dir="dist/experimental/$(git rev-parse HEAD)-optimized"
   python3 -B build/candidates.py --check "$dir"
   python3 -B build/contracts.py "$dir"
   python3 -B build/reconcile.py "$dir" > /tmp/matrix.json

Usar --output con destinos nuevos en clones distintos y comparar con::

   python3 -B build/candidates.py --compare "$uno" "$dos"

Preparar clones independientes es responsabilidad del operador.
Comparar dos copias del mismo resultado carece de valor probatorio.

Resultados y alcance
---------------------

CC01–04, E01–04. :doc:`/engineering/provenance` identifica los cuatro originales
ART-001 a ART-004 en N1 individualmente. :doc:`/engineering/managed-inventory` inventaría
164 cuerpos y 8215 instrucciones. Se desensambló CIL sin convertir
métodos completos a C# ni ejecutar originales. Se desconoce el
compilador histórico exacto.

CC05–09, E05–07. research/runs/exec02/matrix.json compara A (fuentes
69e04d3 recompiladas con Roslyn actual y ZIP v3 de ese árbol), B
(binarios distribuidos) y C (optimizado). A añade atributos de versión
de prueba. Cada par muestra firmas compartidas con cuerpo coincidente
o normalizado equivalente, seguidas de las compartidas con cambios.
El JSON separa las altas y bajas.

.. csv-table::
   :header: Programa, A/B, A/C, B/C

   Puente, 14/25, 35/11, 12/27
   Instalador, 22/30, 45/12, 22/30

N2 es parcial. :doc:`/requirements/audio-selection` recupera el sondeo y la prioridad de
idioma conservando pistas adicionales. En B había un límite de cuatro
y grupos separados. Queda validar esa presentación. El instalador de C
deriva la versión del ZIP y conserva las correcciones de :doc:`/architecture/installer`.
Las firmas incluyen métodos generados. No prueban equivalencia funcional.

CC10–16, E08–13. build/profile.json selecciona C# 5, net48 y WinExe
AnyCPU. Se extraen blobs en privado. Se actualizan manifest y dos
etiquetas XML. El puente deja de anunciar v47 en el candidato. Ambos
títulos identifican el experimento. Se verifican las cadenas en PE.
El ZIP de 72 entradas usa DEFLATE 6, orden estable y fecha de 1980.
Cambian 16 rutas respecto a v3 y 11 respecto a Manguangua. En C los
dos nombres son alias de Channel.zip. El instalador integra sus
1481716 bytes bajo el nombre lógico XuperTV-v3-fixed.zip.

CC17–21, E14–16. Tres clones limpios de GitHub en rutas distintas
produjeron los mismos nueve archivos optimizados, incluidas evidencias.
Una segunda instalación del SDK reprodujo esos resultados. Dos
construcciones diagnostic coincidieron entre sí. Comparten el ZIP con
optimized y difieren en ambos PE al desactivar la optimización.
Se usó un mismo anfitrión Linux. El SBOM enumera referencias directas,
FFmpeg y Roku OS. Quedan dependencias transitivas sin fijar.
El manifiesto registra N3 al construir. La comparación posterior
acredita **N4 para Bridge.exe, Installer.exe, Channel.zip y cada
alias en ambos perfiles**. Véase también research/runs/exec02/diagnostic.json.

.. literalinclude:: ../../research/runs/exec02/reproducibility.json
   :language: json

CC22–25, E17 y E19. En el clon limpio 31 de 32 comprobaciones pasaron.
compare devolvió 1 por diferencias históricas del ZIP sin estampar.
Véanse outcomes.json, compare.log y status.json en research/runs/exec02.
Los once controles de contracts.log rechazaron nueve archivos alterados,
una entrada extra y un recurso diferente. :doc:`/architecture/transports`,
:doc:`/engineering/reach` y :doc:`/quality/experiments/lab` separan el relay de medios, la escucha y
los clientes. No se observó un túnel genérico en esos recorridos.

CC26, E18. N5 sigue abierto para todos los candidatos. Antes de N6
ejecutar los formularios en Windows aislado con servicios simulados,
verificar selección de paquete, cancelación, fallos, reproducción y
retiro de temporales. Validar el canal en simulación y preparar datos
sintéticos, registro de recursos y reversión para una prueba física
autorizada. N6 y N7 requieren decisión posterior. Se excluyen instalación,
distribución y OTA real. Faltan derechos de redistribución por verificar.

CC27–30, E20–21. Véanse :doc:`/project-management/dashboard-detail` y
:doc:`/quality/quality-detail`. Las huellas
identifican contenido. La autenticidad requiere una referencia confiable.

Candidatos tras las correcciones de recursos
--------------------------------------------

XPR-EXEC-03 conserva 977f4da como referencia experimental y selecciona
1d46b107e8f56407f8f8ebdc862860963d17285e para la siguiente validación.
Se mantiene 2.0.50 experimental. El SHA completo y el perfil distinguen
cada ejecución reproducible. Los dos perfiles de esta revisión alcanzan
N4 en Linux para el puente, el instalador, el canal y sus alias. Véanse
research/runs/exec03/optimized.json y diagnostic.json. En dos clones de
GitHub coincidieron los nueve archivos por perfil, incluida la evidencia.
No se publicó ninguno de los binarios. Desde un checkout actualizado::

   source build/env.sh
   rev=1d46b107e8f56407f8f8ebdc862860963d17285e
   bash build/recover.sh "$rev" optimized
   bash build/recover.sh "$rev" diagnostic
   python3 -B build/isolation.py

En cada directorio recuperado comprobar el instalador mediante
.agents/tools/installer_contracts.py con --candidate apuntando al directorio
y --identity al SHA seguido de -optimized o -diagnostic. La comparación
rechaza mezclar un candidato y la huella anterior. Los dos perfiles
pasaron 39 casos cada uno con recursos reales en un arnés .NET.
Los PE completos siguen sin probarse en Windows. Para el puente se
ensayaron cancelación, diagnósticos voluminosos y retiro de procesos.
Para el canal siguen pendientes la selección HLS y el reproductor real.
N5 permanece parcial en los tres.

El ensayo de aislamiento agrega al directorio temporal dos fuentes
inválidas o más, manifiestos falsos, ZIP inválidos y un EXE señuelo.
Compila con la lista explícita de fuentes y compara las salidas contra
las huellas independientes. El ZIP sólo toma las rutas de canal de
.agents/tools/packages.py. No se importa el workspace durante la construcción.

.. literalinclude:: ../../research/runs/exec03/isolation.log
   :language: text

Revalidación con identidad de sesión
-------------------------------------

XPR-EXEC-04. Para recuperar los dos perfiles y comprobar el resultado
desde un clon que contenga los nuevos manifiestos::

   source build/env.sh
   rev=8d59c27ed385af220010ad872e6efe502d9154a1
   bash build/recover.sh "$rev" optimized
   bash build/recover.sh "$rev" diagnostic

Usar la carpeta informada para cada perfil. En dist/experimental se
puede omitir --folder si ya se generó el candidato en la ruta normal::

   python3 -B .agents/tools/qualification.py --profile optimized --folder "$optimizado"
   python3 -B .agents/tools/qualification.py --profile diagnostic --folder "$diagnostico"

Dos clones independientes produjeron nueve archivos idénticos por perfil.
Las comparaciones de los cinco entregables figuran en optimized.json y
diagnostic.json bajo research/runs/exec04. N4 se mantiene para canal,
alias y ambos PE en Linux. N5 sigue parcial. La prueba del canal ejecuta
el módulo del ZIP en brs. La del instalador usa el recurso de cada PE en
un arnés. El puente se ensayó por métodos con sesiones concurrentes y
productores locales. Faltan los formularios en Windows y el reproductor
de Roku. Las versiones experimentales 2.0.50 se distinguen por SHA y perfil.

.. literalinclude:: ../../research/runs/exec04/qualification.log
   :language: text

Candidatos con proxy TS y duración
------------------------------------

XPR-EXEC-05 conserva 2.0.50 experimental. La identidad incluye revisión y
perfil. La pareja inicial de b747458 precede al ajuste del reloj.
Desde dos clones independientes se compararon todos los archivos por perfil,
los 76 miembros del ZIP, XML y scripts de ambas tareas, recurso del instalador
y alias. Por perfil pasaron 46 ventanas y 39 pruebas del instalador.
Los rechazos de los registros contracts son alteraciones deliberadas.
Tras aprovisionar según :doc:`/engineering/toolchain` ejecutar::

   rev=9b99313eb59e4a379f64b201be2e922e60f0bf67
   bash build/recover.sh "$rev" optimized
   bash build/recover.sh "$rev" diagnostic

Un tercer clon en 5795734 recuperó ambos perfiles. research/runs/exec05
conserva recovery.log, optimized.json, diagnostic.json y los resultados
de los 50 controles sobre la entrada final. Pasaron 49. compare devolvió
1 por las diferencias históricas. N4 en Linux x86-64. N5 pendiente.
Sólo se detectaron Microsoft.NETCore.App y Microsoft.AspNetCore.App
8.0.34, sin Windows nativo ni Windows Forms de .NET Framework 4.8.
No se hallaron Wine ni Mono. Faltan formularios, procesos en Windows,
entrega de eventos y reproducción física en Roku.

Ingeniería inversa y build declarativo
--------------------------------------

coord-0014 amplía explícitamente la investigación a la recuperación
integral del proceso de construcción de ART-001 a ART-004. Las cadenas,
perfiles, tareas BLD01--BLD07 y criterios de comparación se documentan
en :doc:`/engineering/build-engineering`. No se modifica el procedimiento histórico
ni se declara un nuevo N4; la vía MSBuild es candidata independiente.


Nota de cualificación XPR-TSK-ASIS-Q01-02
-----------------------------------------

Distinguir check-only (sin copia), CLI (staging previo) y API directa (ruta mutable en la referencia activa). La secuencia experimental no reemplaza el flujo efectivo.

Referencia: ``XPR-TSK-ASIS-Q01-02``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.


Nota de cualificación XPR-TSK-ASIS-Q02-01
-----------------------------------------

Los dos perfiles registran cinco artefactos cada uno: Channel.zip, dos aliases, Bridge.exe e Installer.exe. No se regeneró ninguno en ASIS-0001.

Referencia: ``XPR-TSK-ASIS-Q02-01``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.

Identidad visual de Roku
-----------------------

Los recursos propios del canal usan la marca de referencia
`images/jglcustoms_logo.png` y la combinación de blanco, azul oscuro
y cian de `images/ui_rail_identity_fhd.png`. Las dos referencias quedan
intactas. Los siete archivos derivados conservan sus nombres, formatos
y dimensiones; no cambian las referencias activas de SceneGraph.
HD y FHD representan el mismo diseño. Se reserva la parte inferior
del arranque para el indicador y su texto.

La paleta aprobada usa ``#081321`` para el fondo, ``#101F38`` para
las superficies y ``#174D76`` con texto blanco para los controles
seleccionados. Los acentos usan ``#39BBFF`` y el texto ``#A4DEFF``.
Se conservan los colores semánticos de estado. Las comprobaciones locales
no acreditan la interfaz en Roku físico; LAB-0004 permanece intacto.

Para regenerar sólo los recursos en un directorio nuevo de revisión,
usa Python, Inkscape y el ejecutable ``convert`` de ImageMagick::

    python3 -B build/roku/branding/render_assets.py /tmp/xpr-brand-review

El diseño utiliza vectores para fondos, acentos y encuadres. La marca
se incorpora desde su archivo original, sin recolorearla. Se verificó
la exportación local con Inkscape 1.4 e ImageMagick 7.1.1-43.
Para verificar decodificación, dimensiones, transparencia, paleta y
fondo del aviso en los recursos versionados, usa Pillow en este
control local::

    python3 -B -m unittest discover -s build/roku/branding

Estos útiles no forman parte del canal ni se requieren para construir
el ZIP. No sustituyen una revisión física del menú o del arranque.
