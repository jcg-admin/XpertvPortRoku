# Python rastreado en tests/roku

Revisión: `aa05e975f379a530308d76c42055a58ccae10047`; archivos: 60.

| Ruta | Clase | Propósito | Consumidores por ruta exacta | Destino propuesto |
|---|---|---|---:|---|
| tests/roku/catalog_timeout/replay.py | historical_replay_dual_mode | Extrae las rutinas ejecutables reales del ZIP o del directorio productivo. | 1 | .agents/tools/roku/replay/catalog_timeout/replay.py |
| tests/roku/catalog_timeout/replay_parser.py | historical_replay_dual_mode | Repite el parser existente con escenas inertes y códigos de sesión ficticios. | 1 | .agents/tools/roku/replay/catalog_timeout/replay_parser.py |
| tests/roku/catalog_timeout/replay_transport.py | historical_replay_dual_mode | Repite XuperTask con reloj/transferencias falsos; conserva sus ramas reales. | 1 | .agents/tools/roku/replay/catalog_timeout/replay_transport.py |
| tests/roku/live_watch/replay.py | historical_replay_dual_mode | Prueba el plazo de buffering productivo sin Roku ni espera real. | 1 | .agents/tools/roku/replay/live_watch/replay.py |
| tests/roku/native/campaign.py | native_host_tool | Ejecuta una matriz de teclas supervisada y emite evidencia sin datos crudos. | 0 | .agents/tools/roku/native/campaign.py |
| tests/roku/native/catalog.py | native_host_tool | Matriz versionada de expectativas por caso, separada de secuencias locales. | 0 | .agents/tools/roku/native/catalog.py |
| tests/roku/native/ecp.py | native_host_tool | Cliente ECP LAN limitado a un equipo de prueba y a rutas oficiales previstas. | 0 | .agents/tools/roku/native/ecp.py |
| tests/roku/native/evaluate_live_profile.py | native_host_tool | Compila en un directorio temporal el perfil aislado derivado de 0004. | 0 | .agents/tools/roku/native/evaluate_live_profile.py |
| tests/roku/native/installer.py | native_host_tool | Cliente LAN para el instalador de desarrollo; no borra ni reintenta. | 0 | .agents/tools/roku/native/installer.py |
| tests/roku/native/lab_signals/verify.py | receipt_sensitive_host_tool | Verifica señales opt-in de la aplicación completa, sin crear un paquete. | 1 | .agents/tools/roku/native/lab_signals/verify.py |
| tests/roku/native/lifecycle.py | native_host_tool | Clasifica evidencia de Home existente sin enviar teclas ni inferir desinstalación. | 0 | .agents/tools/roku/native/lifecycle.py |
| tests/roku/native/live_causes/stage.py | receipt_sensitive_host_tool | Prepara sólo en staging las marcas causales del LAB original; no empaqueta. | 1 | .agents/tools/roku/native/live_causes/stage.py |
| tests/roku/native/live_profile/position_info_stage.py | receipt_sensitive_host_tool | Compone el observador LAB opt-in; no crea ZIP ni escribe el perfil base. | 0 | .agents/tools/roku/native/live_profile/position_info_stage.py |
| tests/roku/native/monitor.py | native_host_tool | Observa el canal instalado mientras Dirección navega; no envía teclas. | 0 | .agents/tools/roku/native/monitor.py |
| tests/roku/native/provenance.py | native_host_tool | Valida el ZIP y su comprobante Git antes de contactar al dispositivo. | 0 | .agents/tools/roku/native/provenance.py |
| tests/roku/native/run_brs_replay.py | native_host_tool | Repite de forma local el oráculo puro de telemetría con el ZIP exacto. | 0 | .agents/tools/roku/native/run_brs_replay.py |
| tests/roku/native/run_native.py | native_host_tool | Ejecuta la matriz de desarrollo únicamente desde una LAN autorizada. | 0 | .agents/tools/roku/native/run_native.py |
| tests/roku/native/telemetry.py | native_host_tool | Captura sólo campos permitidos; un original de consola nunca se persiste. | 0 | .agents/tools/roku/native/telemetry.py |
| tests/roku/native/test_campaign_continuity.py | host_tool_test | Prueba que el avance no atraviesa muestras perdidas de Video. | 0 | .agents/tools/roku/native/test_campaign_continuity.py |
| tests/roku/native/test_console_partial.py | host_tool_test | Un JSON descartado no debe interrumpir la captura posterior. | 0 | .agents/tools/roku/native/test_console_partial.py |
| tests/roku/native/test_installer.py | host_tool_test |  | 0 | .agents/tools/roku/native/test_installer.py |
| tests/roku/native/test_lab_pair.py | host_tool_test | Prueba controles que detectan mutaciones del par LAB C06. | 0 | .agents/tools/roku/native/test_lab_pair.py |
| tests/roku/native/test_lab_signals.py | host_tool_test | Prueba que el colector no retiene parámetros privados ni adjudica Home. | 0 | .agents/tools/roku/native/test_lab_signals.py |
| tests/roku/native/test_lifecycle.py | host_tool_test | Ejercita exclusivamente respuestas de monitor sintéticas. | 0 | .agents/tools/roku/native/test_lifecycle.py |
| tests/roku/native/test_lifecycle_report.py | host_tool_test | Reproduce el reporte del monitor mediante un transporte simulado. | 0 | .agents/tools/roku/native/test_lifecycle_report.py |
| tests/roku/native/test_live_causes.py | host_tool_test | Prueba marcas causales y límites sin red ni dispositivo. | 0 | .agents/tools/roku/native/test_live_causes.py |
| tests/roku/native/test_live_trace.py | host_tool_test | Casos sintéticos del revisor de evidencia LAB, sin dispositivo. | 0 | .agents/tools/roku/native/test_live_trace.py |
| tests/roku/native/test_monitor_attempt.py | host_tool_test | Una marca de intento impide sumar posiciones de distintos orígenes. | 0 | .agents/tools/roku/native/test_monitor_attempt.py |
| tests/roku/native/test_monitor_capture.py | host_tool_test | Prueba la salida JSON/JUnit del monitor sin conexiones ni reloj real. | 0 | .agents/tools/roku/native/test_monitor_capture.py |
| tests/roku/native/test_native.py | host_tool_test | Prueba estados, privacidad y recuperación sin Roku ni red. | 0 | .agents/tools/roku/native/test_native.py |
| tests/roku/native/test_product_pair.py | host_tool_test | Verifica el delta productivo y los rechazos de contaminación LAB. | 0 | .agents/tools/roku/native/test_product_pair.py |
| tests/roku/native/test_timeline.py | host_tool_test | Pruebas de cronología local sin acceso a Roku, vídeos ni red. | 0 | .agents/tools/roku/native/test_timeline.py |
| tests/roku/native/timeline.py | receipt_sensitive_host_tool | Resume observaciones de ECP sin inferir continuidad entre muestras. | 0 | .agents/tools/roku/native/timeline.py |
| tests/roku/native/verify_lab_pair.py | receipt_sensitive_host_tool | Comprueba ZIP LAB C06 y su reversión 0004 sin conectar con Roku. | 0 | .agents/tools/roku/native/verify_lab_pair.py |
| tests/roku/native/verify_live_trace.py | native_host_tool | Revisa únicamente el alcance de una traza saneada LAB C06 ya capturada. | 0 | .agents/tools/roku/native/verify_live_trace.py |
| tests/roku/native/verify_product_pair.py | receipt_sensitive_host_tool | Verifica sin red las identidades y diferencias productivas 0004–0005. | 0 | .agents/tools/roku/native/verify_product_pair.py |
| tests/roku/native_lan/build_channel.py | custodied_lab | Empaqueta fuentes diagnósticas; no hace sideload ni comunica con el Roku. | 0 | .agents/tools/roku/labs/native_lan/build_channel.py |
| tests/roku/native_lan/pack_roku_results.py | custodied_lab | Empaqueta un acta Roku y bitácoras, sin conceder aceptación automática. | 0 | .agents/tools/roku/labs/native_lan/pack_roku_results.py |
| tests/roku/native_lan/serve_lan.py | custodied_lab | Sirve sólo fixtures congelados a un cliente IPv4 privado explícito. | 0 | .agents/tools/roku/labs/native_lan/serve_lan.py |
| tests/roku/native_lan/verify_server.py | custodied_lab | Verifica rutas y rangos con un servidor efímero exclusivamente loopback. | 0 | .agents/tools/roku/labs/native_lan/verify_server.py |
| tests/roku/native_lan_followup/build_channel.py | custodied_lab | Empaqueta fuentes diagnósticas; no hace sideload ni comunica con el Roku. | 0 | .agents/tools/roku/labs/native_lan_followup/build_channel.py |
| tests/roku/native_lan_followup/build_pair.py | custodied_lab | Construye un par HLS que difiere sólo en la señalización/transporte AAC. | 0 | .agents/tools/roku/labs/native_lan_followup/build_pair.py |
| tests/roku/native_lan_followup/pack_roku_results.py | custodied_lab | Empaqueta un acta Roku y bitácoras, sin conceder aceptación automática. | 0 | .agents/tools/roku/labs/native_lan_followup/pack_roku_results.py |
| tests/roku/native_lan_followup/serve_lan.py | custodied_lab | Sirve sólo fixtures congelados a un cliente IPv4 privado explícito. | 0 | .agents/tools/roku/labs/native_lan_followup/serve_lan.py |
| tests/roku/native_lan_followup/verify_kit.py | custodied_lab | Verifica el conjunto exacto de bytes incluido en el kit de Dirección. | 0 | .agents/tools/roku/labs/native_lan_followup/verify_kit.py |
| tests/roku/native_lan_followup/verify_range.py | custodied_lab | Contrasta los bytes servidos y la reconstrucción TS en loopback. | 0 | .agents/tools/roku/labs/native_lan_followup/verify_range.py |
| tests/roku/native_lan_followup/verify_server.py | custodied_lab | Verifica rutas y rangos con un servidor efímero exclusivamente loopback. | 0 | .agents/tools/roku/labs/native_lan_followup/verify_server.py |
| tests/roku/product_tasks_lan/lab.py | custodied_lab | Genera ZIP local o sirve dos fixtures por IP privada explícita. | 0 | .agents/tools/roku/labs/product_tasks_lan/lab.py |
| tests/roku/product_tasks_lan/pack_results.py | custodied_lab | Empaqueta bitácoras y resultados manuales; no los adelanta ni los valida físicamente. | 0 | .agents/tools/roku/labs/product_tasks_lan/pack_results.py |
| tests/roku/product_tasks_lan/verify_local.py | custodied_lab | Pruebas HTTP sólo loopback y parser/PTS reales con slices de fixture. | 0 | .agents/tools/roku/labs/product_tasks_lan/verify_local.py |
| tests/roku/run_hls_loopback.py | active_loopback_runner | Regresión de manifiesto productivo con HTTP real y MPEG-TS sintético. | 2 | .agents/tools/roku/run_hls_loopback.py |
| tests/roku/run_http_codec.py | active_host_runner | Transfiere MPEG-TS real por HTTP y clasifica los bytes en BrightScript. | 1 | .agents/tools/roku/run_http_codec.py |
| tests/roku/run_live_source_probe.py | active_host_runner | Caracteriza la ruta Live de una aplicación Roku verificada, sin red. | 0 | .agents/tools/roku/run_live_source_probe.py |
| tests/roku/run_portal_loopback.py | active_host_runner | Ejercita respuestas HTTP de un Portal ficticio y callbacks productivos. | 1 | .agents/tools/roku/run_portal_loopback.py |
| tests/roku/run_product_probes.py | active_host_runner | Ejecuta regresiones dirigidas desde sus archivos productivos. | 2 | .agents/tools/roku/run_product_probes.py |
| tests/roku/run_renewal_ownership_probe.py | active_host_runner | Prueba callbacks de renovación sin iniciar Portal ni OTA. | 1 | .agents/tools/roku/run_renewal_ownership_probe.py |
| tests/roku/run_session_stale_probe.py | active_host_runner | Prueba transición de sesión sin iniciar Portal ni OTA. | 1 | .agents/tools/roku/run_session_stale_probe.py |
| tests/roku/run_startup_isolated.py | active_host_runner | Ejecuta exclusivamente estado de arranque; no incluye código de transporte. | 1 | .agents/tools/roku/run_startup_isolated.py |
| tests/roku/run_subtitle_loopback.py | active_host_runner | Ejercita subtítulos sintéticos por HTTP local y render por posición. | 2 | .agents/tools/roku/run_subtitle_loopback.py |
| tests/roku/run_vod_duration_owner.py | active_host_runner | Comprueba el callback de duración, sin alterar el ejecutor Portal custodiado. | 0 | .agents/tools/roku/run_vod_duration_owner.py |
