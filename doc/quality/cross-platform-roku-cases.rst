Casos de referencia adaptados a Roku
====================================

Dirección identificó casos en Hydra webOS 3.1.182 y patrones en
Windows, Jixen, macOS e Hisense. Los nombres de pruebas webOS sirven
como índice de escenarios; no son resultados ni se ejecutaron contra
Roku. En el cotejo de Dirección, macOS y webOS comparten 215 de 225
rutas comunes byte por byte e Hisense declara una derivación de webOS.
Se tratan como variantes de una familia, no como cinco corroboraciones
independientes. No se importan sus clientes, servicios ni datos.

Matriz de correspondencia
-------------------------

Los ejecutores de la tabla están bajo build/roku-only/, salvo donde se
indica otra ruta. Las pruebas con dobles ejercen rutinas propias; las
de lazo local verifican medios sintéticos con FFmpeg. Ninguna sustituye
ejecutar el nodo Video en Roku físico.

.. list-table::
   :header-rows: 1
   :widths: 29 42 29

   * - Caso referido por Dirección
     - Verificación Roku
     - Límite pendiente
   * - live-start-watch
     - node/run_live_startup_recovery.mjs y
       node/run_live_recovery_transition.mjs. Un observador rechazado
       cierra el relevo en vez de dejarlo pendiente.
     - Tiempo real al primer cuadro y sonido.
   * - live-freeze-report
     - tests/roku/native/test_live_trace.py verifica continuidad,
       huecos y atribución de señales en trazas sintéticas.
     - Probar imagen congelada con estado playing en el dispositivo.
       Una etiqueta o una pausa de eventos no basta.
   * - live-source-gap
     - node/run_manifest_gap_refresh.mjs y node/run_warm_live_terminal.mjs
       cubren ventanas con huecos y rutas autorizadas.
     - Secuencia de eventos, imagen y audio en el equipo.
   * - live-segment-resume
     - hls/run_direct_media.mjs verifica 48, 24 y 48 cuadros en HLS/TS:
       segmento presente, HTTP 404 y restauración con SHA y PTS iguales.
     - La restauración usa un sondeo nuevo, no el mismo nodo Video.
   * - live-409-diagnostics
     - Un HTTP 409 sintético se presenta como conflicto HTTP,
       distinto de falta de conexión o cuerpo inválido.
     - No se acreditó un conflicto de sesión específico del proveedor
       ni se cambió la política de reintentos o recuperación.
   * - live-replaced-channel-scenario
     - node/run_live_channel_notice.mjs y
       node/run_live_warm_origin_retry.mjs comprueban el rechazo de
       avisos retirados con fuentes y eventos controlados.
     - Falta el orden de SceneGraph en el dispositivo.
   * - section-shelf
     - node/run_vod_partial_page.mjs y node/run_search_result_owner.mjs
       cubren propiedad, paginación y conservación. Una fila de
       restricción malformada no descarta sus hermanas válidas.
     - Catálogo, foco y alcance de datos autorizados en Roku físico.
   * - vod-decode-reopen
     - node/run_direct_vod_retry.mjs y node/run_vod_watchdog.mjs ejercen
       retiros, selección y movimientos del intento vigente.
     - Imagen/audio después de reabrir y saltar en el dispositivo.
   * - vod-failure-log
     - Reutilizar la cronología depurada y los códigos VOD; verificar
       etapas sin guardar URL, títulos, cuentas ni encabezados.
     - No se incorporó un nuevo registro circular en este incremento.
   * - real-duration
     - node/run_vod_duration_owner.mjs y node/run_vod_duration_revoke.mjs
       verifican el dueño del dato de duración.
     - Duración real conforme al contenedor, pista y dispositivo.
   * - support-report
     - node/run_portal_setup_ownership.mjs distingue respuesta inválida
       de falta de conexión sin alterar la política de reintentos.
     - Confirmar diagnósticos con proveedor autorizado y datos mínimos.
   * - player-menu
     - node/run_player_menu_rows.mjs y node/run_live_remote_navigation.mjs
       verifican opciones y modo de navegación.
     - Foco, orden y apariencia nativos con control remoto.

Aplicación de los patrones
--------------------------

Se preservan los límites existentes de catálogo, sesión, transporte
y reproducción. La renovación conserva al dueño de la solicitud;
la selección multimedia no transforma un rechazo en una ruta
alternativa de acceso. Registrar inicio efectivo requiere movimiento
bajo el mismo intento tras cualquier salto y, para aceptación física,
cuadro y sonido. Los flujos de Windows y Bridge siguen separados de
Roku autónomo. No se incorpora un proxy de otra plataforma.

El siguiente paso es verificar comportamiento físico en una revisión
y ZIP admitidos: inicio y cambio de canal, pérdida y retorno de un
segmento, reanudación VOD y navegación. La matriz complementa
:doc:`recovery-verification` y no autoriza construcción o instalación.
