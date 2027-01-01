.. _xpr-requirements-traceability:

====================
Trazabilidad inicial
====================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

.. note::

   La recepción :doc:`Windows Stage 1/2 </project-management/planning/execution-populations>`
   se aplica al contexto de D02/R02 y C06 como evidencia suplementaria
   de alcance. No identifica una verificación individual de requisitos:
   no se agrega una relación VERIFIES ni se amplía la cobertura de esta
   matriz.

Relaciones propuestas siguiendo :doc:`/knowledge-base/traceability/semantic-relations`. Los localizadores se refieren a autoridades de detalle preservadas.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Requisito
     - Realización identificada
     - Verificación
     - Fuente
   * - REC-01
     - MaybeLoadMoreVod / OnVodPageResp
     - F-01, nueve casos de catálogo
     - :doc:`/analysis/catalog`
   * - REC-02
     - OnCategoriesResp / OnRenewActive
     - F-02
     - :doc:`/analysis/catalog`
   * - REC-03
     - ScanAndPatchChunk / campos Task
     - T06/T07; AS01–AS04 caracterizaciones
     - :doc:`/architecture/ts-proxy`
   * - REC-04
     - ReadVodRange
     - H04/H12/H13
     - :doc:`/architecture/duration`
   * - REC-05
     - Admisión legacy Bridge
     - F04
     - :doc:`/architecture/session-race`
   * - REC-06
     - CheckGitHubUpdate y validación
     - D04 inc-0014; inc-0015 reportado
     - :doc:`/architecture/desktop-delta`

La evidencia de las últimas entregas está en :doc:`/quality/qualification-register`. La cobertura de esta matriz es seis requisitos candidatos, no cobertura de todas las rutinas.


Revisión documental de linaje por criterio
-----------------------------------------

Usa el mismo registro para recorrer necesidad y fuente, requisito y
criterio observable, diseño que lo realiza, caso con su oráculo,
evidencia por revisión y entorno, y decisión de la autoridad. Ante
un cambio, comprueba los vínculos afectados en ambos sentidos.
``DERIVES_FROM`` conserva la procedencia; ``REALIZES`` identifica la
implementación; ``EVIDENCES`` vincula un resultado; ``VERIFIES`` se reserva
al criterio que el oráculo cubre en su entorno. Un enlace al expediente
no demuestra por sí solo que se ejecutó el caso.

Verificar que el requisito esté claro y validar que responda a la
necesidad son revisiones distintas; ninguna convierte la autorización
del requisito en aceptación del producto. Conserva el responsable,
la condición esperada, lo observado, los límites y la siguiente
comprobación. Si esa comprobación no se ejecutó, registra ``NOT_RUN``.

Primer lote para revisión: REC-01 y REC-02. Ambos siguen siendo
candidatos recuperados. Para REC-01, F-01 separa respuesta inválida,
falta de tarea y respuesta tardía; para REC-02, F-02 distingue
renovación vigente de los casos que no deben repetir la consulta.
En ``623890ec``, ``research/runs/catalog.log`` conserva la postimagen:
líneas 12–15 para F-01 y 16–20 para F-02, con SHA-256
``b6b15c664f130876b3984a737808e82dc886d9784d9b32a833538f94ce331c7d``.
Confirma los oráculos contra :doc:`/analysis/catalog` antes de
adjudicar cobertura individual; el modelo no observa Portal ni Roku.

El requisito autorizado ``XPR-REQ-TOBE-ROKU-AUTONOMY`` conserva una
identidad y criterios distintos en :doc:`functional-requirements`.
No hereda el resultado del lote REC. Como siguiente revisión, contrasta
el criterio de operación sin Bridge con el caso negativo de ausencia
de solicitud Desktop y distingue la observación sintética del resultado
físico, que no se declara obtenido para ese criterio por este lote.

El método toma como referencia el candidato es-MX de BABOK v3:
ciclo de vida (§5.1–5.5), verificación y validación (§7.2–7.4),
evaluación (§8) y criterios y backlog (§10.1–10.2). Se revisaron
la estructura completa y pasajes dirigidos, no una lectura línea por línea.

Nota de cualificación XPR-TSK-ASIS-Q03-01
-----------------------------------------

CC08, CC19 y CC34 permanecen parciales: XML y referencias literales se verifican por revisión; aislamiento de compilación y activación legacy conservan sus límites.

Referencia: ``XPR-TSK-ASIS-Q03-01``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.

Vínculo del requisito autorizado con la evidencia de composición
----------------------------------------------------------------

Para la revisión de fuentes ``bb6163d95589e973b64990cfd47fb166c1a6cde4``,
conservar la relación O1 → XPR-REQ-TOBE-ROKU-AUTONOMY →
UC-01/UC-02 → C05/C06 en el registro estructurado existente. Las
fuentes de ejecución distinguen:

* ``build/ci/roku_verify.sh``: compilación app/lib independiente,
  proyección plana de desarrollo y control de arranque con dobles.
  No se atribuye cobertura física a ese resultado.
* ``build/roku/embedded_library_build.py`` y
  ``build/roku/embedded_host_build.py``: recetas que distinguen
  archivo interior, archivo anfitrión y evidencias de cada fase;
  requieren carril privado y compuertas vigentes. Su existencia no
  confirma ejecución ni autoriza instalación o publicación estable.
* ``research/media``: investigación aislada; no se suma a la evidencia
  de los criterios nativos ni se incluye como insumo de LAB-0010.

Conservar las huellas, revisiones y resultados en sus registros de
evidencia originales. No se modifica el estado de aceptación de
C05/C06, los criterios de autonomía ni BLD07 por esta conciliación.

Conciliación del rediseño integral Dirección v1.0.0
--------------------------------------------------

Mapa inicial de las 27 etiquetas de verificación de la sección 12 del
despacho de Dirección del 29 de diciembre de 2026; corte de lectura
77b7ad0afce61c1a2c8ca25da8bc3e497693b016. No son IDs nuevos de RTM.
Cada clave pertenece al backlog modular vigente, con su PBI y tarea padre
ya registrados. El propietario formal es XPR-COORD-01 según ese registro;
la especialidad indicada es el carril propuesto, no una reasignación.
Los criterios TO-BE requieren adjudicación independiente.

LAB-0011 conserva PASS físico parcial de instalación/arranque y los fallos
comunicados por Dirección. LAB-0012: fuentes 2629b7a4, herramientas 06d7791b,
cuatro admisiones, host 10/lib 123, 62 GREEN/3 RED esperados, 402 controles
y replay 362/362. PR 33 integrado en develop 3f5cf6c8; VM NOT_RUN y
aceptación física pendiente. Los commits posteriores de progreso, controles,
sinopsis y último canal no se atribuyen al instalable LAB-0012. Véase
:doc:`/engineering/ci-cd` y :doc:`/quality/qualification-register`.

Inventario privado de la sesión: 14 nombres base solicitados, 13
localizados y 14 archivos WEBP (una copia de nombre repetido cuya
identidad no se supone igual). Uno permanece ausente tras dos búsquedas.
La lectura de píxeles de evidencia física seleccionada no fue autorizada
por el alcance de acceso; sólo se cotejó metadato. Los conceptos visuales
se revisaron por separado; no equivalen a evidencia física. Los fallos
se atribuyen al reporte de Dirección, no a una inspección de píxeles.

Clasificación AS-IS por inspección y evidencia local previa o fallo físico
reportado, no nueva campaña ejecutada. Se descartan autoplay al foco,
controles sin destino, búfer/porcentaje inventados y Bridge obligatorio,
según la autorización; no se descarta el objetivo funcional si requiere
una alternativa soportada.

Conciliación de Dirección, 30 de diciembre de 2026: se inspeccionaron
las 27 etiquetas del despacho v1.0.0 contra la referencia integrada
5f79d730fea95788e2391b26ed7e2b5cee0ab5d5 (PR37–39) y su
planificación inmediata 33adbf2c. Los OID del corte integrado citados
en la tabla se comprueban en develop; los antecedentes de informes
con otra identidad Git se conservan como referencias históricas, no
como pines de admisión. Las pruebas dirigidas se vinculan
por alcance, no se proclama una nueva campaña ejecutada por esta
revisión documental. La integración reconocida de Dirección no
equivale a aceptación. En todas las filas, aceptación pendiente;
la física posterior permanece NOT_RUN salvo los antecedentes de
LAB-0011, conservados como observaciones históricas. LAB-0013 no
seleccionado, ni construido ni admitido. Las verificaciones sólo
posibles en dispositivo no impiden construir una vez cumplidos los
P0 de implementación técnicamente ejecutables y los gates vigentes.

Adjudicación Dirección (despacho del 30 de diciembre, 158 líneas):
PR40 integrado en 09732356 y PR42 integrado en
3cb2b7b7e86c937b8b6d2c56dea659f17e434deb con CI hospedada PASS
confirmada por Dirección. La columna de integración distingue
PR40 (acreditación del merge; la CI no prueba el criterio físico),
PR42 (merge y CI hospedada), PR43 (fuente 9935be4b, merge
e5d51fe8362686822d05c401f00de60effcfed08, árbol idéntico a fuente,
24 commits preservados y CI hospedada 52698790107 PASS) y cuarto local (9d373b48,
POST a7f48f57, verificación combinada/hosted pendiente).
Los resultados dirigidos y compilaciones son de los cortes
identificados en las filas o sus antecedentes; no se atribuye
automáticamente la totalidad de CI a cada recorrido. Las pruebas
visuales disponibles son arneses de geometría, proyección y foco
simulados, no capturas nuevas ni certificación del televisor.
La revisión visual AS-IS/TO-BE integral se coordina por separado
con SceneGraph y Quality; se preserva evidencia física parcial
LAB-0011 y los laboratorios 0010–0012 permanecen inmutables.
Las pruebas que requieren un ZIP admitido no bloquean la
construcción tras completar P0 ejecutables, verificar el corte
y aprobar sus gates; instalación y aceptación de LAB-0013 son
decisiones independientes y todavía no otorgadas.

.. list-table:: Etiquetas del despacho y disposición por alcance
   :header-rows: 1
   :widths: 8 10 14 13 22 16 17

   * - Etiqueta / prioridad
     - Implementación al corte
     - Clave / especialidad
     - Evidencia y TO-BE
     - Prueba dirigida y residual
     - Componentes y corte de integración
     - Visual, físico y siguiente acción
   * - UX-01 / P0
     - parcial
     - startup-remote-config-boundary / App/Network
     - Bootstrap/error local; LAB0011 instalación y arranque parciales. Inicialización técnica y recuperación proveedor/red sin login propio, espera indefinida ni acceso no autorizado.
     - PR39 integrado; 1fa48b5a/93ea519d locales integrados en 089ab233: setup31/31, terminal14/14, registro6+1 y arranque frío14/14 sin login interactivo. Renovación/reintento de migración técnicos. Falta recorrido pérdida/restablecimiento de red/proveedor real y estados físicos NOT_RUN. f81e63f6 restablece demora inicial tras activación Portal exitosa del dueño; una caída independiente no hereda el tope del ciclo anterior. RED18P2F→20/20.
     - BootstrapScene (app), MainScene, PortalSessionState, PortalRetrySchedule. 1fa48b5a/93ea519d → PR40. MainScene f81e63f6 → séptimo local.
     - LoadingIndicator y bootstrap: estado proyectado local, no captura nueva. App/Network/Portal: ensayar pérdida/restablecimiento y recuperación por etapa sin login. LAB0011 PASS parcial, sucesor físico NOT_RUN. Portal/Network: comprobar dos cortes separados y recuperación real del dueño; red/físico NOT_RUN.
   * - UX-02 / P0
     - parcial
     - scenegraph-navigation-controls / SceneGraph/Quality
     - 2629b7a4, e42f6744 y 02a5762a: foco/Ajustes/geometría local. HD/FHD, textos largos, zona segura, D-pad y foco físico.
     - PR39; 089ab233 foco/viewport/Settings84, 901cbead45 portable. 685a58ef separa regiones de encabezado Home/Live y añade marco de foco acotado sin cambiar selección. Falta auditoría de todas pantallas/HD/FHD/4K y mando físico NOT_RUN. 5bc53f3c layout de ficha separa regiones de texto, marco y mini; 46/46 sintéticos no acreditan diseño físico completo. 3ead69c4 coloca burbuja seek entre metadatos y barra, y=778, alto34, ancho220; conserva posición horizontal de destino y contrato de transporte. 10/10 geometría local FHD/proyección HD. Misma población VID-02.
     - FocusFrame, LoadingIndicator, SettingsScreen, HomeScreen, VideoViewportLayout. 685a58ef → PR40; 5bc53f3c → PR43. 3ead69c4 → octavo local.
     - run_home_header_geometry, run_settings_sidebar, run_spinner_viewport, run_vod_detail_title: geometría/foco simulados; rail 300×1080, foco248×54. FHD escala a HD por plataforma, no prueba física de recorte. SceneGraph/Quality: comparación AS-IS/TO-BE de todas las pantallas HD/FHD, textos, zona segura y D-pad. Físico NOT_RUN.
   * - UX-03 / P0
     - parcial
     - lab-vod-detail-poster-fallback / Catalog/SceneGraph
     - 1a5e03cc y 51bc8571: portada/sinopsis. Arte 16:9 o placeholder, metadatos válidos, sin autoplay.
     - Portada/sinopsis y mini pausada cb55fed8; 5bc53f3c composición de ficha con arte panorámico explícito del dueño y fallback vertical, regiones independientes y marco rectangular; layout46/46 y poster13/13. Favorito multimedia implementado parcial previo. Falta experiencia integral, imagen/z-order y mando físicos NOT_RUN. b8835fce añade plazo nativo one-shot de 15 s a arte de ficha, compartido entre fallback/repaint; fallo o vencimiento estado no disponible y retiro de propietario, 28/28 dirigidos. 9ce78dae rechaza identidad explícita de detalle discrepante y acota permiso al título propietario; misma población SEC-01.
     - HomeScreen, VodDetailLayout, CatalogPosterArtwork, VodFavorites. 5bc53f3c → PR43; c2eb40e2 → PR40. b8835fce → sexto local. 9ce78dae → octavo local.
     - Layout46, poster13, panorámico explícito 400×225 y fallback vertical 400×600; no imagen real. Catalog/SceneGraph: revisar ficha completa y acciones reales, arte/placeholder y retorno. Frame/mando físico NOT_RUN. Deadline observado por dobles; no se acredita tiempo físico ni HTTP. Catalog/Security: verificar imposibilidad de reutilizar permiso de otro título.
   * - UX-04 / P0
     - parcial, mini retenido implementado
     - live-vod-attempt-state / Video/Architecture
     - Live embebido y arranque VOD existentes. Al regresar a ficha pausar una vez; misma sesión o recrear controladamente conservando minuto.
     - PR37–39: pausa confirmada, apertura retenida, restauración fullscreen antes de reanudar; viewport9/9, retained18/18 (5 mini). run_vod_return_origin y run_vod_retained_detail. Falta recorrido con cambio de pista/error/recreación y presión de recursos; frame, sonido y minuto físico NOT_RUN. No autoplay en ficha. f632671a integra en un arnés los propios helpers de admisión de pausa y viewport: restauración ordenada, error, reemplazo y avisos retirados, 16/16. b12e01ee abre diálogo paginado de temporada exacta ya cargada sólo en DirectPlay playing del dueño, después de pausa confirmada. Cancelar o elegir actual continúa mismo renderer; elegir otro episodio admitido explícitamente abre ficha, no reproducción. RED4P2F→24/24 y 178 vecinos separados. Misma población SER-01.
     - HomeScreen, VideoPlayer, VodRetainedPause, VideoViewportLayout. cb55fed8 → PR40, 0047450f indicado en registro histórico. f632671a → séptimo local. b12e01ee → octavo local.
     - run_vod_mini_viewport9, run_vod_retained_detail18: apertura retenida [104,92,400,225], fullscreen [0,0,1920,1080] modeladas, no frame observado. Video/Architecture: verificar retorno, presión de recursos, recreación y minuto/pistas. Roku físico NOT_RUN. Caracterización conjunta no demuestra frame ni decodificación retenidos. Video/Catalog: confirmar pausa, regreso mismo renderer y ficha seleccionada físicamente; NOT_RUN.
   * - UX-05 / P0
     - parcial
     - application-state-restoration / Catalog/Video
     - Guardas de intento, foco y progreso locales. Guardar/liberar dueño, sin audio oculto; restaurar origen/consulta/temporada.
     - PR39: revocación y restauración foco únicas. 089ab233 contexto proveedor estable y migración recuperable; QA58/58 local. Falta recorrido completo de retorno universal, datos reales y cierre de sesión multimedia; físico NOT_RUN.
     - HomeScreen, CatalogSelection, WatchPersistenceContext, VodWatchProgress. e2fbd011 y ab019c4d/16c5f81d → PR40; 184d8d36 → cuarto local.
     - Restauración/foco con dobles, sin nueva captura. Catalog/Video: comprobar retorno universal sin audio oculto, escritura y revocación del dueño. Físico NOT_RUN.
   * - VID-01 / P0
     - implementado localmente
     - playback-track-controls / Video
     - LAB0011 fallo reportado; dc3a9047 usa transporte existente. Play/Pause directo una operación sin menú, con OSD oculto o visible.
     - PR39 transporte directo; 97dfe1c5/d7852b5f dentro de 089ab233 confirman pausa antes de proyectarla y conservan dueño, 9/9. Repetición acotada; mando/OSD y audio oculto físicos NOT_RUN.
     - PlaybackTransportControls, VideoPlayer, VodControlFocus. 97dfe1c5/d7852b5f → PR40.
     - run_transport_guard y foco de controles con dobles; no mando real. Video: confirmar Play/Pause directo una operación OSD oculto/visible y ausencia de menú obligatorio. LAB0011 FAIL histórico; posterior NOT_RUN.
   * - VID-02 / P0
     - parcial
     - lab-vod-compatible-startup / Video/Media
     - LAB0011 VOD-002; 8977481d y 83cf08e8 distinguen intención y posición. Seek ambos sentidos y ráfagas, aterrizaje, tolerancia y continuidad observados.
     - PR39 intención vs posición; 13881426 lee intervalo local 10/15/30/60 s por comando VOD admitido y preserva límites, pausa y propietario, 37/37. Ráfagas13/13, contexto4/4, terminal13/13 separados; tolerancia por medio y avance real físicos NOT_RUN. 3ead69c4 coloca burbuja seek entre metadatos y barra, y=778, alto34, ancho220; conserva posición horizontal de destino y contrato de transporte. 10/10 geometría local FHD/proyección HD.
     - PlaybackTransportControls, VodWatchProgress, SeekIntervalPreference. c35202a1 → PR40, 13881426 → PR43. VideoPlayer.xml/PlaybackTransportControls 3ead69c4 → octavo local.
     - run_vod_seek_burst interval37, barra XML [428,823], 1112×8 y destino proyectado, no avance físico. Video/Media: tolerancia justificada por fuente, ráfagas y continuidad real sin VOD-002 falso. LAB0011 FAIL; posterior NOT_RUN. Video/SceneGraph: verificar superposición y mando físicos; no modifica seek real.
   * - VID-03 / P0
     - parcial
     - playback-source-recovery / Video
     - run_finite_seek.mjs y run_seek_context.mjs existentes. Pausa/búfer y near-end: destino acotado, sin herencia de título.
     - c35202a1 acumula y rebasa destino con expiración, cambio de fuente y llegada real; 13/13 seek, 9/9 pausa separados. Pausa/near-end/búfer y duración desconocida combinadas en dispositivo pendientes, NOT_RUN.
     - VideoPlayer, PlaybackTransportControls, VodPlaybackWatchdog. c35202a1/7077c3cd → PR40.
     - run_finite_seek, run_seek_context: estado proyectado, no prueba de vídeo. Video: combinar pausa/búfer/near-end y destino inválido con recuperación propia. Físico NOT_RUN.
   * - VID-04 / P0
     - parcial
     - lab-vod-buffering-overlay / Video/Network
     - 83cf08e8 y 7da30a3c: indicación seek/carga local. Distinguir arranque, espera y recuperación; error terminal, conservar progreso.
     - Watchdog y proyección inicial/rebuffer integrados: run_vod_watchdog mature-recovery-green, run_playback_status_projection foreground/rebuffer, run_vod_first_error; LAB0012 rebuffer22. Falta transición completa fallo/recuperación con progreso confirmado y mensajes acotados por fuentes; físico NOT_RUN. efe8e18d conserva último punto jugando y usa muestra recibida en buffering sólo para referencia del mismo watchdog, sin renovar plazo ni presupuesto. 19/19 posición/watchdog; aviso near-end16/16 separado.
     - VodPlaybackWatchdog, VodVariantRecovery, PlaybackStatusProjection. 83cf08e8 → integración histórica anterior a PR40; run_vod_watchdog/mature-recovery-green vigente en PR42. VideoPlayer.OnPosition/Watchdog, efe8e18d → sexto local.
     - Spinner/rebuffer proyectados; no imagen o primer avance físico. Video/Network: inducir error autorizado y recuperación con plazo, progreso y mensaje exactos. Físico NOT_RUN. Video/Network: comprobar llegada y primer avance real tras rebuffer, no confundir muestras de posición con reproducción.
   * - VID-05 / P0
     - parcial
     - native-media-selection / Media
     - Selección declarada/nativa y ensayos HLS/MP4/TS sintéticos. Matriz AVC/HEVC por equipos, no asumir decode ni dependencia Bridge.
     - DirectPlay, run_codec_identity/avc_capability/variant_height. eaca2e27 (16 controles) mantiene HEVC indeterminado ante contradicción de capacidad genérica y Main/Main10 específicos; no garantiza UHD ni excluye ruta admisible. Físico y variantes reales NOT_RUN, spike separado.
     - HardwareCapabilities, VodFallbackSelection, VodVariantRecovery, CodecProbeTask. eaca2e27 → PR40.
     - Sin nuevo oráculo visual de decode; loopback no Roku. Media/Quality: matriz variante AVC/HEVC, HLS/MP4/TS y modelo real sin Bridge; spike separado. Físico NOT_RUN.
   * - RES-01 / P0
     - parcial
     - storage-preferences-boundary / Library/Video
     - LAB0011 reinicio reportado; d0010cb4 y 0025d7bd elección/posición/duración local. Reabrir/reiniciar con minuto confirmado; cero explícito o sin dato.
     - PR39 elección/progreso; contexto proveedor26/26 y retención7/7. 184d8d36 retira únicamente progreso incompleto seleccionado, diálogo Cancelar primero y revalidación contexto/título/temporada/posición; 20/20, 125 vecinos separados. Reapertura/reinicio y almacenamiento físico NOT_RUN. efe8e18d impide persistir posición y consumir recuperación mientras pausa/buffering o watchdog pendiente; lluvia de avisos no cambia punto confirmado. Misma población19/19.
     - WatchPersistenceContext, VodWatchProgress, HomeContinueWatching, HomeScreen. ab019c4d/16c5f81d/b141818e → PR40, 184d8d36 → cuarto local. efe8e18d → sexto local.
     - Home shelf y diálogo retirar: fixture20, no pantalla física. Library/Video: verificar reinicio/reapertura, migración/fallo, minuto y borrar sólo progreso. LAB0011 FAIL; posterior NOT_RUN. Persistencia física y regreso real pendientes.
   * - RES-02 / P0
     - parcial
     - live-vod-attempt-state / Video/Audio
     - Propiedad, elección y progreso locales en 4b4ee655. Cambiar calidad/audio y error preserva pausa, posición/pistas; aviso retirado rechazado.
     - 7077c3cd conserva renderer pausado y difiere cambio calidad/fuente TS hasta Play explícito del dueño; usa posición confirmada si seek pendiente, 9 dirigidos y42 vecinos. Restauración idioma/audio/subs local; continuidad y render nativos físicos NOT_RUN. efe8e18d conserva punto antes de rebuffer y espera avance real jugando para confirmar; no altera seek propietario ni promete continuidad nativa.
     - VideoPlayer, VodRouteContext, NativeAudioPreference, CaptionTrackSelection. 7077c3cd/ba9c4f75 → PR40. efe8e18d → sexto local.
     - Pausa/selección proyectadas con dobles; no continuidad audiovisual observada. Video/Audio: combinar cambio calidad/audio/subtítulo/formato, seek pendiente y error/cancelación. Físico NOT_RUN. Físico NOT_RUN.
   * - AUD-01 / P0
     - parcial
     - audio-track-ownership / Audio
     - LAB0011 cambio efectivo no acreditado; 27a571e8 y 35c867e1 UI/PMT. Película multitrack: activo confirmado y audible, minuto conservado.
     - 92f32def restauración efectiva15/15 y entrada manual productiva4/4; 99e64201 preferencia real automática/español/inglés, solicitud única con idioma comprobado; 80e1602c seis guardas TS, sin forzar ordinal. Audio oído/posición/fallo físicos NOT_RUN. b8fc556d separa idioma, foco y marca de pista nativa efectiva/pendiente/no disponible, 17/17 panel local; no prueba audibilidad. 6d896120 conserva inventario dinámico explícito de cuatro idiomas, desconocidos y duplicados, 18/18; preferencia no filtra inventario, TS solicitud no activa. 399095bb conserva preferencia ante fallback discrepante y retira la anterior sólo cuando solicitud vigente y pista efectiva coinciden en otro ID único del dueño/intento. Audio9/9, población compartida.
     - NativeAudioPreference, VodAudioPreference, VideoPlayer, PlaybackMenuRows. 99e64201/aa92961f/80e1602c → PR40; b8fc556d → PR42. 6d896120 → quinto local. 399095bb → séptimo local.
     - Panel dos columnas/insignias17, no audibilidad. Audio: enumerar todos idiomas/pistas reales (preferencia no filtro), confirmar activa y minuto al cambiar película multitrack. LAB0011 FAIL; posterior NOT_RUN. Audio: probar todas las pistas ofrecidas y cambio efectivo audible; nuevo panel/inventario sintético no prueba película real.
   * - AUD-02 / P0
     - parcial
     - audio-track-ownership / Audio/Media
     - run_audio_menu_owner.mjs y fallo físico reportado. Serie multitrack: disponible/solicitada/activa diferenciadas, recuperación efectiva.
     - Misma frontera nativa y preferencia, 80e1602c respeta elección explícita y usa heurística TS sólo modo automático (6). No duplica pruebas de película como serie; idioma real y audibilidad por episodio, cambio variante y recuperación físicos NOT_RUN. Panel de b8fc556d distingue estado efectivo y elección sin inferir pista activa por foco; misma población 17/17, no sumarla. 6d896120 preserva pistas extranjeras/desconocidas, rechaza PID TS conocido ambiguo y separa SOLICITADO de activo, misma población18/18. 399095bb conserva preferencia ante fallback discrepante y retira la anterior sólo cuando solicitud vigente y pista efectiva coinciden en otro ID único del dueño/intento. Audio9/9, población compartida.
     - NativeAudioPreference, TsAudioPlayback, VideoPlayer, PlaybackMenuRows. 80e1602c/ba9c4f75 → PR40, b8fc556d → PR42. 6d896120 → quinto local. 399095bb → séptimo local.
     - Misma proyección del panel, no nueva población ni sonido en serie. Audio/Media: episodio multitrack, cambio efectivo por ID/idioma cualquiera y recuperación de fallo. Físico NOT_RUN. Audio/Media: verificar reproducción efectiva por idioma/episodio; preferencia Español/Inglés no limita inventario.
   * - SUB-01 / P0
     - parcial
     - subtitle-position-boundary / Audio
     - LAB0011 subtítulos no visibles; arneses SRT/UTF8. Cues visibles, sincronizados y ajustables; apagar sin residuos.
     - 089ab233: b653646a restaura selección nativa confirmada sin modificar modo global; seguimiento integrado local ba9c4f75 captions38/38, roster observer64 distintos. Off/SRT retiran preferencia; tamaño/offset, glifos y audibilidad/visibilidad físicos NOT_RUN. b8fc556d distingue SRT elegido y nativo activo; ec287174 APAGADOS sólo con Off observado, SOLICITADO si no confirmado (5/5), 17/17 panel compartido; no acredita glifos. 36f0fb1a aplica preferencias locales de tamaño SRT y offset medio segundo, ±30 s, 12/12; mantiene modo CC nativo intacto. 399095bb conserva preferencia ante fallback discrepante y retira la anterior sólo cuando solicitud vigente y pista efectiva coinciden en otro ID único del dueño/intento. CC33/33 compartidos; no altera modo CC global.
     - ApplicationSubtitles, CaptionTrackSelection, SubtitleTask, VideoPlayer. ba9c4f75/b653646a → PR40; b8fc556d/ec287174 → PR42. SubtitlePresentationPreferences y ApplicationSubtitles; 36f0fb1a/8608f37a → quinto local. 399095bb → séptimo local.
     - Insignias y modo Off observado (5/5 ec287174), no glifos. Subtitle: verificar cadena descubrimiento/descarga/cues, tamaño y desactivar en película/serie. LAB0011 FAIL; posterior NOT_RUN. Settings externa aplica tamaño/sync sólo SRT, sin prueba glifos; Subtitle: comprobar legibilidad y tiempo real.
   * - SUB-02 / P0
     - parcial
     - subtitle-position-boundary / Audio/Video
     - run_caption_overlap_seek.mjs y run_subtitle_lifecycle.mjs. Cambio pista, seek y episodio: cue dueño y zona segura, sin duplicar render.
     - 7a387d35 conserva cues pero suprime texto con reloj retirado, pending clock13/13; a2fe5ac0 registra/retira observador roster en 089ab233, 64 distintos. Reloj/selección nativos con dobles, no sincronía real; zona segura y dispositivo NOT_RUN. El panel conserva textos y foco separados de insignias efectivas; no acreditar sincronía por presentación local. 36f0fb1a aplica ambas fuentes locales de texto y reproyecta reloj observado sólo al guardar correctamente, sin seek ni tocar modo CC global. 399095bb conserva preferencia ante fallback discrepante y retira la anterior sólo cuando solicitud vigente y pista efectiva coinciden en otro ID único del dueño/intento. CC33/33 compartidos; no altera modo CC global.
     - ApplicationSubtitles, CaptionTrackSelection, VodWatchProgress, VideoPlayer. 7a387d35/a2fe5ac0 → PR40; ec287174 → PR42. 36f0fb1a → quinto local. 399095bb → séptimo local.
     - run_caption_clock/roster/estado panel sintéticos; no zona segura/sincronía física. Subtitle/Video: recorrido seek, cambio pista/episodio, OSD y limpieza sin duplicación. Físico NOT_RUN. Verificar zona segura, tiempo y subtítulos en cambios reales; no acreditar sincronía perceptual por reloj simulado.
   * - SER-01 / P0
     - parcial
     - catalog-presentation-transform / Catalog
     - a05b5571, aadae28a y 41244a54: número, etiquetas y progreso. ID temporada, orden/nombres fiables, fila horizontal y retorno exacto.
     - Rail horizontal b3028b25, pruebas 7/7+124/124+40/40; run_vod_season_ids, run_vod_detail_title y run_vod_progress_projection integrados. En el corte previo faltaba fila panorámica; lista desde reproductor incorporada posteriormente; físico NOT_RUN. 34b71755 conserva instantáneas de metadatos de ficha y temporada con readmisión de filas; no media ni URLs de reproducción. 29a4e6c5 controla miniaturas de episodios visibles por región/dueño con carga, fallback, plazo acotado y retiro de URI/observadores; 18/18 y 205 vecinos independientes. No demuestra descarga o arte físico. 0d978445 compone cinco tarjetas visibles de episodio 308×270, arte288×162 (16:9), foco rectangular, guía de rail y metadata separada; izquierda/derecha y arriba regresan a temporada, OK abre ficha sin autoplay, conserva episodio al regresar. 16/16 navegación y 19/19 arte, separados. b12e01ee abre diálogo paginado de temporada exacta ya cargada sólo en DirectPlay playing del dueño, después de pausa confirmada. Cancelar o elegir actual continúa mismo renderer; elegir otro episodio admitido explícitamente abre ficha, no reproducción. RED4P2F→24/24 y 178 vecinos separados.
     - HomeScreen, VodDetailLayout, VodMetadataCache, CatalogPosterArtwork. b3028b25 → anterior a PR40; 34b71755/5bc53f3c → PR43. 29a4e6c5 → séptimo local. 0d978445 → octavo local. HomeRetainedEpisodeList, PlaybackMenuRows y VodRetainedPause b12e01ee/d3f34010 → octavo local.
     - Rail7, layout46 y poster13 sintéticos; fallback serie260×390 o panorámico400×225, sin prueba visual física de fila panorámica. Catalog/SceneGraph: identidad y navegación episodios, foco/scroll y lista desde reproductor; temporada/arte físicos NOT_RUN. Miniaturas dirigidas no equivalen a fila panorámica integral. Catalog/Video: verificar diálogo de temporada actual desde reproductor y revisar navegación/foco/arte físicos. Diálogo físico NOT_RUN; no lista de otras temporadas.
   * - SER-02 / P0
     - parcial
     - catalog-state-boundary / Catalog/Video
     - Rail inicialmente sin destinos acreditados; TO-BE destino permitido real, aviso cancelable, auto según preferencia y fin correcto.
     - Navegación adyacente y modo temporizado previos. d0928fc6/f474e6b7 proyectan aviso no modal últimos10 s de tiempo multimedia confirmado, foco explícito y cancelación del dueño exacto; productor14/14, Home97/97 separados. No es reloj de pared; dispositivo NOT_RUN. 87b1afec/efe8e18d evitan reactivar aviso near-end al reproducir la misma muestra de posición de buffering; sólo avance jugando permite volver a proyectar (16/16).
     - VodNearEndNotice, HomeVodNearEndNotice, HomeScreen, VodWatchProgress. d0928fc6/f474e6b7 → cuarto local. efe8e18d → sexto local.
     - Producer14 y Home97 con aviso/foco simulado. Video/Catalog: revisar cancelación exacta, opción explícita y fin real, sin confundir tiempo de pared; mando/físico NOT_RUN. Aviso/foco y continuidad temporal en Roku físicos NOT_RUN.
   * - CAT-01 / P0
     - parcial
     - lab-vod-detail-poster-fallback / Catalog/SceneGraph
     - 4b54345c estado Live, 1a5e03cc portada. Spinner por región/solicitud visible, fallo distinto, foco intacto.
     - Grid artwork14/14, spinner viewport y fallback integrados: run_grid_artwork_state, run_catalog_state_view, run_catalog_poster_shape. Falta carga/ausencia/error homogéneos para logo, backdrop, portada, episodio y catálogo; concurrencia/retardo y foco físico NOT_RUN. bd00fa90 reutiliza un Poster nativo dueño idéntico y conserva estado/observador sin reasignar URI, 27/27; reemplaza cambios de dueño/arte/geometría y retiro. b8835fce timer15 s único antes de solicitud, conserva plazo al cambiar candidato/fallback o repintar; fallo de asignación/vencimiento retira URI y muestra no disponible, no spinner perpetuo. 28/28. 29a4e6c5 controla miniaturas de episodios visibles por región/dueño con carga, fallback, plazo acotado y retiro de URI/observadores; 18/18 y 205 vecinos independientes. No demuestra descarga o arte físico. 0d978445 acota arte a cinco tarjetas visibles, 19/19; misma población SER-01. Poster nativo usa caché de texturas compartida de plataforma conforme al patrón SDK; XPR no controla presupuesto de bytes/evicción de esa caché ni implementa una caché binaria propia.
     - CatalogStateView, CatalogPosterArtwork, LoadingIndicator, HomeScreen. 4b54345c → anterior PR40; 5bc53f3c → PR43. CatalogPosterArtwork/VodDetailLayout bd00fa90 → quinto local. CatalogPosterArtwork/VodDetailLayout b8835fce → sexto local. 29a4e6c5 → séptimo local. 0d978445 → octavo local.
     - run_grid_artwork_state14, spinner viewport; no visual integral de todas portadas/logos/backdrops. Catalog/SceneGraph: carga/ausente/error, preservación foco y concurrencia. Físico NOT_RUN. Fixture reuse27; sin medir carga real ni latencia. No se mide tiempo real por evento sintético; imágenes/red/foco físicos NOT_RUN.
   * - CAT-02 / P0
     - parcial
     - catalog-pagination-owner / Catalog/Library
     - Propiedad de páginas/resultados retenidos; caché completa no acreditada. Medir límites, deduplicación, scroll, caché fría/caliente, cancelación.
     - Live FIFO y VOD4/128/120s16/16, restauración24/24 integrados, run_catalog_cache y run_vod_page_cache. Falta caché transversal de arte/fichas/temporadas/episodios/búsqueda, deduplicar en vuelo, prefetch acotado y medir bytes/memoria y frío/caliente; físico NOT_RUN. 537b4aff conserva instantáneas válidas acotadas aun con total desconocido, manteniendo página aceptada y reintento explícito sin renovar edad al cancelar/fallar. RED25/31→31/31 local; no equivale a caché transversal. 34b71755 añade caché local de metadatos de ficha/temporada por contexto técnico, identidad y versión, 4 entradas/120 s/32 768 caracteres por entrada y listas hasta128; 18/18 local. Retira en cambio de ámbito y no conserva payload de reproducción. Falta caché de arte en bytes, deduplicación/prefetch/medición física. bd00fa90 reutiliza Poster de ficha por identidad técnica, versión/geometría/candidatos de arte seguros; 27/27, no caché de bytes/HTTP. a9cfb753 retiene Task de primera página sólo al reenviar mismo término/ámbito verificado, sin reiniciar filtro/filas parciales ni dueño; término, página, ámbito distintos o reintento explícito conservan reemplazo. RED2P2F→16/16, 468 vecinos con posible solapamiento. 074a7151 conserva solicitud detalle en vuelo sólo por clave inmutable de contexto, título, versión, tipo y vista; retiro limpia clave y mantiene reintento explícito. 10/10 dirigidos. Poster nativo usa caché de texturas compartida de plataforma conforme al patrón SDK; XPR no controla presupuesto de bytes/evicción de esa caché ni implementa una caché binaria propia.
     - HomeScreen, VodMetadataCache, VodCatalogPageData, CatalogPosterArtwork. 537b4aff → PR42; 34b71755 → PR43. bd00fa90 → quinto local. SearchCatalog a9cfb753 → séptimo local. 074a7151 → octavo local.
     - Cache31 y metadata18 verifican datos/propiedad, no caché binaria de arte ni rendimiento visual. Catalog/Library: dedup/prefetch limitado, medición frío/caliente y limpieza temporal. Físico NOT_RUN. Medir memoria/red/carga, no inferir reutilización de descarga sólo por preservar el nodo. Catalog/Quality: medir deduplicación sólo de primera página idéntica, red y rendimiento reales pendientes. Catalog/Library: medir frío/caliente y recursos nativos, no inferir bytes/evicción de Poster.
   * - CAT-03 / P0
     - parcial
     - catalog-pagination-owner / Catalog
     - PR31 integrado; run_search_result_owner.mjs. Retener parcial, reintentar página, rechazar consulta vieja sin perder foco.
     - PR31 recuperación parcial, f1d7321d/34927d67 búsqueda/retorno. 21ff239e filtros Todos/Películas/Series sobre filas admitidas y consulta/orden/páginas intactos: 26/26, CatalogState19, demanda15 y parcial50 separados. Falta evaluación integral con proveedor/foco real; físico NOT_RUN. a9cfb753 retiene Task de primera página sólo al reenviar mismo término/ámbito verificado, sin reiniciar filtro/filas parciales ni dueño; término, página, ámbito distintos o reintento explícito conservan reemplazo. RED2P2F→16/16, 468 vecinos con posible solapamiento. Misma población CAT-02, no duplicar.
     - SearchCatalog, HomeScreen, CatalogStateView. f1d7321d → PR40; 21ff239e → cuarto local. a9cfb753 → séptimo local.
     - Restauración12, filtros26, CatalogState19; foco simulado/no captura nueva. Catalog/SceneGraph: búsqueda integral, recuperar consulta/filtros/scroll, parciales y cancelación/foco con proveedor. Físico NOT_RUN.
   * - HOME-01 / P1
     - parcial
     - application-state-restoration / Catalog/Library
     - 0025d7bd duración/progreso; filas Inicio y acción completa pendientes. Datos reales, identidad única, sin recomendaciones o autoplay ficticios.
     - Shelf Continuar viendo con progreso admitido, favoritos tipados y descriptor mínimo previos. 184d8d36 retiro explícito único progreso sin historial/favoritos (20/20, misma población RES-01). Restan filas adicionales honestas, presentación integral y navegación física; NOT_RUN. 95da3dce valida etiquetas VOD acotadas sin ruta/control y arte con autoridad+ruta; conserva título alterno válido. RED26P8F→34/34. 50f502b2 valida forma parental y dueño explícito; excluye filas privadas opacas de la vista y conserva sus bytes al editar otras, elimina sólo identidad admitida explícita. RED37P10F→49/49, 134 vecinos; modo CI da31bf94 separado. Misma población SEC-01.
     - HomeScreen, HomeContinueWatching, HistoryDescriptor, VodFavorites. b141818e/c2eb40e2 → PR40; 55b06677/40797f95 → PR43; 184d8d36 → cuarto local. VodFavorites 95da3dce → séptimo local. 50f502b2 → séptimo local.
     - Shelf13 y retirar20 (misma población RES-01), no Inicio cinematográfico completo. Library/Catalog: filas reales honestas, progreso y retorno por identidad, nuevos datos permitidos; físico NOT_RUN.
   * - LIVE-01 / P1
     - parcial
     - scenegraph-navigation-controls / Catalog/SceneGraph
     - 77b7ad0a último canal confirmado; run_live_preview_owner.mjs. Restaurar dueño elegible sin sintonía accidental; logo/nombre y favorito coherentes.
     - Último canal por contexto técnico 2921d4f5 13/13 y vecinos10/15/25 integrados, run_last_live_scope, run_live_item_observer_owner. Falta vista previa/composición completa y búsqueda canal, imagen/sonido/avance y foco; c2eb40e2 local elimina sintonía automática al entrar en Favoritos; aún falta acreditar imagen/sonido/avance y mando físico NOT_RUN. d4c33539 proyecta identidad Live mínima, valida restricción y recarga licencia vigente; conserva legado opaco y grupos ajenos sin exponer payload de transporte. RED25P2F→33/33.
     - HomeScreen, LiveBrowserPresentation, LiveRemoteNavigation, LiveStartupRecovery, VodFavorites. 2921d4f5/c2eb40e2 → PR40. LiveFavorites d4c33539 → séptimo local.
     - run_last_live_scope, run_live_preview_owner; preview1044×588, metadatos208 alto, lista x1108; sin imagen/sintonía medida. Catalog/SceneGraph/Network: lista, búsqueda/navegación sin sintonía accidental, último canal, favorito e imagen/sonido/avance. Físico NOT_RUN.
   * - SET-01 / P1
     - parcial
     - storage-preferences-boundary / SceneGraph/Library
     - e42f6744 ocho categorías/acciones existentes; no toggles ficticios. Preferencias tipadas reales, persistencia, foco, datos completos.
     - Preferencia de audio previa; 3e16b9af conecta intervalo de seek 10/15/30/60 con preferencia real leída por transporte y confirma readback (11/11), sidebar17/17, widgets7/7, audio10/10 separados. Restan reanudar, calidad, subtítulos/tamaño/offset, pantalla y caché; físico NOT_RUN. 8608f37a/dafd9d42 enlazan ajustes tamaño/offset SRT con lectura confirmada y foco rectangular; 15/21/11/10/7 separados.
     - SettingsScreen, AudioLanguagePreference, SeekIntervalPreference, SettingsStoragePresentation. 00ebf11c/99e64201 → PR40; 3e16b9af → PR43. SubtitlePresentationPreferences, SettingsScreen; 8608f37a/dafd9d42 → quinto local.
     - Sidebar17, widgets7, audio10 y seek11; XML sidebar450×744, panel1304×744, foco418×72; no pantalla física. SceneGraph/Library: preferencias restantes, almacenamiento y regreso con datos reales/controles funcionales. Físico NOT_RUN. Restan reanudar, calidad, pantalla, caché/diagnóstico integral; preferencias SRT externas no modifican OS nativo.
   * - SET-02 / P1
     - parcial
     - connectivity-diagnostics-provenance / Network/SceneGraph
     - Internet informado y confirmaciones existentes. Diagnóstico por etapa autorizado, limpiar caché no borra progreso/favoritos.
     - c1926728 informa refresh sólo con observación local o caché válida; 853b06e7 mide registros acotados, no uso de disco/caché. Falta diagnóstico Portal/CDN/Video y limpieza exclusiva temporal. Dispositivo NOT_RUN.
     - SettingsScreen, SettingsStoragePresentation y Presentation de conexión. c1926728/853b06e7 → PR40.
     - Estado de enlace/Internet y conteo sintéticos; no servicio ni bytes medidos. Network/SceneGraph: diagnóstico Portal/CDN/Video y limpieza exclusiva de caché con confirmación. Físico NOT_RUN.
   * - SEC-01 / P0
     - parcial
     - parental-policy-boundary / Security/Portal
     - Control parental/PIN existentes; no sustituyen revisión transversal. Restricciones en búsqueda, caché, favoritos y continuidad; sin divulgar datos.
     - 089ab233: ab019c4d/16c5f81d proveedor local26/26, retención7/7; bffadbdb PIN comparte fallo persistente14/14, QA58/58 conjunto independiente. c2eb40e2 añade favorito película/serie por tipo/contexto y diálogo propietario 17/17 local; falta matriz transversal sobre nuevos consumidores y físico NOT_RUN. 55b06677 descriptor mínimo no persiste ruta/headers/licencia de reproducción (18/18), 40797f95 rechaza forma malformada antes de evaluación parental (10/10); conserva bytes privados legados, no los expone en historial/Continuar ni bloquea escritura válida. Sin purga retroactiva ni físico. QA séptima: 209 controles de la población anterior; no incluía negativos específicos Live/VOD. d4c33539 proyecta identidad Live mínima, valida restricción y recarga licencia vigente; conserva legado opaco y grupos ajenos sin exponer payload de transporte. RED25P2F→33/33. 95da3dce valida etiquetas VOD acotadas sin ruta/control y arte con autoridad+ruta; conserva título alterno válido. RED26P8F→34/34. Pruebas separadas preservadas en 9a2983e6; carril CI 59e105e6. Falta revisión transversal, red y físico; no cierre SEC-01. 50f502b2 valida forma parental y dueño explícito; excluye filas privadas opacas de la vista y conserva sus bytes al editar otras, elimina sólo identidad admitida explícita. RED37P10F→49/49, 134 vecinos; modo CI da31bf94 separado. 0831e7fe valida forma parental conocida entre historial/favoritos/búsqueda/detalle/caché, conserva bloqueados identificables y legado privado fuera del límite de admisión; rechaza contexto contradictorio. 97/97, incluidas 14+1+1 fallas previas. QA NO-GO: bypass directo catálogo/detalle en corrección, no cobertura transversal completa. 711ce13f corrige bypass de admisión directa: detalle/PIN RED16P8F→26/26, página RED0P3F→3/3; resultado del agente, pendiente integración/verificación independiente exacta. Sin cierre definitivo ni aceptación. 9ce78dae limita autorización PIN a título exacto, retira al cerrar/cancelar, preserva grant de categoría y rechaza respuesta con ID/array/ámbito explícito discrepante; RED27P6F→33/33, 96 vecinos. BSC 797ed9de FAIL BS1140 alcance de fuente compartida; 9ce78dae conserva RED BSC y GREEN app/lib. 3feeba42 usa helper real compartido en 19 extractores, 18 PASS/372 controles con solapamientos; home-retry fuera de CI preexistente falla CurrentWatchScope en 797ed9de, sin relajar ni contar PASS. Integrado 847e2a38. QA previa 246 aserciones/13 fases, con solapamientos; nuevo exacto pendiente, Quality Gate NO-GO.
     - WatchPersistenceContext, ProtocolAndParentalControls, HistoryDescriptor, VodFavorites, SearchCatalog. ab019c4d/bffadbdb/c2eb40e2 → PR40; 40797f95 → PR43. LiveFavorites, VodFavorites: d4c33539/95da3dce → séptimo local, merge9a2983e6. VodFavorites 50f502b2/da31bf94 → séptimo local. 0831e7fe → octavo local. ProtocolAndParentalControls, HomeScreen: 9ce78dae/3feeba42 → octavo local 847e2a38.
     - Controles de privacidad/propiedad, no evidencia visual de datos privados. Security/Library: recorrer contextos técnicos A/B, restricciones en todos los consumidores, renovación y fallos de escritura; sin purga no autorizada. Físico NOT_RUN. Security/Catalog: revisión transversal de duplicado bloqueado, contexto explícito y migración; red/físico NOT_RUN. Security/Catalog/QA: completar bypass directo y negativos por entrada, red/físico pendientes. Security/Quality: reejecutar exacto app/lib y suite combinada, matriz acceso/título/categoría y Back real; físico pendiente.
   * - QUAL-01 / P0
     - implementado por corte histórico
     - architecture-rtm-boundary / Build/Quality
     - LAB0012 construcción privada y cuatro admisiones; PR33 develop. Evidencia por candidato, CRC/SHA/inventario, instalación y físico separados.
     - LAB-0010–12 inmutables. PR44 merge7c404369, CI 52700510465 PASS; PR45 merge142c8db0, CI hospedada 52701955563 PASS, 16 commits y 116 dirigidos/362 replay/402 controles locales del quinto corte. Sexto 7fae8cfb (tree idéntico a 636ae4a2), 119 dirigidos/replay y 402 controles de CI anterior; PR46 integrado b26a1c2c con head7fae8cfb, base142c8db0 y 12 commits; CI local exacta PASS y hospedada 52702938479 PASS. PR47 integrado c38929f3, 30 commits, CI hospedada52704030216 PASS y local exacta poblaciones402/126/362/121. Octavo d5a1f12 local: public/replay PASS exactos, docs28be096d posteriores y lista b12e01ee con carril d3f34010; Corrección directa 711ce13f entregada por agente, pendiente integración/verificación independiente exacta. Nueva combinación pendiente. RTM VISTA PREVIA; LAB-0013 no seleccionado. 797ed9de BSC FAIL BS1140; 9ce78dae BSC RED/GREEN app/lib, 3feeba42/847e2a38 extracción real; QA previa 246/13 con solapamientos. Nuevo corte exacto 847e2a38 pendiente de verificación, Quality Gate NO-GO hasta evidencia.
     - Build Model B, CI runner y puertas vigentes. PR40 09732356, PR42 3cb2b7b7, PR43 e5d51fe8 (9935be4b, CI 52698790107 PASS), PR44 7c404369 (fc816728 alcance cuarto), PR45 142c8db0 (quinto). Sexto PR46 integrado b26a1c2c; séptimo PR47 c38929f3 integrado; octavo d5a1f12 local. QA 02eacea2: 265 aserciones en 10 fases; d3f34010 local posterior. 847e2a38 → octavo local final de fuente.
     - Matriz física HD/4K en recovery-verification. Build/Quality: terminar P0 ejecutables y defectos críticos, CI y procedencia exactas, revisión visual y gate; LAB13 sin seleccionar. Instalación/aceptación independientes. Mantener gate independiente, no LAB0013. QA sin cierre de brechas ejecutables ni aprobación física.

Conservar vínculo O1 → XPR-REQ-TOBE-ROKU-AUTONOMY → UC-01/UC-02
→ C05/C06 y procedencia histórica; RTM en VISTA PREVIA por ancestro
pendiente. Sin aceptación, cambio BLD07, publicación de artefactos ni
aprobación protegida del publicador.

Prioridades efectivas y dimensiones (Dirección, completitud)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Corte de conciliación previo d87c185434f129e0941074e237b5007bb1c0f67d.
PR 36 quedó integrado a develop en 1ba45951; la nueva propiedad local
de pausa retenida no acredita aún mini/full completo. Las dimensiones
de la columna adicional distinguen el alcance parcial de implementación,
integración, QA y cualificación física; no trasladan una campaña
global a cada criterio. Aceptación por Dirección permanece separada.

Las 12 etiquetas P0 ratificadas se enlazan a diez ítems que pasan
de P1 a P0. Los trabajos mixtos conservan prioridades por criterio:
HOME-01, LIVE-01 y SET-01 mantienen P1 donde no bloquean un P0.
La resolución de identidad/namespace autorizado para HOME-01 se
despacha como dependencia P0 de UX-05/RES-01/SEC-01, con Portal,
Library, Architecture y Security; migración conservadora, rechazo de
ambigüedad y pruebas de cambio/cierre de cuenta antes del consumidor.
No se crean PBI ni IDs RTM paralelos. El backlog conserva propietarios
y dependencias; cada implementación se reserva antes de editar.
No se selecciona LAB-0013 por un PR aislado: requiere alcance integral
técnicamente ejecutable, P0 resueltos, verificación combinada y gates.

Inspección local complementaria
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

PR 37 quedó integrado a develop en b761d3a0. En el corte posterior
9bbeeadcf656b3a790914517c5bd61631da58e04, Calidad verificó 69/69
controles dirigidos de reproducción (retorno retenido a ficha, dueño
del intento y cambio de cuenta, entre otros), 17/17 de historial por
cuenta y 14/14 de estados de arte del grid. Son tres ámbitos y no una
campaña combinada de aceptación. La navegación episódica manual
anterior/siguiente se limita a destinos de la misma temporada; no
acredita auto-next. La ficha con dueño retenido y reproducción pausada
oculta no equivale a minirreproductor visible. Aún se requiere verificar
el aislamiento de favoritos, la experiencia integral de Inicio y el
recorrido físico de los criterios P0. CI combinada y publicación del
corte posterior pendientes; físico NOT_RUN y LAB-0013 no seleccionado.

Al corte 24085b769c9c9d8f59b3740c9748860d2942b684, la nueva
revocación de catálogo y búsqueda por cuenta tuvo 13/13 controles
dirigidos. Favoritos por cuenta desde arranque frío y retiro de dueño
PIN: 12/12. No se migran registros legados ambiguos. La reproducción
automática del siguiente episodio usa un recibo de finalización del
renderer vigente y un destino autorizado de la misma temporada:
Home 19/19, progreso 43/43 y terminal 17/17, sin sumar poblaciones.
Aún quedan preferencias/aviso cancelable y cruce de temporada por
verificar. El reloj SRT ausente ya no se interpreta como minuto cero:
8/8 casos, sin atribuir sincronía perceptual. El candidato anterior
77a3d5604575e650aee16cca5ae96bbffe3a40b3 pasó CI pública local; no
transfiere conformidad al corte 24085b76. Verificación combinada,
hosted y físico pendientes; LAB-0013 continúa sin seleccionar.

Al corte 3ef41067ec79eaa65a64b79e29911e234f75ff66, la
implementación 5620a742 integra una apertura 16:9 acotada de la ficha
para la pausa confirmada del renderer nativo retenido. No inicia otro
Video ni anuncia reproducción en movimiento mientras está pausado.
La geometría fullscreen se restaura antes de solicitar reanudación.
Controles locales: viewport 9/9; dueño retenido 18/18, incluidos cinco
del mini; siete vecinos PASS por separado. El carril portable llama
el arnés de viewport; no sustituye una prueba del marco visible,
la superposición/z-order, foco y dimensiones HD/FHD en Roku.
Estos resultados físicos permanecen NOT_RUN.

La revisión de referencias de 128289db conserva en
:doc:`/engineering/multiplatform-reference-custody` la huella de
samples2, 14 ubicaciones ZIP con CRC conforme (13 identidades), sus
patrones de geometría, foco y carga medidos y sus límites. No se
ejecutaron ejemplos, copiaron recursos ni acreditó la composición
visual física de XPR. El aviso configurable y cancelable de siguiente
episodio sigue pendiente de verificación propia; el auto-next de
misma temporada previamente comprobado no acredita ese criterio.
No se generó paquete ni se seleccionó LAB-0013; aceptación pendiente.

En el corte 830bb7c89011b0a3332e07d5f2ee76f7f44b8c9e, la
restauración del último canal Live queda vinculada a una cuenta
verificada (96f64476, 13/13 dirigidos; vecinos 10/15/25). El borrado
explícito de Ajustes sólo actúa sobre la cuenta vigente verificada y
preserva otros contextos y claves legadas (5f979047, 13/13).
La oferta del siguiente episodio (86c1af89) sucede al avance directo
del corte anterior: preferencia apagada por defecto, diálogo propio
con Cancelar primero y confirmación explícita tras verificar cuenta,
título y destino de la misma temporada. Home 31/31, Ajustes 11/11,
preferencia 8/8, poblaciones no aditivas. La cuenta regresiva automática
y el cruce de temporadas siguen pendientes.

CI pública local y Roku del corte ffdee3c3531381c51b4f66b07b7c2e127b6ba449
terminaron PASS, incluido replay 362/362; no acreditan la revisión
combinada 830bb7c8. Verificación actual y hosted pendientes; marco
visible, superposición y foco del mini en dispositivo siguen NOT_RUN.
No se selecciona LAB-0013 ni se otorga aceptación física.

Corte posterior a PR 38: fb54a997c45412d03a9cdb1565027d90479abacc.
PR 38 quedó integrado en develop cb41985d. La RTM del corte ce13b73c
se regeneró y verificó estrictamente (64 hojas, 11 914 filas,
122 957 celdas, 166 fórmulas, cero errores y dos continuaciones
lógicas íntegras); 27 etiquetas/19 claves conservadas. El ancestro
histórico requerido permanece ausente: VISTA PREVIA, no aceptación.

4e1a3ef1 incorpora el modo temporizado de siguiente episodio: exige
opt-in explícito, cuenta regresiva visible de 10 s, cancelación y
revalidación del dueño y preferencia antes de avanzar. Conserva los
modos desactivado y confirmación manual. Expiración, cancelación,
cambio de modo y temporizador retirado en dispositivo siguen NOT_RUN;
cruce de temporada pendiente. El rail horizontal b3028b25 obtuvo
7/7 dirigidos, 124/124 y 40/40 vecinos separados. 26f29dab incorpora
caché VOD acotada por cuenta/columna/género (4 entradas, 128 filas,
120 s), 16/16 dirigidos; no acredita rendimiento nativo. El resumen
de audio observado/no confirmado de 87682a2c obtuvo 12/12 locales,
sin acreditar audibilidad ni concordancia de idioma. No sumar estas
poblaciones ni transferir CI de PR 38 al candidato fb54a997. La
verificación combinada actual permanece pendiente, igual que la
cualificación física; LAB-0013 no seleccionado y sin paquete nuevo.

Al corte ae841d93e1baba2f98416250c787aa27adcf9f9e, e2fbd011
recupera foco VOD desde la instantánea de alcance vigente sólo por
ID inequívoco y acota el offset de fila; si hay duplicado o falta el
ID, vuelve al primer elemento. 24/24 controles dirigidos. La
navegación de episodios 609d1b9c admite el límite de temporadas
adyacentes ya cargadas si la identidad padre e hija es exacta:
Home 59/59, menú 12/12 y progreso 45/45, poblaciones separadas.
Después, a5afebe6 (integrado localmente en 51e9e7b0) añade
el caso de temporada adyacente conocida aún sin cargar. La respuesta
itemData del Task y diálogo propietarios revalida cuenta, título,
época y modo, ordena el hijo admitido y retira observadores/STOP
al cancelar; el aviso retirado no actúa. Home 73/73, menú 13/13,
terminal nativo simulado 47/47, BSC 132 y Gate 5/5. No se suman a
las poblaciones anteriores. 8267527b rechaza metadatos explícitos
contradictorios y extremos originales restringidos, malformados o
ambiguos sin exigir metadatos ausentes: Home84/84, regresiones de
temporadas47/47, BSC132 y Gate2/2; no se suman. No hubo proveedor
ni Roku físico.
No se selecciona LAB-0013.

Brechas funcionales de la nueva inspección
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Se contrastaron los puntos de entrada reales con las 19 claves de
planificación existentes, sin asignar nuevos IDs. En HomeScreen,
LoadCategoriesForSection usa VOD_GENRES para Inicio y RenderHeader
lo titula Recomendados; la elección Continuar viendo de una ficha
no crea un consumidor Inicio. FavItems/ToggleFavItem y la sección
Favoritos operan como canales: falta identidad por tipo multimedia,
acciones y vista de películas/series sin sintonía al entrar.
SearchCatalog cubre propiedad y paginación; ShowSearchDialog es
un diálogo de entrada, no prueba de composición integrada ni de
retorno de filtro/foco. Las cachés Live y VOD no cubren por sí mismas
portadas, metadatos de ficha/episodio, búsquedas ni deduplicación
de solicitudes en curso. SettingsScreen declara ocho paneles,
pero HighlightSettings/ActivateSetting exponen cinco acciones:
no acreditar los controles que el diseño aún no implementa.

HomeScreen OfferVodNextEpisode se consume desde finalización
confirmada; el modo temporizado no demuestra aviso anticipado
basado en posición y duración confiables ni retiro al seek hacia
atrás. La mini apertura pausada no acredita movimiento en mini
(opcional) ni frame físico. Para Audio/Video, la observación
efectiva de pista y el reloj SRT son necesarios, no suficientes:
separar implementación de aplicación/recuperación de la
medición nativa perceptual. Para el sistema visual, revisar todas
las pantallas contra composición, jerarquía, dimensiones, foco,
legibilidad, carga y comportamiento adaptable; la implementación
de funciones subyacentes no basta. No publicar capturas privadas.
Véase :doc:`/quality/recovery-verification` para criterios físicos.

La RTM sigue VISTA PREVIA por el ancestro requerido ausente
13aae673e58e478e7b4d98e19ac7b72e5c5384dc; no bloquear ingeniería
productiva por esa reconciliación ni modificar el libro directamente.

Aclaración de producto de Dirección (00:12)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

XPR no implementa ni requiere login, registro, cuentas propias,
perfiles de usuario ni autenticación adicional. En UX-01 la
autenticación histórica se interpreta únicamente como inicialización
técnica, disponibilidad del proveedor y conectividad conforme a
las interfaces autorizadas. SEC-01 conserva autorización técnica,
privacidad y control parental, no una identidad de usuario propia.
Los identificadores obtenidos del proveedor/configuración son
contextos técnicos, nunca prueba de una cuenta humana.

La persistencia local debe funcionar sin un identificador verificable
de usuario: usar un contexto estable del proveedor/configuración
que no incluya credenciales, tokens, sesión volátil ni URL privada.
La recuperación técnica de sesión no es login ni registro. No
migrar silenciosamente registros legados ambiguos ni mezclar
contextos. La evidencia anterior llamada account o scope conserva su contrato
histórico; la extensión a contexto local predeterminado se acredita
solamente mediante los controles separados del corte posterior,
descritos abajo. Ajustes, Inicio, historial, favoritos, progreso, último
canal, caché y reproducción deben operar sin requerir login.

Resultados locales posteriores a la aclaración de Dirección
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

La revisión 089ab233 integra localmente los cambios de contexto
persistente, Portal, Video, Audio y SceneGraph. En
WatchPersistenceContext, ab019c4d deriva una huella opaca del
proveedor seleccionado, sin userId en la clave local predeterminada;
16c5f81d conserva una vinculación anterior exacta cuando la migración
no puede concluir y reintenta una vez tras el arranque frío. Se
rechazan mezclas ambiguas; preservar otras colecciones y registros.
26/26 de contexto y 7/7 de retención en sus poblaciones. bffadbdb
comparte el fallo de bloqueo PIN persistente entre vistas (14/14),
sin exponer el PIN. Calidad en 089ab233: 58/58 controles dirigidos
del frente; BSC app 9/lib 135, PASS, no aprobación física.

PortalSessionState conserva el identificador técnico de sesión
requerido por el protocolo existente; no es una cuenta humana ni
la clave local de progreso. 1fa48b5a y 93ea519d: 31/31 setup,
14/14 terminal, 6+1 del lector persistido y 14/14 arranque frío.
No hubo login interactivo, registro ni solicitud adicional para
migración. No afirmar tratamiento de un proveedor distinto o
recuperación real de red por estos dobles.

Video/Audio: d7852b5f y sus ancestros dirigidos, seek 13/13 y pausa
9/9. Observación roster de subtítulos 64 controles distintos;
restauración efectiva de idioma audio y captions, con seguimiento
local separado ba9c4f75 (15/15 audio, 38/38 captions); reloj
pendiente 13/13, población separada. No sumar poblaciones
ni inferir pista audible, glifos ni sincronía. SceneGraph/Ajustes
853b06e7: 84 dirigidos (separación selección/foco, diagnóstico
honesto y datos de almacenamiento acotados); 901cbead en candidato separado, 45 controles
del runner portable, distintos. No se mide el disco ni se promete
limpieza transversal de caché por el conteo observado.

El candidato local de Catalog b141818e, separado del corte 089ab233,
proyecta Continuar viendo y Explorar catálogo con progreso real
(13/13 dirigidos). La búsqueda posterior y su integración requieren
evidencia exacta adicional. No declarar Inicio completo, favoritos
multimedia ni auditoría visual integral. No se implementan perfiles,
login, sincronización ni autenticación propia futura. PR37–39
conservan su integración; este avance posterior aún no está
publicado ni cualificado de forma combinada. Físico NOT_RUN;
LAB-0013 no seleccionado. La RTM conserva VISTA PREVIA.

Integración local 92f32def (posterior a 089ab233)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Se comprobó por ascendencia de Git la incorporación local de
ba9c4f75, 901cbead, b141818e, 34927d67 y aa92961f. El
despacho de 089ab233 distinguía esos candidatos separados:
esta revisión los integra, sin atribuir CI hospedada ni verificación
combinada a 92f32def por ello. La proyección Continuar viendo
13/13 se aloja finalmente bajo la propiedad de HomeScreen:
HomeContinueWatching.brs importado por su XML (5aa64610),
no en el archivo compartido CatalogSelection.brs; 34927d67
conserva los bytes de éste. La recuperación de la búsqueda
vigente (f1d7321d) obtuvo 12/12 dirigidos, 50/50 y 15/15
vecinos separados; no constituye búsqueda integral de todas las
fuentes ni evidencia real del proveedor.

aa92961f amplía el arnés de restauración de audio con la entrada
manual real y avisos de pista/roster efectivos (4/4). No sumar a
15/15 de restauración ni usar como prueba audible. No transferir
la QA 58/58 y BSC app9/lib135 de 089ab233 al corte posterior.
Faltan validación combinada, CI hospedada, restantes capacidades
funcionales/visuales y verificaciones físicas. LAB-0013 no
seleccionado; RTM permanece VISTA PREVIA.

Corte local de transporte, idioma y geometría
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

La corrección de mensajes Git de commits inéditos conserva sus
árboles exactos, comprobados contra el mapa de identidades local.
El corte original 621ae1df corresponde a 92f32def; los incrementos
originales de preferencia/audio 91f0c434 y e2ff1fc3 corresponden
a 99e64201 y 00ebf11c. Las identidades originales permanecen
en custodia local, sin reescribir refs remotas; no se citan como
ancestros de 608c0af3. La integración local no equivale a hosted.

7077c3cd difiere cambios de calidad/fuente TS cuando el renderer
está pausado, hasta Play explícito del mismo dueño; ante seek
no resuelto utiliza progreso confirmado. Nueve controles dirigidos
y 42 vecinos, poblaciones distintas. eaca2e27 (16 controles)
conserva HEVC indeterminado ante evidencia contradictoria de
rechazo genérico y aceptación específica Main/Main10; esto no
garantiza UHD ni descarta alternativas admisibles.

99e64201 persiste idioma local validado con recuperación ante
fallo (RED 3 PASS/5 FAIL, GREEN 15/15; 26 vecinos separados); pide sólo una pista nativa única de idioma explícito en
modo elegido y preserva selección manual. 00ebf11c expone
Ajustes automático, español e inglés y verifica el valor guardado
(10/10 de preferencia; 15/15 navegación y 7/7 widgets por separado,
geometría HD/FHD simulada).
80e1602c (seis controles) limita la heurística TS de español
a modo automático; selección explícita conserva su índice.
685a58ef separa regiones de encabezado y marco de foco de
Home/Live; no acredita composición física transversal.

Persisten ajustes de reanudación, intervalo seek, calidad,
subtítulos/tamaño/offset y pantalla, limpieza exclusiva de
caché, aviso antes del fin confirmado, Inicio integral y la auditoría visual; la nueva selección de
favoritos multimedia necesita integración/verificación combinada. Todos los resultados
audibles, glifos y mando físico siguen NOT_RUN. La revisión independiente de alcance de 608c0af3 dio 77/77 PASS;
si una selección diferida pierde elegibilidad antes de Play, falta
explicar el rechazo sin consumir silenciosamente la acción. La
verificación combinada completa y hosted siguen pendientes. No se
selecciona LAB-0013.

6615df37 corrige la frontera de Home: sólo comprobar la proyección
Continuar viendo si la fila seleccionada le pertenece; la navegación
ordinaria de episodio y cierre de ficha no dependen de ese contexto.
Los controles se conservan en la población dirigida del propietario,
sin atribuir validación física.

Catalog entregó en el candidato local c2eb40e2 favoritos por tipo:
pestañas Canales/Películas/Series, sin sintonizar al entrar; acción
explícita y propietaria de guardar/quitar. El grupo VOD separado
conserva canales y otros contextos técnicos, distingue el mismo
ID por tipo, rechaza operación cancelada, aviso retirado, fila
sustituida, bloqueo o fallo de escritura. RED 0/11, GREEN ampliado
17/17; vecinos separados: alcance favoritos12, storage3, Live
preview25, Home13, Search12, episodio84, arte17 y caché página24,
todos PASS según el especialista; BSC biblioteca 134 insumos.
No sumar a las poblaciones previas. La entrega está separada del
corte 608c0af3, en recepción local por Coordinación; no atribuir
CI combinada ni hosted antes de observar su nueva identidad.
Físico NOT_RUN, no aceptación ni LAB-0013.

Incremento local posterior al candidato 22511b86
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

En ff368a93310320478932bc33e4d3c649add6b22d, 537b4aff
permite conservar filas válidas y página admitida en la caché VOD
acotada (4 entradas, 128 filas, 120 s) cuando el total remoto es
desconocido. Mantiene la identidad del contexto técnico/columna/
género y el reintento explícito exacto tras fallo o cancelación;
no renueva la edad de la instantánea por retirar una solicitud ni
emite otra página al restaurarla. Sólo una respuesta válida puede
acreditar agotamiento. RED expandido 25/31, GREEN 31/31. Vecinos
de paginación 59/3/57/64/55/58/59 y de caché Live/retirada/Home/
Search/favoritos 7/13/13/12/22, poblaciones distintas; BSC
biblioteca 134 entradas conforme al recibo del especialista.
No cubre aún la caché transversal de arte/ficha/temporadas ni
mediciones de memoria, red o tiempo en Roku.

b8fc556d proyecta insignias rectangulares independientes del foco
y texto del idioma: ACTIVA sólo nativa confirmada, ELEGIDA para
SRT o índice TS seleccionado, APAGADOS, CARGANDO o NO DISP. En ec287174, APAGADOS exige Off observado;
SOLICITADO identifica una orden local no confirmada. El modo desconocido
no acredita subtítulos apagados: 5/5 dirigidos, sin cambiar el modo CC.
según estado propio. El foco no transfiere la marca efectiva;
no se presenta SRT elegido como render nativo acreditado. RED
11 PASS/6 FAIL a GREEN 17/17; vecinos 15/11/6/7 separados.
El código y arneses están localmente integrados en ff368a93,
sin nuevo resultado combinado ni hosted adjudicado al registrar.
La CI hospedada de 22511b86 continúa aparte. La cualificación
física de imagen/audio, legibilidad, sincronía y mando queda
NOT_RUN; RTM VISTA PREVIA y LAB-0013 no seleccionado.

Tercer incremento local de ficha, caché y transporte
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

En eca791e42f5a4810cd03bd0862d1f864f66ef48a se integran
34b71755, 5bc53f3c, 13881426 y 3e16b9af. 4d457629 es el
candidato anterior con CI hospedada en curso; no transferir su
resultado al corte posterior. Localmente, VodMetadataCache.brs
es colaborador de HomeScreen: guarda proyección de campos de
presentación de ficha/temporada por contexto técnico, identidad
exacta padre/hijo/tipo/versión. Cuatro entradas, expiración 120 s,
32 768 caracteres por entrada y listas de hasta 128 elementos;
sólo copias independientes. No cachea licencia, pistas, sesión ni
URLs de reproducción. Las referencias a arte se admiten con
límites explícitos de forma sin campos de consulta, fragmentos
ni credenciales; no se afirma caché de imagen descargada.
Retiro de dueño, reintento explícito fresco y readmisión de filas
se conservan. 18/18 dirigidos; vecinos contexto13, arte17,
directorio15, foco temporada16, orden episodio17, rail7, temporada
malformada17, orden16 y dueño ficha14/16/16/32/18 separados.
No se consultó proveedor.

La composición cinematográfica de ficha usa únicamente campos
panorámicos explícitos del contenido vigente y conserva fallback
vertical sin inferir relación 16:9 de arte genérico. El marco
rectangular, texto y regiones del mini retenido permanecen
separados. 46/46 layout (RED41P5F), 13/13 poster; no acredita
frame, z-order, tamaño de texto ni diseño de todas las pantallas
en Roku físico.

SeekIntervalPreference persiste pasos 10, 15 (predeterminado),
30 y 60 segundos, valida el valor y recupera la representación
previa ante fallo. El transporte VOD admitido lee el paso en
cada comando, acota destino, conserva pausa/propiedad y no
atribuirlo a Live. 37/37 dirigidos, vecinos ráfagas13, contexto4
y terminal13. Ajustes enlaza la acción al mismo contrato,
verifica readback antes de éxito: 11/11; sidebar17/17, widgets
7/7 y preferencia audio10/10 por separado. No se implementan
perfiles, cuentas ni credenciales; calidad, reanudación y otras
preferencias aún requieren trabajo. Proveedor, posición real,
mando, legibilidad, audio y subtítulos físicos NOT_RUN. No se
selecciona LAB-0013; RTM permanece VISTA PREVIA.

Privacidad del historial local
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Corte c49ed102d0c1b009edc4318ebfb01a37e0a9283f: 55b06677
conserva el descriptor de presentación mínimo de HistoryDescriptor
en vez de persistir el objeto de reproducción completo. Valida
contexto técnico, tipo, identidad exacta, forma de restricciones,
texto acotado y referencias de arte permitidas; no persiste rutas
de reproducción, encabezados, licencias ni payload crudo. 18/18
controles dirigidos. 40797f95 valida formas antes de evaluar
bloqueo en registros históricos: un registro legado malformado
se conserva en almacenamiento privado sin exponerlo al historial
o Continuar viendo ni interrumpir la siguiente escritura válida,
10/10 controles. No se ejecutó una purga retroactiva ni se
promete eliminación de material legado. Conservar poblaciones
separadas; no acredita privacidad transversal, almacenamiento
nativo físico, acceso real a proveedor ni aceptación del producto.
CI combinada/hosted de este corte pendientes; LAB-0013 no seleccionado.

Refinamiento de asignaciones P0 en ejecución
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Base 9935be4be10b0e8973ebb0222d97f2fb8924e498. Las reservas
generales de Dirección/Project Manager ya constaban antes de la
ejecución. Este registro precisa criterios durante el trabajo,
antes de recepción e integración; no se presenta como una
adjudicación previa retroactiva. Calidad mantuvo NO-GO de
completitud para los tres casos siguientes. No se agregan IDs,
se reutilizan las fronteras PBI/tarea del mapa de 27 etiquetas.

* SER-02 (catalog-state-boundary, P0, Video): aviso antes del fin,
  sólo si posición y duración observadas acreditan los últimos
  10 s y existe destino admitido. Revisar contrato de propietario
  entre VideoPlayer (posición/estado) y HomeScreen (diálogo,
  destino y temporizador). No confundir cuenta de pared tras fin
  con ventana desde progreso observado. Sin aviso ni avance en
  modo desactivado, cancelar evita autoavance del mismo episodio;
  seek fuera del umbral, pausa, error, reemplazo de contexto y
  eventos retirados no activan destino. Quality reproduce caso
  dirigido negativo/nominal y vecinos de transporte/episodios.
* RES-01 (storage-preferences-boundary, P0, Catalog/Library):
  eliminar progreso mediante acción explícita de título o
  episodio exacto desde Continuar viendo sin borrar historial,
  favoritos, otros episodios ni otro contexto técnico. Separar
  la proyección HomeContinueWatching del consumidor de
  persistencia; cancelar/no poder guardar conserva estado y
  selección, respuesta retirada no elimina nuevo contexto.
  Quality comprueba identidad padre/hijo, reapertura local,
  cancelación y fallo de escritura con dobles.
* CAT-03 (catalog-pagination-owner, P0, SceneGraph/Catalog):
  filtros reales Todos/Películas/Series sobre resultados propios
  de SearchCatalog, preservando consulta, páginas útiles, foco
  y desplazamiento al retornar. Separar controles/presentación
  del dueño del resultado; no crear filtros ficticios, repetir
  consulta sin necesidad ni saltar reintento parcial. Cambio de
  consulta/contexto y respuesta retirada no contaminan filas;
  las restricciones parentales aplican a toda proyección.
  Quality comprueba entrada D-pad/OK, filtro vacío/mixto, cambio
  de filtro y resultado parcial con dobles.

Los colaboradores que consumen HomeScreen se integran mediante
fronteras funcionales expresas; no asumir edición concurrente
segura del archivo completo. Coordinación resuelve solapes
antes de integrar; los responsables formales y tareas existentes
no cambian. Las pruebas dirigidas, regresiones, identidad y
CI local/hosted se registran después de recibir resultados de
cada frente. No se requiere perfil, login, sincronización ni
autenticación propia. Los oráculos físicos son separados y
todavía NOT_RUN, sin aceptación. LAB-0013 no seleccionado.

POST de los tres refinamientos P0
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

En 9d373b48b4aca10f95607a77d84fff11ce4d5c42 se recibieron
e integraron localmente los tres frentes. El refinamiento previo
consta en d5765aec; no se cambia retroactivamente su cronología.

* RES-01, 184d8d36: desde el shelf Continuar viendo, diálogo
  Cancelar primero y acción explícita de retirar el avance. Se
  revalida propietario, contexto técnico, tipo/título/temporada y
  posición guardada; se elimina sólo el registro incompleto
  inequívoco, no historial ni favoritos ni datos de otro contexto.
  Si la escritura no se confirma y conserva sus propios bytes,
  revierte y refresca sólo tras éxito. 20/20 dirigidos, 125 vecinos
  separados.
* CAT-03, 21ff239e: Todos/Películas/Series proyectan filas admitidas
  preservando consulta, orden crudo, paginación y foco inequívoco.
  Vacío por filtro no equivale a consulta sin resultados ni
  agotamiento. Mantiene recuperación de página parcial y demanda;
  26/26 dirigidos y CatalogState19/19, demanda15/15, parcial50/50
  como poblaciones separadas.
* SER-02, d0928fc6/f474e6b7: productor emite aviso sólo con
  posición/duración nativas confirmadas y destino concreto dueño
  de la reproducción. Home presenta de forma no modal los últimos
  10 s de tiempo multimedia, no reloj de pared, y consume mando
  sólo con foco explícito. Revalida destino al elegir, retira por
  contexto, diálogo, error/pausa/seek y conserva cancelación del
  propietario exacto; no confundir con el temporizador de oferta
  posterior al fin del modo opt-in. Productor14/14 y Home97/97
  separados.

Los frentes reportaron compilación de fuentes por separado;
no constituyen una nueva calificación combinada. CI combinada
y hospedada del corte integrador siguen pendientes. Se mantienen
las brechas de Inicio completo, preferencias restantes, caché
transversal, recuperación multimedia y revisión visual. No
ejecutar ni afirmar proveedor real, audibilidad, glifos, tiempo
observado en televisor ni mando físico: NOT_RUN. No se modifica
la aceptación ni se elige LAB-0013; no perfiles/login propios,
RTM VISTA PREVIA por ancestro pendiente.

El alcance administrativo de recuperación experimental (controlador
ci/workflow-publication, PR41, ancla y genealogía PR25/28) queda
reservado a Dirección. El registro acumulativo futuro se incorpora
sólo tras su despacho definitivo; esta auditoría no altera dichas
referencias ni adjudica acciones administrativas. No se regenera
el libro por este ajuste narrativo; RTM VISTA PREVIA.

Quinto incremento: presentación, inventario y reutilización
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Corte local 9c80adcecc76698c0905c59e5d79ff44a341b741. El
cuarto candidato fc816728 pasó CI exacta local; no se había abierto
su PR hospedado al registrar este resultado. Este quinto corte
no hereda conformidad combinada ni hosted.

36f0fb1a implementa tamaño y sincronización persistibles para
subtítulos SRT dibujados por la aplicación, índices de tamaño
0–2 y offset de -30 a +30 segundos en pasos de 0.5 s. Aplica
ambas fuentes locales y reproyecta el reloj observado sólo tras
guardado correcto, recarga en nuevo título sin seek ni modificar
modo global CC del OS: 12/12 dirigidos. Ajustes 8608f37a y
geometría de acción dafd9d42 exponen los controles reales,
verifican readback, foco y tope sin wrap: 15/15, sidebar21/21,
seek11/11, audio10/10, widgets7/7 separados, no suma global.
Native captions conservan comportamiento del OS; legibilidad,
glifos y sincronía física NOT_RUN.

6d896120 mantiene inventario dinámico nativo de las pistas
disponibles, incluida la muestra de cuatro idiomas más
desconocidos y duplicados; el modo preferido no filtra
inventario. Rechaza PID TS conocido ambiguo y rotula cambio
de ruta como SOLICITADO, no reproducción efectiva. 18/18
dirigidos sobre el inventario/entrada; ninguna pista se acredita
audible por etiqueta o preferencia.

bd00fa90 conserva un único Poster nativo de ficha si contexto,
título, temporada, versión, geometría y candidatos seguros de
arte permanecen idénticos, sin escribir otra vez su URI y
conservando estado/observador. Identidad opaca o cambiada,
fallo de adjunción y retiro reemplazan el dueño; el marcador
agotado permanece hasta nuevo ciclo explícito. 27/27 dirigidos.
No es una caché binaria de imágenes ni se observó HTTP,
descarga, memoria o latencia real. Calidad reprodujo 169
aserciones dirigidas en fcc9ca78, corte anterior al inventario
dinámico; su población no sustituye el CI combinado de 9c80adce.
Proveedor, interacción/imagen/audio/subtítulos físicos NOT_RUN.
LAB-0013 no seleccionado y RTM VISTA PREVIA; no cambio de
reservas administrativas.

Sexto incremento: límites de arte y posición confirmada
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

PR 44 integrado en develop 7c404369 con CI hospedada
52700510465 PASS, correspondiente a su alcance cuarto. El
corte quinto 891b4458 integra ese baseline con los avances
locales siguientes; sexto 2b0a6601cf0b95cc07b75ded4693d22d707ecd1d
agrega las verificaciones dirigidas que se describen a continuación.
No transferir el resultado hospedado a estos cortes locales.

b8835fce arma un Timer nativo one-shot de 15 s antes de pedir
el arte de ficha y mantiene el mismo plazo durante los fallback
y repintado del nodo retenido. El éxito/fallo/cierre retira el
Timer y observador; si no se puede armar el Timer o vence,
retira URI pendiente y muestra estado no disponible estático,
distinto de ausencia de fuente. Callback del Poster/Timer
retirado no altera el dueño actual. 28/28 dirigidos (incluye
los casos expandidos), modos previos default13/13 y reuse27/27
separados; vecinos arte episodio9, forma5, catálogo19, grid14,
layout46 y caché31. No se mide HTTP, descarga efectiva ni
duración real a partir de un fire sintético.

efe8e18d conserva el último punto observado en reproducción
efectiva y no avanza persistencia o presupuestos durante pausa,
buffering o watchdog pendiente. Una posición recibida en
buffering sólo actualiza la referencia del mismo plazo, sin
rearmarlo, y no reemplaza el punto válido de reintento. Sólo un
nuevo avance jugando permite confirmar recuperación y restaurar
el aviso de episodio, sin usar la misma muestra de buffering
como reproducción nueva. RED posición14P5F a GREEN19/19;
near-end15P1F a 16/16; vecinos 12/13/12 posición, 37 seek,
14 aviso, 17/16/18/17/14 watchdog y 16/13/13 watchdog
adicionales, 31/34/21 menu-readiness, poblaciones distintas.
El arnés de reintento representa estado playing para sus casos
positivos, sin retirar sus oráculos previos (2d101c58).
No se acredita reloj del firmware, imagen, avance real,
audibilidad ni presentación de subtítulos. Proveedor/físico
NOT_RUN; verificación combinada y hosted del nuevo corte
pendientes. No se selecciona LAB-0013, RTM VISTA PREVIA.


Séptimo incremento: selección efectiva y arte por episodio
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

PR 45 integrado en develop 142c8db0, CI hospedada 52701955563
PASS y 16 commits. En el quinto corte se registraron 116
dirigidos, replay362/362 y CI local402; sexto 7fae8cfb tiene
tree idéntico a 636ae4a2, 119 dirigidos, replay y CI anterior402.
PR 46 integrado b26a1c2c: base142c8db0, head7fae8cfb,
12 commits, CI local exacta y hospedada 52702938479 PASS. Séptimo
5e4a7ab2 integra las siguientes poblaciones locales sin transferir
a este corte la verificación hospedada previa.

399095bb retira una preferencia nativa confirmada anterior
sólo cuando el propietario/intento vigente observa una nueva
solicitud y pista efectiva coincidentes en otro ID único del
inventario. Conserva restauración ante discrepancia por fallback;
no cambia modo CC global. Audio9/9, CC33/33, sin duplicar
poblaciones entre película/serie ni inferir pista audible/glifos.

f632671a caracteriza juntos los helpers productivos de admisión de
pausa y viewport, con restauración ordenada, error, reemplazo y
avisos retirados, 16/16; no reproduce decodificación nativa.
29a4e6c5 administra miniaturas de episodios visibles de forma
regional, preserva filas y foco, retira observadores/URI al
reemplazar o cerrar detalle; fallback y plazo pertenecen al
dueño actual, fallo de asignación termina en estado estático.
18/18 dirigidos y 205 vecinos separados. No es caché de bytes,
medición de red ni validación visual física. QA SEC-01 registró
209 controles previos, sin negativos específicos de Live/VOD;
población previa al endurecimiento de favoritos. d4c33539
proyecta un descriptor Live mínimo, valida restricción,
conserva legado opaco y grupos ajenos sin exponer datos de
transporte y solicita licencia vigente al sintonizar. RED25P2F
a GREEN33/33. 95da3dce acota texto de presentación VOD,
rechaza rutas y caracteres de control y admite arte sólo con
autoridad y ruta válidas; conserva fallback de título válido.
RED26P8F a GREEN34/34. Merge9a2983e6 conserva ambas fases
ejecutadas; 59e105e6 registra el modo Live independiente en
el CI dirigido. No implica ejecución de CI completo ni
aceptación SEC-01; revisión transversal, red y físico pendientes.
Proveedor, dispositivo, audio y subtítulos reales NOT_RUN.
LAB-0013 no seleccionado; RTM VISTA PREVIA, sin regeneración.


Cierre documental del séptimo corte local da31bf94
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

a9cfb753 conserva el Task de primera página ante reenvío
del teclado con término y ámbito verificado idénticos; devuelve
foco al grid sin perder filtro, parciales ni dueño. Término,
página, ámbito distintos o reintento explícito mantienen la ruta
de reemplazo; resultado terminal consume dueño una sola vez.
RED2P2F a GREEN16/16, 468 vecinos con posible solapamiento.
Catalog/Quality: red real, foco y rendimiento pendientes.

f81e63f6 reinicia demora de Portal tras activación exitosa
del dueño; una caída nueva no hereda el máximo del ciclo
anterior. RED18P2F a GREEN20/20. Portal/Network: observar
pérdida/restablecimiento independientes sin login propio;
proveedor y red real NOT_RUN.

50f502b2 verifica forma parental y ámbito explícito antes de
admitir favorito VOD; mantiene filas históricas privadas opacas
en ediciones ajenas y retira sólo identidad admitida seleccionada.
La vista usa proyección segura, no datos crudos. RED37P10F a
GREEN49/49, 134 vecinos. da31bf94 registra el modo dirigido
VOD separado del Live. Security/Catalog: revisar otros
consumidores, migración y contexto; no purga retroactiva,
privacidad general ni aceptación SEC-01. Poblaciones dirigidas
y vecinos no se suman como cobertura. CI combinada del sucesor,
red/proveedor, físico e imagen/audio/subtítulos NOT_RUN.
LAB-0013 no seleccionado, RTM VISTA PREVIA sin nueva exportación.


Octavo incremento: admisión, solicitudes y presentación
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

PR 47 integrado c38929f3, 30 commits, CI hospedada
52704030216 PASS; local exacta 402/126/362/121, poblaciones
distintas. Octavo d5a1f12 local, sin transferir esa evidencia.

0831e7fe comparte validación de formas parentales conocidas
en historial, favoritos, búsqueda, detalle y caché; mantiene
bloqueados identificables, rechaza marcadores de contexto
contradictorios y conserva legado privado fuera del límite de
admisión. 97/97, con 14+1+1 fallas previas. QA NO-GO:
bypass directo de catálogo/detalle aún en corrección; no
acepta SEC-01 ni la matriz transversal.

074a7151 retiene detalle pendiente sólo por clave inmutable
de título/contexto/versión/tipo/vista, limpia al retirar y
conserva reintento explícito, 10/10. Poster nativo aprovecha la
caché compartida de texturas que documenta SDK; conservar un
nodo no demuestra descarga ni evicción propia. No hay caché
binaria XPR, presupuesto de bytes o control de evicción de
plataforma acreditados. Medición fría/caliente pendiente.

3ead69c4 reserva la burbuja de seek en y=778, alto34 y
ancho220 entre metadatos/barra, sin alterar destino horizontal
ni transporte; 10/10 geometría FHD y proyección HD, no
captura de dispositivo. 0d978445 proyecta cinco tarjetas
308×270, arte 288×162, foco rectangular y metadatos separados;
navegación horizontal, regreso arriba a temporada y preservación
del episodio exacto, OK abre ficha sin autoplay. 16/16
navegación, 19/19 arte regional de cinco tarjetas, poblaciones
distintas. Lista desde reproductor incorporada posteriormente
en b12e01ee; alcance descrito abajo.
Red, físico y revisión visual integral NOT_RUN; no selección
LAB-0013, RTM VISTA PREVIA sin nueva exportación.


Continuidad del octavo corte: lista de temporada retenida
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QA verificó fuente 02eacea2, 265 aserciones en 10 fases;
d5a1f12 tuvo public/replay combinados PASS exactos. 28be096d
sólo agregó documentos; no se transfiere ese resultado al
sucesor con código b12e01ee y carril d3f34010.

b12e01ee muestra diálogo de episodios admitidos de la temporada
actual exacta ya cargada, con dos filas por página y controles
de navegación. Requiere renderer DirectPlay playing del dueño
actual y confirmación de pausa; revalida contexto, identidad,
epoch, episodio y temporada. Cancelar, cerrar o elegir episodio
actual recupera el mismo renderer; elegir otro admitido de
forma explícita abre su ficha, no inicia reproducción automática.
No solicita otras temporadas ni carga catálogo remoto.
RED4P2F a GREEN24/24 y 178 vecinos distintos. d3f34010
registra run_retained_episode_list en CI dirigido. Video/Catalog
y Quality: validar mando, diálogo y posición/imagen/sonido en
dispositivo; físico NOT_RUN. Admisión directa SEC-01: 711ce13f entregado por agente, detalle/PIN
RED16P8F a GREEN26/26 y página RED0P3F a GREEN3/3.
El arnés histórico page_row_shape estaba obsoleto en baseline
(ENOENT), no modificado ni contado como PASS. No se reportan
bloqueadores ejecutables nuevos en esa entrega; integración y
verificación independiente exacta pendientes. No cierre definitivo,
aceptación ni LAB-0013;
RTM VISTA PREVIA sin nueva exportación.


Cierre de fuente del octavo: alcance de autorización y compilación
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

797ed9de presentó BSC FAIL BS1140 al resolver una función
compartida fuera de su alcance. 9ce78dae conserva RED BSC
y logra GREEN en app/lib al colocar el validador existente en
la fuente parental compartida. También separa permiso PIN
específico de título del grant de categoría: cerrar detalle o
cancelar contexto retira el permiso del título sin eliminar la
autorización de categoría. Rechaza ID, array y ámbito explícitos
discrepantes de respuesta. RED27P6F a GREEN33/33, 96 vecinos.

3feeba42 corrige 19 extractores de pruebas para leer el helper
real compartido una sola vez; preserva cortes históricos con
definición local única y rechaza duplicación en vez de taparla.
18 PASS, 372 controles con solapamientos, no suma de cobertura.
home-retry fuera de CI presenta fallo preexistente CurrentWatchScope
reproducido en 797ed9de; no se relaja ni acredita. Integración
847e2a38, QA previa 246 aserciones/13 fases con solapamientos;
verificación independiente exacta del nuevo corte pendiente.
Quality Gate NO-GO hasta evidencia; no aceptación SEC-01, red,
físico, nueva exportación RTM ni selección de LAB-0013.

Conciliación de corte integrado y reservas de la siguiente ola
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

En develop ``080a98a014630ab3cc87fff81982b59bbf11d7de`` se
contaron las filas explícitas del mapa, no menciones de etiquetas:
27 etiquetas, 23 P0 y cuatro P1, enlazadas a 19 claves únicas del
backlog. PR #48 integra la fuente ``82d69cbe0370ebf2276f2aa8ce7021036e2e6e8d``;
CI hospedada 52706568823 PASS, CI local 402, 131 invocaciones
dirigidas, replay 362/362, BSC host9/lib147 e histórico121/121.
No se transfiere el resultado a todas las filas ni se acredita
aceptación. Se preservan los antecedentes de fallos y NOT_RUN.

Reservas operativas por primera frontera de ejecución; cada agente
confirma el defecto local reproducible, ejecuta RED/GREEN, conserva
regresiones y entrega revisión, prueba y límite a Quality. No se
duplican PBI, tareas ni poblaciones por etiquetas compartidas.
PM mantiene WIP y BA el vínculo de aceptación; el producto no espera
la conciliación de la rama experimental.

.. list-table:: Frentes y dependencias
   :header-rows: 1

   * - Claves canónicas
     - Etiquetas
     - Reserva y criterio local
   * - startup-remote-config-boundary
     - UX-01
     - App/Network/Portal: caída y recuperación por propietario y
       etapa técnica; dos ciclos, sin acceso no autorizado ni login propio.
   * - scenegraph-navigation-controls; lab-vod-detail-poster-fallback;
       catalog-presentation-transform
     - UX-02, UX-03, CAT-01, SER-01, LIVE-01 (P1)
     - SceneGraph/Catalog: geometría HD/FHD modelada, texto, foco,
       arte ausente/vencido, regreso y cancelación. Mandos y píxeles
       de Roku real se verifican después del instalable.
   * - live-vod-attempt-state; application-state-restoration;
       playback-source-recovery; lab-vod-buffering-overlay;
       catalog-state-boundary
     - UX-04, UX-05, RES-02, VID-03, VID-04, SER-02, HOME-01 (P1)
     - Video/Catalog: combinar intento activo, pausa/búfer, cambio de
       calidad/pista, regreso, cancelación y progreso confirmado;
       rechazar eventos retirados y no iniciar reproducción por foco.
       La reserva de transporte del renderer es disjunta de la revisión
       documental; no adjudicar hasta CI y QA del candidato combinado.
   * - playback-track-controls; lab-vod-compatible-startup;
       native-media-selection; audio-track-ownership;
       subtitle-position-boundary
     - VID-01, VID-02, VID-05, AUD-01, AUD-02, SUB-01, SUB-02
     - Video/Media/Audio: auditar admisión nativa y guardas de dueño,
       perfiles/variantes observables, seek y pistas con oráculos
       sintéticos; audibilidad, visibilidad, códec y avance reales
       requieren Roku. No excluir formatos por etiqueta ni imponer Bridge.
   * - storage-preferences-boundary; catalog-pagination-owner;
       parental-policy-boundary; connectivity-diagnostics-provenance
     - RES-01, CAT-02, CAT-03, SEC-01, SET-01 (P1), SET-02 (P1)
     - Library/Catalog/Security/Network: propiedad de contexto,
       readback, caché acotada, deduplicación, parcial/reintento,
       retiro de datos temporales sin historial y privacidad. Probar
       localmente fallos/ausencia de datos; capacidad, latencia y
       respuesta real del proveedor quedan por cualificar.
   * - architecture-rtm-boundary
     - QUAL-01
     - Build/QA/BA: corte exacto integrado, admisiones independientes
       Model B vigentes y evidencia verificable; no confundir
       compilación/replay con instalación o aceptación física.

El enfoque prioriza el defecto ejecutable de transporte y el recorrido
compuesto antes de repetir campañas o construir. Los 233 pendientes
documentales tienen disposición por dependencia en
:doc:`/project-management/project-management-workbook`; no equivalen a
233 defectos ni a 233 bloqueadores de LAB-0013. P1 se ejecuta en
paralelo cuando hay ownership separado o resulta dependencia concreta
P0, sin cambiar su prioridad histórica. LAB-0013 continúa sin
selección, admisión ni construcción; pruebas físicas dependientes de
un artefacto admitido no se usan circularmente como su requisito de
construcción. Ninguna compuerta se altera.

Revisión de Inicio, Vivo y Ajustes; evidencia de la ola local
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

BA/PM revisaron fuentes del candidato local 26e4af90, no capturas
ni reproducción física. Los cuatro criterios conservan P1 salvo
dependencia directa de P0. Se asignan próximos trabajos dentro
de las claves canónicas, sin duplicar PBI ni insertar controles
que no tengan operación productiva.

.. list-table:: Brechas comprobables y siguiente asignación
   :header-rows: 1

   * - Etiqueta y clave
     - AS-IS comprobado
     - Siguiente trabajo y aceptación observable
   * - HOME-01 / application-state-restoration
     - HomeScreen.brs inicializa sólo Continuar viendo y Explorar
       catálogo; HomeContinueWatching proyecta historial/progreso
       admitidos por contexto.
     - Catalog/Library: otra fila honesta con favoritos o historial
       observado; identidad y contexto, filtro parental y deduplicación
       conservados. Vacío explícito, sin recomendaciones inventadas;
       volver restaura selección, foco no inicia reproducción. Depende
       de admisión/persistencia, revisión independiente Quality/Security.
   * - LIVE-01 / scenegraph-navigation-controls
     - LiveBrowserPresentation muestra logo/nombre, estado y
       acciones. No encontramos búsqueda de canal en LiveBrowser,
       LiveRemoteNavigation ni LiveStartupRecovery.
     - SceneGraph/Catalog: filtrar canales admitidos de categoría
       por texto; casos vacío, cancelación, cambio de categoría y
       retorno a identidad exacta. Foco/filtrado no sintoniza; conservar
       preview propietario y selección sólo por OK. Network/Quality
       revisan independencia de sintonía y evidencia física posterior.
   * - SET-01 / storage-preferences-boundary
     - SettingsScreen tiene acciones reales de audio, subtítulos
       externos, intervalo seek y siguiente episodio. Calidad y
       pantalla eran informativas en el corte auditado.
     - SceneGraph/Library: preferencia de pantalla sólo si consumidor
       real y readback coinciden (trabajo concurrente, verificar antes
       de duplicar); estudiar reanudar y preferencia de calidad con
       Video conservando decisión explícita y compatibilidad nativa.
       Fallo de escritura/ámbito y retorno deben preservar estado previo.
       QA verifica consumidor, no sólo texto del menú.
   * - SET-02 / connectivity-diagnostics-provenance
     - SettingsScreen consulta GetLinkStatus/GetInternetStatus;
       Almacenamiento muestra conteos y advierte que no mide
       disco/caché. No hay acción para limpiar caché recreable.
     - Network/Library: proyección de observaciones Portal/CDN/Video
       por etapa y frescura, desconocido si ausente, sin URL o
       credenciales; no inferir servicio por enlace. Retiro de caché
       temporal por dueño/contexto sin borrar favoritos, progreso,
       preferencias, PIN o datos de terceros; confirmación y readback
       real, fallo no afirma éxito. Security/Quality independientes.

Candidatos de la ola local, no equivalentes a aceptación física:

* c92921c8: playback-source-recovery / VID-03, VID-04, RES-02;
  guarda seek bidireccional exige renderer establecido, preserva
  recuperación ante estado desconocido. Directed renderer 27/27
  en log local; modo basado en transporte real con dobles.
* c94aa674 y bee9e592: application-state-restoration / UX-05,
  RES-02, HOME-01; completa fixture de retry con ámbito verificado
  y transferencia del snapshot real, registra modo dirigido en CI.
  Corrección de arnés, no nuevo comportamiento productivo.
* 1fa7b5b5 y 46b265fd: catalog-pagination-owner /
  catalog-state-boundary / CAT-02, CAT-03; proyección de caché
  acotada a datos de presentación, sin payload de reproducción;
  fixture ejercita identidad restaurada hacia admisión nueva de
  detalle. No mide bytes ni latencia de red.
* 95a7517d, 95bea0ca, e709aaa6: scenegraph-navigation-controls /
  catalog-presentation-transform / UX-02, UX-03, CAT-01, LIVE-01;
  spinner Setup centrado/retirado al ocultar; corrige fixtures de
  layout con índice y total desconocido y runner de fuentes exactas,
  no sustituye verificación de píxeles.
* ed13071e y 79c0ad1b: subtitle-position-boundary / SUB-01,
  SUB-02; conserva cues seleccionados pero oculta texto hasta
  asentarse seek y reloj de renderer propietario. Compilación
  local app/lib; no prueba subtítulo visible ni sincronía perceptual.
* 56e6bd8f: live-vod-attempt-state / application-state-restoration /
  RES-02, UX-04, UX-05; arnés compuesto de cierre Home, progreso
  y retiro del reproductor con selección diferida/cambio de contexto;
  negativo de mutación detectado en ejecución local. No representa
  reproducción ni red autorizada.

26e4af90 incorpora al carril dirigido geometría Live y viewport
de catálogo, recorrido compuesto y reloj de subtítulos. Registro de
ejecución no equivale a resultado CI hospedado del candidato.
Los resultados exactos combinados y su revisión independiente se
adjudican al recibir el corte; LAB-0013 sigue NO-GO, sin cambio en
autoridad, aceptación, instalación, publicación ni RTM.

Corte combinado local y brechas de aceptación pendientes
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Base de revisión del producto 3fa647191d086eca4a5b6025580b404122bd71dc,
árbol d9a0a99f38f6253b8f6460e87575e69e2baa3e81. Se conserva
el mapa 27 etiquetas / 19 claves (23 P0, cuatro P1), sin alta
de PBI ni adjudicación por acumulación de aserciones. La revisión
de fuentes y resultados dirigidos disponibles de los siguientes
incrementos no constituye CI hospedada de este corte.

* 2679ffd7: SET-01 / storage-preferences-boundary y UX-02 /
  scenegraph-navigation-controls. ScreenModePreference comparte
  contrato de Registry, selección/relectura y geometría entre
  Settings y VideoPlayer; restaura valor anterior ante fallo.
  19/19 dirigidos locales; deja de ser pantalla informativa.
  Falta comprobar formato visible y preferencia tras reinicio
  físico; no se promueve SET-01. Reanudar/calidad siguen pendientes.
* c327dc37: UX-02 y VID-04, scenegraph-navigation-controls y
  lab-vod-buffering-overlay. Contorno explícito de foco para
  Reintentar/Regresar, conserva exclusión y acción del dueño.
  14/14 foco y 13/13 denegación separados; rutas de recuperación
  no modificadas. Falta mando, legibilidad y error visible real.
* aaa7c6f2 y 93c017f5: UX-02/UX-04/CAT-01, claves
  scenegraph-navigation-controls, live-vod-attempt-state y
  catalog-presentation-transform. Corrigen los fixtures de
  viewport para cargar geometría y preferencia productivas y
  la expectativa de selección cian sin anillo en rail de
  categoría. Conservan los controles previos; no cambios de
  fuentes productivas en esos dos commits ni oráculo de píxeles.
* 7ab57e15: RES-01/SEC-01 y storage-preferences-boundary /
  parental-policy-boundary; vincula migración pendiente al
  ámbito histórico comprobado y sucesor local, rechaza marcador
  sustituido sin borrar datos, conserva reintento ante rotación
  válida. El digest verifica consistencia, no identidad de cuenta
  ni autenticación criptográfica. Pruebas de Portal y persistencia
  en el incremento; validar exacto combinado y readback físico.
* 12527d94: UX-05/CAT-03/SEC-01 y application-state-restoration /
  catalog-pagination-owner / parental-policy-boundary. Si cambia
  ámbito en búsqueda, retira dueño de progreso y renderer activo
  o retenido antes de cerrar, y restablece grid vacío sin petición.
  RED5P11F a GREEN16/16 local, modo dirigido registrado en CI.
  No acredita ausencia de audio posterior físico.
* c243b587: CAT-02/LIVE-01/SEC-01 y catalog-pagination-owner /
  scenegraph-navigation-controls / parental-policy-boundary.
  Caché Live sólo de proyección de presentación, ámbito válido,
  120 s estrictos (caducidad también por retroceso del reloj),
  FIFO categorías4/listas12, máximo512 filas y 131072 caracteres
  serializados por entrada; reintento explícito evita reutilizar.
  Retiro del contexto borra los stamps y caché, no persistencia.
  Pruebas dirigidas y vecinas locales; no mide bytes, HTTP,
  memoria física, frío/caliente ni implementa aún limpiar caché
  desde Ajustes. No declara completa la caché transversal.

Los 23 criterios P0 carecen todavía de aceptación integral. Para
evitar hacer equivalentes un defecto de fuente verificable y una
observación de dispositivo aún no ejecutada, PM/BA conservan esta
distribución exhaustiva (sin repetición de etiquetas):

.. list-table:: Prioridades y dependencias para cerrar P0
   :header-rows: 1

   * - Etiquetas (23 en total)
     - Propietario y comprobación local ejecutable
     - Dependencia de aceptación
   * - UX-01
     - App/Network/Portal: recorrido de inicialización técnica y
       caída/restablecimiento, estado observado y cancelación sin
       pantalla de login; localizar cualquier fallo reproducible.
     - Servicio autorizado y arranque/retorno físico.
   * - UX-02, UX-03
     - SceneGraph/Catalog: geometría, texto y foco de todas las
       vistas, arte/placeholder y estado terminal; mantener tema azul
       y reserva de mando, no confundir fixture corregido con UI nueva.
     - HD/FHD reales, D-pad, captura y legibilidad.
   * - UX-04, UX-05, RES-02
     - Video/Catalog: recorrido compuesto pausa, mini, fullscreen,
       cambio calidad/pista, contexto y error; revalidar retiro de
       búsqueda 12527d94 y mutación del cierre 56e6bd8f.
     - Continuidad, posición y ausencia de audio oculto físicos.
   * - VID-01, VID-02, VID-03, VID-04
     - Video/Media/Network: transporte admitido, ráfagas/seek,
       estado desconocido, pausa/búfer y progreso tras recuperación;
       distinguir denegación terminal y no reintentar indefinidamente.
     - Mando, posición/tolerancia por fuente, imagen y primer avance.
   * - VID-05
     - Media/Quality: características declaradas/observadas,
       variantes y capacidad nativa AVC/HEVC/HD/4K, estado desconocido
       y alternativa compatible; sin dependencia Bridge.
     - Decode real HD/4K en equipos diferenciados, medios autorizados.
   * - RES-01
     - Library/Video: conservar identidad y progreso confirmados,
       reabrir/reiniciar, migración comprobada y fallo de escritura;
       no borrar historial/favoritos de otro contexto.
     - Registro y minuto tras cierre/reinicio físicos.
   * - AUD-01, AUD-02
     - Audio/Media: probar menú/selección de todos los IDs ofrecidos,
       preferencia Automático/Español/Inglés independiente del roster;
       propiedad y estado efectivo después de sustituir fuente.
     - Pista audible real y posición en película y episodio.
   * - SUB-01, SUB-02
     - Subtitle/Video: descargar/seleccionar pista permitida, reloj
       propio y cue tras seek/cancelación, limpieza sin duplicación,
       ajustes externos y Off nativo verificado.
     - Texto visible, sincronía, región segura y Off físico.
   * - SER-01, SER-02
     - Catalog/Video: temporada y episodios por ID, retorno exacto,
       lista retenida, aviso cancelable últimos10 s confirmados y
       selección del sucesor real según política.
     - Orden, mando, avance de episodio y recuperación físicos.
   * - CAT-01, CAT-02, CAT-03
     - Catalog/SceneGraph: estados por región, cachés acotadas,
       partial/retry, deduplicación, búsqueda/retorno y cancelación.
       Medir lo observable en fixture sin inventar HTTP ni bytes;
       cache Live c243b587 no completa todos los consumidores.
     - Arte y carga reales, memoria/red, foco, proveedor autorizado.
   * - SEC-01
     - Security/Library/Portal: matriz de admisión por título,
       categoría, contexto y persistencia; marcadores de migración
       ambiguos y eventos retirados; no divulgar datos privados ni
       comprometer controles parentales.
     - Recorridos PIN/retorno/aislamiento reales; sin ampliar acceso.
   * - QUAL-01
     - Build/Quality/BA: integrar candidato exacto, verificación
       independiente, CI y admisiones de Modelo B conforme a
       controles vigentes; investigar fallos reales antes de emitir.
     - Instalación, cualificación física y publicación estable son
       decisiones independientes, no condiciones circulares de build.

Cada comprobación local se cierra sólo si pasa sobre el corte
identificado y queda trazada a su criterio. Los controles todavía
ejecutables no equivalen automáticamente a defectos confirmados.
La evidencia física se obtiene del instalable admitido, sin
atribuirla a Linux, dobles, compilación ni CI. HOME-01, LIVE-01,
SET-01 y SET-02 permanecen P1 en paralelo; no se cambian prioridades
de los criterios por su clave compartida. LAB-0013 no seleccionado
en este corte; no se modifica LAB-0012, C06, BLD07, Quality Gate
ni la condición VISTA PREVIA de RTM.

Siguiente ola de candidatos locales (Inicio, catálogo y Ajustes)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Los siguientes incrementos pertenecen al desarrollo local, no
a la línea experimental. Integraciones locales observadas
d38a9ec3, f96a1177, b9ed590a, 255fd0ed y 116aeceb; sin declarar
CI hospedada del combinado ni aceptación de LAB-0013.

* 9d070bf5, CAT-02/CAT-03 / catalog-pagination-owner: snapshot
  de búsqueda conserva consulta/filtro y edad original al regresar,
  sólo descriptores admitidos (128 filas, límite 131072 caracteres),
  caduca a 120 s o retroceso de reloj; elimina resultados vencidos,
  no consulta y exige OK para actualización. Cambio de contexto
  no autoriza reutilizar filas ajenas. Sin medición HTTP ni red.
* e1ec1fba, HOME-01 / application-state-restoration: fila local
  de vistos recientemente, independiente de Continuar viendo y
  Explorar catálogo, proyecta sólo historial VOD admitido; regreso
  por título y padre exactos, sin autoplay ni paginación remota.
  21 controles dirigidos reportados; falta presentación y mando
  físicos. No constituye sistema de recomendaciones.
* 424b24d9, SET-01/VID-05 / storage-preferences-boundary y
  native-media-selection: preferencia inicial Automático, 480,
  720, 1080 y 2160 validada con readback; la capacidad nativa
  precede al ranking de distancia en calidad, no oculta variantes
  ni convierte códec. Regresión independiente de reproducción
  autorizada y verificación de resolución real pendientes.
* bfc297f1, UX-02/SET-02 / scenegraph-navigation-controls y
  connectivity-diagnostics-provenance: diagnóstico conserva
  foco y dueño de overlay; reinicio de sesión técnica exige OK
  posterior a liberar tecla, no agrega login de usuario. 13
  controles dirigidos reportados, no acreditan Portal real.
* d2979e79, CAT-02/LIVE-01/SEC-01 /
  catalog-pagination-owner y parental-policy-boundary:
  caracterización del parser Live sin cambio productivo; distingue
  alias omitido de lista explícitamente vacía y preserva caché,
  filas y foco válidos. 16 controles y tres mutaciones negativas
  reportadas; no confundir la caracterización con corrección
  de flujo real o acceso efectivo al proveedor.

Siguiente WIP en claves existentes: LIVE-01 búsqueda por canal
(ya en ejecución separada, evitar duplicar ownership); SET-02
retiro explícito de caché recreable sin tocar persistencia;
SET-01 preferencia reanudar con lectura efectiva por Video.
Conservar los criterios de la revisión de P0/P1 anterior y no
afirmar cierre hasta que el candidato exacto supere verificación
independiente, CI y sus condiciones de aceptación aplicables.

Cierre de tres brechas locales P1 y verificación por corte
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

La revisión 5d723d1a54d051d111a37ec5143a0610f6c358b8
(árbol 291ce82315f572c3a9f09ad7c8910e1390a53fff) obtuvo
public/Roku local PASS: 143 invocaciones dirigidas, replay
362/362 y contrato histórico 121/121, poblaciones distintas.
El candidato combinado posterior 8037d255d5cd0777ddb9609024b1641b05506cba
(árbol a8470ccadc712883f52b59553f9736e6886e008f) conserva
las integraciones siguientes. Sus verificaciones completas
siguen pendientes de recepción; no transferir PASS por ascendencia.

* LIVE-01 / scenegraph-navigation-controls: 241c6d83 materializa
  búsqueda local en categoría actual por nombre (máximo128
  caracteres), proyecta índices originales sin sustituir catálogo
  ni sintonizar por foco; cancelación devuelve identidad/offset,
  conserva vista previa propietaria. 30ad176d verifica callbacks
  de teclado retirado al cambiar contexto. 38/38 dirigidos,
  integración 8037d255. Restan mando, imagen, audio y proveedor real.
* SET-02 / connectivity-diagnostics-provenance: 8e2b4203 agrega
  acción de limpieza de caché temporal confirmada, ámbito actual
  verificado, rechaza dueño de catálogo aún activo. Retira cachés
  Live/VOD, metadatos y snapshot búsqueda; conserva vista actual,
  reproductor, caché nativa de arte, sesión técnica, historial,
  favoritos y preferencias. 24/24 dirigidos reportados; no afirma
  bytes liberados ni toda la caché de plataforma. Integración
  59cd6dc2. Restan observaciones reales por etapa Portal/CDN/Video,
  rendimiento y almacenamiento físico.
* SET-01 / storage-preferences-boundary y RES-01: 08cc3628
  persiste preferir Continuar o Desde el principio como primera
  acción del diálogo obligatorio; no inicia reproducción por
  cambiar Ajustes ni modifica progreso. 808ba801 verifica readback,
  rollback/confirmación y orden explícito del diálogo propietario.
  27/27 y 13/13 controles separados; integración 1e266518.
  Preferencias funcionales de pantalla y calidad (2679ffd7,
  424b24d9) y fila vistos recientemente (e1ec1fba) quedan como
  avances previos, sin repetir poblaciones.

Con 69e3ca43 se registran los carriles de prueba respectivos;
se conserva el mapa 27/19 y las 23 etiquetas P0 sin aceptación
integral. PM/BA distinguen tres brechas implementadas localmente
de las obligaciones físicas y de los fallos de fuente que Quality
reproduzca sobre el nuevo corte. No se declaran 23 bloqueadores
del build por falta de aceptación física. QA identifica los
pendientes ejecutables exactos tras finalizar la campaña
integrada; las admisiones del Modelo B son independientes de
la instalación y publicación estable. PR25/28 concluidos en
rama experimental, no se mezclan resultados con producto ni se
reabre infraestructura privilegiada. No se selecciona ni emite
LAB-0013 en este registro.

Última conciliación local antes de verificación combinada
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Corte 20298550aa7e65fc36ab32b097d3fe6201be40d7,
árbol f11dede3103615b74a09efdf6eac3ad3cecfc6de. Se
conservan las 27 etiquetas y 19 claves; el PASS local completo
143 dirigidas/362 replay/121 histórico de 5d723d1a y las
observaciones independientes de propiedad/visual proyectada
sobre 8037d255 son antecedentes de sus respectivos cortes.
No equivalen a campaña completa del candidato nuevo ni a
evidencia visual de Roku físico.

* LIVE-01 / scenegraph-navigation-controls: 54b98a31 corrige
  discrepancia entre foco virtual del renderer y mando cuando
  canal original restaurado no pertenece a filas filtradas.
  Conserva dueño, búsqueda local y selección/preview; 41/41
  dirigidos, incluyendo ciclo de restauración y operación
  posterior. No se atribuye prueba de mando o sintonía física.
* SET-02 / connectivity-diagnostics-provenance: 98d593e4
  proyecta renovación técnica requerida/en curso/bloqueada
  y contexto guardado sin inferir acceso. Video sólo si visible
  y generación del estado coincide con solicitud vigente.
  Estado declarado no acredita imagen/sonido ni avance.
  18/18 dirigidos, DNS/HTTP/CDN sin observación directa,
  no consulta endpoints ni divulga credenciales.
* 48ebb1f2 y 60b715fe conservan extracción de identidad de
  shelf productiva en fixtures compuestos y quitan dobles
  duplicados; no cambios de producto, reducción de aserciones
  ni sustitución de contrato. d2979e79 sigue caracterización
  de esquema Live legado (16 y tres mutaciones negativas),
  no corrección de parser. Reejecutar en el combinado.

Las 23 etiquetas P0 permanecen sin aceptación integral. La
conclusión local de estos encargos P1 reduce brechas de
implementación, no acredita otros criterios ni obliga a
tratar las pruebas físicas pendientes como defectos de
fuente. Quality debe comprobar campaña exacta combinada
y registrar sólo fallos ejecutables demostrados como
bloqueadores locales; ante ausencia de resultado se mantiene
desconocido, no PASS. PM/BA preservan dependencias de
instalable admitido, instalación, reproducción y publicación
estable en sus compuertas independientes. LAB-0013 no se
selecciona ni se construye por este registro; RTM VISTA PREVIA.

Disposición de entrada a cualificación de integración
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

PM/BA concilian las condiciones de la autorización de rediseño
v1.0.0 con la revisión QA de fuentes 20298550 y el corte
documental integrado 3b94b8caca8b184f1d198082b282e41780784edc
(árbol b75364401d072d340b5214d29d557b33cbfb552f):

* CAT-02, sección 7.2: precarga próxima/visible se materializa
  por ventanas acotadas de render y páginas siguientes con
  dueño. HomeScreen.MaybeLoadMoreVod permite demanda cerca
  de las dos filas restantes o filtro insuficiente, rechaza
  solicitud simultánea/página fallida y respeta total conocido;
  OnVodPageResp no encadena sin avance y acota continuación
  automática filtrada. No se interpreta como obligación de
  descargar fuera de pantalla indiscriminadamente ni como
  garantía de caché binaria, memoria o latencia medidas.
* CAT-03/HOME-01: sugerencias y títulos populares son
  condicionales a datos reales disponibles; no fabricar
  tendencias ni recomendaciones a partir de historial. La
  exploración y búsqueda existentes no se presentan como
  sugerencias implementadas cuando faltan entradas autorizadas.
* UX-02: contracción de rail condicionada a retorno seguro;
  RenderRail y VisualTheme conservan ancho fijo 300 en el corte.
  No se afirma una animación o contracción implementada. La
  navegación/foco y geometría acotada existente conservan el
  criterio básico; la opción visual condicional se evalúa con
  mando y retorno seguros antes de cambiar el layout.
* SET-02: limpieza temporal confirmada y proyección de estados
  técnicos Portal/Video se materializaron; la ausencia de
  observación DNS/HTTP/CDN se informa explícitamente. Diagnóstico
  real bajo contrato significa estado observado, no inferir acceso
  por enlace o contexto guardado. Sin pruebas activas adicionales
  ni éxito de servicio inventado.

QA no informó defecto P0 confirmado en las fases examinadas;
esto no constituye prueba exhaustiva ni cierre de las 23
etiquetas. Evidencia local pendiente: completar campaña exacta
combinada y su revisión independiente, comprobar integridad,
procedencia y admisiones del corte Model B por Quality Gate.
Cualquier fallo nuevo reproducible se registra con criterio,
fuente y propietario antes de proponer admisión. No se cambia
la compuerta ni se concede autorización mediante este texto.

Después de construir un corte admitido, permanecen por
cualificar físicamente UX-01 a UX-05 (arranque, estado de red,
foco, pixel/arte y continuidad); VID-01 a VID-05 (mando,
seek real, buffer/error y decode AVC/HEVC HD/4K); RES-01/02
(persistencia y posición con audio/video); AUD-01/02
(audibilidad/pistas); SUB-01/02 (glifos visibles/sincronía);
SER-01/02 (temporadas, mando, fin y siguiente episodio);
CAT-01 a CAT-03 (red, datos, memoria, frío/caliente y foco);
SEC-01 (recorridos de autorización/aislamiento); QUAL-01
(instalación y cualificación independiente de la construcción).
Los cuatro P1 mantienen sus criterios físicos correspondientes.
No usar estas observaciones dependientes del instalable como
prerrequisito circular de emitir el artefacto. 27 etiquetas,
19 claves y 23 P0 sin aceptación integral se conservan.

Integración hospedada y opciones condicionales materializadas
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

PR #49: head 3b94b8caca8b184f1d198082b282e41780784edc,
merge ea393076eb7ab09fdfeadad2db933828c8bdd307 y árbol
b75364401d072d340b5214d29d557b33cbfb552f coincidente.
CI 52720624403 verify SUCCESS y limpieza 52721256833
verify/cleanup SUCCESS comprobadas en el conector.
Resultados locales sobre el corte exacto: 402 controles CI,
151 invocaciones dirigidas, replay 362/362 e histórico121/121;
poblaciones distintas, no aceptación integral.

Candidato posterior local 925b3fa7fa6a41a08ac4f377b14361150e8a4256
(árbol f2c94062be6f769b1c951ef4c31ffdc245e4751f) incorpora
las siguientes opciones condicionadas, que ahora sustituyen
las limitaciones de AS-IS documentadas en la sección anterior:

* UX-02 / scenegraph-navigation-controls: 6e308246 añade rail
  compacto mediante acción enfocable en vistas de catálogo,
  preserva selección, cardinalidad y preferencia; Live conserva
  geometría fija. 14 controles dirigidos locales. a67c0337
  actualiza arnés legado con el controlador Live real,
  conserva sintonía explícita, verificación de grid 15 y 16
  controles reportados en modos separados. No confundir
  corrección de fixture con función nueva.
* 7ce152e3 corrige recomposición del rail antes de pintar
  favoritos por tipo: recupera geometría compacta de catálogo
  sin mover preview Live, cambiar dueño ni iniciar reproducción.
  RED1P2F a GREEN3/3 local, otro modo dirigido en CI.
* CAT-03/HOME-01 / catalog-pagination-owner y
  application-state-restoration: aa363a0f ofrece hasta tres
  títulos reales del historial VOD admitido del contexto
  vigente, texto máximo96, deduplicación insensible a mayúsculas,
  sin IDs técnicos, filas bloqueadas ni historial ajeno.
  Revalida autorización/título al elegir y sólo entonces
  solicita búsqueda; cancelar o cambiar contexto no consulta.
  25 controles dirigidos y 31 reportados en poblaciones
  del incremento; no afirmar tendencias ni títulos populares
  del proveedor, que siguen condicionados a datos reales.

Coordinación recuperó privadamente el artefacto de baseline
con huella exacta comprobada (prefijo 7d69), mediante Library.
No se publica el archivo ni se incorpora al historial;
su comprobación de custodia no sustituye evidencia del nuevo
corte. Admisión se verifica exclusivamente con las identidades
y contratos completos en el expediente autorizado.

Se conserva 27 etiquetas/19 claves, 23 P0 sin aceptación
integral. El candidato posterior requiere sus propios controles
exactos, no hereda CI hospedada de PR #49. Los P1 condicionales
recién materializados aún requieren prueba de mando, foco,
visibilidad y datos autorizados cuando corresponda. Sin
promoción por este registro, RTM VISTA PREVIA sin nueva
exportación. Instalación, aceptación física y publicación
estable permanecen independientes.

Hito de construcción privada LAB-0013
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

La ejecución verificada del Modelo B 2.0.57 corresponde
exclusivamente a la fuente ed37803895fa044669894a659f7725e01dd01757
y herramientas 3ec1352192ae361a6d7503ff08c46ae3521056cf (PR #51,
merge 6e1b4e62a9cc1b00234cf55d7f50263fbabd32c6). CI hospedada
52723355760 y posmerge 52723902984 PASS; admisiones independientes
de ambas fases positivas, construcción exit 0, CRC e identidad
byte a byte de biblioteca embebida verificados. Se conserva la
identidad del expediente y material de instalación sólo en
custodia privada. No se publican autoridades ni huellas del ZIP.

QUAL-01 avanza por la construcción privada verificada del corte
especificado; no por una aceptación física. Las verificaciones
ejecutadas no identificaron defecto P0 local confirmado en sus
poblaciones, sin afirmar cobertura exhaustiva. Se conservan 27
etiquetas / 19 claves y 23 P0 sin aceptación integral, cuatro P1
con sus criterios y el estado RTM VISTA PREVIA. Runtime,
instalación y publicación estable NOT_RUN/no ejecutadas. Los
LAB anteriores y las compuertas de instalación y promoción
permanecen independientes.

El registro canónico del hito está en
:doc:`/project-management/execution-register`. Tras la
autorización independiente, Quality y BA aplican
:ref:`xpr-redesign-physical-extension` por dispositivo y medio
autorizado; no se heredan resultados físicos históricos ni se
declara terminado el rediseño por construcción satisfactoria.


Disposición posterior a la adjudicación de LAB-0013
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dirección reconoce la integración de los PR #49 a #52, el corte
productivo integrado babff5d9961b9ebb2a38b9555c2a826c952f5898 y la
construcción y admisión privada de LAB-0013 sobre la fuente exacta
ed37803895fa044669894a659f7725e01dd01757. La recuperación experimental
de los PR #25 y #28 queda concluida en su línea independiente. No se
reabren esos PR ni se alteran los laboratorios inmutables 0010 a 0013.

La adjudicación no equivale a aceptación funcional, cualificación
física, promoción a test/main ni publicación estable. Dirección
realizará la instalación manual supervisada del ZIP exacto, previa
verificación de identidad, integridad y recibo de admisión. Quality
y Roku Engineering preparan los recorridos; PM y BA conservan el
vínculo a los PBI y criterios existentes.

La tabla conserva las 27 etiquetas, 19 claves canónicas, 23
prioridades P0 y cuatro P1. R1 a R10 identifican únicamente el orden
de las filas del protocolo :ref:`xpr-redesign-physical-extension`,
no son nuevos identificadores de RTM. Las especialidades son
carriles de ejecución; el propietario formal no se reasigna.

En cada fila se preserva la implementación concreta, verificación
local por alcance y evidencia de integración de los antecedentes
precedentes. La CI exacta y la admisión del corte no imputan PASS a
todos sus oráculos. El estado físico inicial es NOT_RUN por separado
para 3940MX y 3930RW; evidencia física por recibir y revisar.
La aceptación integral sigue pendiente en todas las filas, incluso
QUAL-01, cuya parte de construcción/admisión privada sí está
adjudicada. Los P1 no cambian de prioridad ni de condiciones.

.. list-table:: Correspondencia para la campaña física
   :header-rows: 1

   * - Clave canónica
     - Etiquetas y prioridad
     - Especialidad
     - Recorrido y oráculo pendiente
   * - startup-remote-config-boundary
     - UX-01 P0
     - App/Network/Portal
     - R1: proveedor autorizado, arranque y recuperación de red reales.
   * - scenegraph-navigation-controls
     - UX-02 P0; LIVE-01 P1
     - SceneGraph/Catalog
     - R2 y R8: foco, píxeles, retorno, búsqueda y sintonía deliberada.
   * - lab-vod-detail-poster-fallback
     - UX-03 P0; CAT-01 P0
     - Catalog/SceneGraph
     - R2 y R3: arte, estado de carga/ausencia/error, plazo y región visibles.
   * - live-vod-attempt-state
     - UX-04 P0; RES-02 P0
     - Video/Audio/Architecture
     - R5 y R10: frame, pausa, propiedad, minuto, pistas y ausencia de audio oculto.
   * - application-state-restoration
     - UX-05 P0; HOME-01 P1
     - Catalog/Video/Library
     - R2, R5 y R10: regreso exacto, filas de datos admitidos y retiro de dueño.
   * - playback-track-controls
     - VID-01 P0
     - Video
     - R4: Play/Pause directo, con OSD visible y oculto; una operación efectiva.
   * - lab-vod-compatible-startup
     - VID-02 P0
     - Video/Media
     - R4: ráfagas, aterrizaje real, tolerancia por medio y continuidad.
   * - playback-source-recovery
     - VID-03 P0
     - Video
     - R4: pausa, búfer, expiración y destino acotado sin heredar otro título.
   * - lab-vod-buffering-overlay
     - VID-04 P0
     - Video/Network
     - R4 y R5: primer avance real, recuperación, plazo y mensaje terminal.
   * - native-media-selection
     - VID-05 P0
     - Media/Quality
     - R5: AVC/HEVC, resolución, perfil y medio según capacidad nativa; MP4/HLS/TS donde existan.
   * - storage-preferences-boundary
     - RES-01 P0; SET-01 P1
     - Library/Video/SceneGraph
     - R9 y R10: lectura efectiva, minuto al reabrir, persistencia y acción explícita.
   * - audio-track-ownership
     - AUD-01 P0; AUD-02 P0
     - Audio/Media
     - R6: inventario ofrecido, activa y audible diferenciadas; película y episodio.
   * - subtitle-position-boundary
     - SUB-01 P0; SUB-02 P0
     - Subtitle/Video
     - R6: cue, legibilidad, sincronía, cambio de fuente, seek y Off sin residuos.
   * - catalog-presentation-transform
     - SER-01 P0
     - Catalog/SceneGraph
     - R3 y R7: temporada, episodio, orden y foco de retorno.
   * - catalog-state-boundary
     - SER-02 P0
     - Catalog/Video
     - R7: sucesor permitido, límites de temporada, aviso, cancelación y fin.
   * - catalog-pagination-owner
     - CAT-02 P0; CAT-03 P0
     - Catalog/Library/SceneGraph
     - R3 y R9: deduplicación, parcial/reintento, consulta y caché fría/caliente; medir sólo lo observable.
   * - parental-policy-boundary
     - SEC-01 P0
     - Security/Portal/Library
     - R8 y R10: aislamiento A/B, PIN por título/categoría, retiro, privacidad y migración.
   * - architecture-rtm-boundary
     - QUAL-01 P0
     - Build/Quality/BA
     - R1: construcción/admisión reconocidas; instalación y cualificación física aún sin ejecutar.
   * - connectivity-diagnostics-provenance
     - SET-02 P1
     - Network/SceneGraph
     - R9: limpieza confirmada sólo de caché autorizada y diagnóstico por etapa; DNS/HTTP/CDN desconocidos si no observados.


Ejecutar primero la campaña en Roku Express 4K 3940MX y después
en Roku Express HD 3930RW. Registrar el resultado y la primera
capa observable de falla por etiqueta, equipo, medio e intento.
Separar capacidad de decodificación, resolución de fuente, interfaz
y salida. No convertir una limitación del dispositivo en defecto ni
en PASS; si falta medio, autorización o capacidad, conservar
NOT_RUN y su motivo para el oráculo no observado. Quality revisará
las evidencias individuales; Dirección conserva la aceptación.
No exponer credenciales, identificadores, títulos privados ni
capturas en registros públicos.

No se confirmó un defecto P0 local en las poblaciones verificadas;
eso no demuestra ausencia exhaustiva de fallas. PM/BA no convierten
23 criterios pendientes de aceptación en 23 defectos. Los cuatro
P1 tienen avances productivos concretos integrados: filas de Inicio
y sugerencias condicionadas a datos reales, búsqueda Live, readback
de preferencias y limpieza temporal confirmada/diagnóstico
observado; todavía requieren sus oráculos completos.

Mientras se recibe evidencia física, las revisiones ejecutables
independientes conservan valor: evaluación visual AS-IS/TO-BE por
vista; pruebas negativas de contexto, migración y admisión; caché
por dueño, deduplicación y demanda acotada, sin inferir HTTP ni
memoria física; y estudio de capacidades multimedia soportadas,
sin trasladar resultados de Linux/FFmpeg a Roku. Se asigna una
corrección únicamente al identificar una brecha concreta y
reproducible, conservando RED/GREEN y regresiones. No se genera
LAB-0014 por acumulación, ni se permite instalación automática,
borrado indiscriminado o retorno sin autorización específica.

La RTM verificada del hito de babff5d9 permanece VISTA PREVIA
por el ancestro histórico ausente
13aae673e58e478e7b4d98e19ac7b72e5c5384dc. Se conservan sus 233
unidades pendientes (197 revisión semántica y 36 conciliación),
antecedentes, denominadores y estado de aceptación. No se
regenera otro libro sin un cambio material; véase
:doc:`/project-management/execution-register`.

Corrección posterior a LAB-0013: inventario nativo tardío
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Sobre el corte babff5d9 se reprodujeron dos fallas por el orden
de avisos asíncronos, sin modificar el laboratorio admitido:

* AUD-02: 7a505ebb RED 12 PASS/2 FAIL a 3447d155 GREEN 14/14.
* SUB-02: 4ce5093e RED 38 PASS/2 FAIL a 149dc666 GREEN 40/40.

Los arneses run_audio_tracks_owner y run_caption_roster
ejecutan funciones productivas; comprueban propiedad del
intento, rechazo de epoch, ID o idioma ambiguo, solicitud
sustituida y restauración de alternativa única. Para CC
comprueban además Off/overlay y modo condicional conservado.
Quality reprodujo los cuatro cortes independientes con Node
22.16.0 y BRS 0.45; las compilaciones independientes de app
y biblioteca (BSC 0.73.9, 9/153 entradas) pasaron. Las
poblaciones vecinas no se suman a estos controles.

Estas correcciones no atribuyen audio audible ni subtítulos
visibles/sincronizados a pruebas sintéticas. Los oráculos de
AUD-01/02 y SUB-01/02 continúan pendientes por dispositivo.
No se reconstruye LAB-0013 ni se adjudica otro laboratorio.

Corrección posterior a LAB-0013: persistencia incierta
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

SEC-01/RES-01/UX-01: el arnés de persistencia reprodujo la
consolidación directa de una restauración parcial tras una
falla repetida de escritura, y la falta de retiro de acceso
al registro incierto. RED 3edfe0ea (36 PASS/6 FAIL), ampliado
2c4f8bb9 (36 PASS/9 FAIL), pasó a d60ee869 (45/45). La
revisión independiente detectó que la reserva tardía del
campo compartido podía fallar: RED c8074cfc (48 PASS/12 FAIL)
y GREEN 7471ac3f (60/60). La reserva de estado se confirma
antes de mutar las colecciones, y únicamente se libera tras
confirmar la migración o la restauración. Guarda el marcador
legítimo, no mezcla el almacenamiento incierto ni confunde
el retiro local con rechazo de la sesión técnica.

UX-01: RED 8dedd562 (15 PASS/2 FAIL), GREEN d97e3fee (17/17):
la entrada Home no solicita una renovación técnica adicional
por almacenamiento retirado; se conserva la reparación
habitual cuando falta un alcance técnico normal. No se
introduce autenticación propia.

Estas pruebas de comportamiento no prueban atomicidad física
del registro, ausencia de flush oportunista del sistema ni
durabilidad tras arrancar en frío; tampoco amplían el acceso.
La cualificación del Modelo B y los oráculos SEC-01/RES-01
permanecen separados por dispositivo. LAB-0013 es inmutable.


Conciliación integral de alcance ejecutable
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dirección reconoce los PR #53, #54 y #55 incorporados al corte
1a2dc732d34866470d935b89e349f8790f549047: 33 commits de trabajo y
tres merges desde babff5d9 y CI hospedada aprobada de los tres
candidatos y después del último merge. Reconoce los controles
Audio 14/14, subtítulos 40/40, persistencia 60/60 y arranque 17/17.
Son resultados del sucesor de LAB-0013, no del ZIP inmutable.
También reconoce la campaña física, los controles de identidad
documental y el auditor de PR; ninguno equivale a aceptación
funcional o auto-merge cualificado.

PM/BA revisaron las 27 etiquetas de la autorización UX/UI v1.0.0
a partir del mapa canónico anterior, backlog modular y código
sobre el corte exacto, los despachos sucesores y el resumen de
revisión especializada de Quality de las secciones 4 a 12 del
documento original. El acceso directo de PM/BA al original en
Library fue denegado por alcance; queda pendiente cotejo directo
íntegro cuando Dirección facilite ese mismo documento. No se
atribuye una revisión exhaustiva del original no disponible; las
brechas de código comprobadas y las obligaciones conocidas sí
permiten continuar trabajo independiente.

La distribución es un estado de alcance técnico, no adjudicación
de aceptación ni una nueva clasificación de tareas del tablero:

* I-F (13): comportamiento local materializado y controles por
  alcance; resta cualificación física de lo documentado.
* I-D (2): comportamiento local materializado; además del
  dispositivo hay dependencia condicional de medio o datos
  reales, o capacidad por demostrar. No inventar disponibilidad.
* P-E (9): cobertura parcial de la etiqueta con brecha concreta
  de implementación visible en fuente, ejecutable localmente;
  se requiere RED independiente y GREEN antes de declarar arreglo.
* P-R (3): parcial por revisión local adicional o admisión exacta
  pendiente; aún no se confirma otro defecto nuevo.

Ninguna etiqueta completa se encuentra íntegramente sin
implementación, aunque sí hay capacidades específicas ausentes
dentro de P-E. Las 27 etiquetas (23 P0, cuatro P1) conservan sus 19
claves y PBI/tareas padre del backlog, y todas las observaciones
físicas de la campaña permanecen NOT_RUN por separado. No se
traslada un PASS de una población previa a todos los oráculos
ni se modifica el propietario formal. Los responsables de abajo
son especialidades de ejecución bajo Coordinación. Se conservan
R1 a R10 en el orden del protocolo
:ref:`xpr-redesign-physical-extension`.

.. list-table:: Disposición por etiqueta y brecha
   :header-rows: 1

   * - Etiqueta / prioridad
     - Clave y estado técnico
     - Especialidad
     - Evidencia de implementación y límite
     - Trabajo siguiente / dependencia y criterio observable
   * - UX-01 / P0
     - startup-remote-config-boundary / I-F
     - App/Network/Portal
     - Arranque técnico, recuperación, cancelación y retiro propios; f81e63f6 20/20 y d97e3fee 17/17.
     - R1: pérdida/restablecimiento de proveedor y red autorizados, sin login ni Bridge.
   * - UX-02 / P0
     - scenegraph-navigation-controls / P-E
     - SceneGraph/Catalog
     - Layout/foco de varias vistas y rail compacto 6e308246/7ce152e3; el grid productivo conserva dos anillos.
     - MakeTileGrid/RenderCategories/guía Live: un marco rectangular visible, identidad, foco, scroll y geometría HD/FHD; RED de duplicación y GREEN sobre renderer real.
   * - UX-03 / P0
     - lab-vod-detail-poster-fallback / I-D
     - Catalog/SceneGraph
     - Ficha panorámica/fallback, sinopsis, mini y plazo de arte: 5bc53f3c/b8835fce, 46/46 layout y 28/28 deadline en sus cortes.
     - R3/R5: legibilidad, arte/estado y acción primaria; relacionados sólo con datos reales de proveedor, no disponibles para acreditar; no inventar filas ni títulos.
   * - UX-04 / P0
     - live-vod-attempt-state / I-F
     - Video/Architecture
     - Mini retenido, pausa única, restauración fullscreen; f632671a 16/16 y b12e01ee 24/24.
     - R5: mismo renderer cuando viable, recreación controlada con minuto/pistas y presión de recursos; frame y audio reales.
   * - UX-05 / P0
     - application-state-restoration / I-F
     - Catalog/Video/Library
     - Revocación y retorno por identidad/contexto, 12527d94 16/16 y recorrido compuesto 56e6bd8f.
     - R2/R5/R10: recuperar origen, foco/consulta/temporada y dueño; observar retiro sin audio oculto.
   * - VID-01 / P0
     - playback-track-controls / I-F
     - Video
     - Play/Pause directo, guarda de pausa y dueño en 97dfe1c5/d7852b5f 9/9.
     - R4: una operación efectiva con OSD visible y oculto, mando real.
   * - VID-02 / P0
     - lab-vod-compatible-startup / I-F
     - Video/Media
     - Intención/destino distintos de posición confirmada; intervalo 13881426 37/37, burbuja 3ead69c4 10/10.
     - R4: landing y tolerancia justificada por medio, adelanto/retroceso y ráfagas observadas.
   * - VID-03 / P0
     - playback-source-recovery / I-F
     - Video
     - c35202a1 acumula/expira destino propietario; c92921c8 guarda renderer establecido, 27/27.
     - R4: pausa/búfer/near-end/duración desconocida y recuperación real, sin heredar título.
   * - VID-04 / P0
     - lab-vod-buffering-overlay / I-F
     - Video/Network
     - Watchdog y estado foreground/rebuffer; efe8e18d 19/19 preserva posición jugando y no rearma plazo por muestra en búfer.
     - R4/R5: primer avance, plazo y fallo observados. No inferir porcentaje real de búfer; estudiar campo nativo sólo si disponible.
   * - VID-05 / P0
     - native-media-selection / I-D
     - Media/Quality
     - Selección nativa, incertidumbre HEVC y preferencia de calidad 424b24d9; eaca2e27 16 controles de capacidad contradictoria.
     - R5 por 3940MX/3930RW, fuente/perfil/transporte disponibles; no forzar 4K ni trasladar Linux/FFmpeg a Roku.
   * - RES-01 / P0
     - storage-preferences-boundary / P-R
     - Library/Security/Video
     - Progreso confirmado/remoción individual, 184d8d36 20/20; 7471ac3f 60/60 protege migración incierta.
     - Revisión local adicional: fallas normales Write/Flush de historial/favorito/último canal, no sólo migración. Exigir RED antes de corregir; R9/R10 durabilidad física.
   * - RES-02 / P0
     - live-vod-attempt-state / I-F
     - Video/Audio
     - 7077c3cd conserva pausa/posición al diferir ruta y cambio de fuente; efe8e18d conserva minuto jugando; poblaciones compartidas.
     - R5/R10: continuidad real al cambiar calidad/pistas/error y retorno exacto.
   * - AUD-01 / P0
     - audio-track-ownership / I-F
     - Audio
     - Inventario por ID, preferencia no filtro, selección/activa diferenciadas; 6d896120 18/18 y 399095bb 9/9.
     - R6 película multitrack: todos los idiomas realmente ofertados, audio audible y minuta observados.
   * - AUD-02 / P0
     - audio-track-ownership / I-F
     - Audio/Media
     - Roster nativo tardío: RED 7a505ebb y GREEN 3447d155 14/14, reconocido por Dirección; comparte frontera con AUD-01.
     - R6 episodio multitrack y recuperación: pista ofrecida, solicitada, activa y audible distintas.
   * - SUB-01 / P0
     - subtitle-position-boundary / P-E
     - Subtitle/Video
     - SRT/WebVTT admitidos, Off y tamaño/sync locales; 36f0fb1a 12/12 y roster CC compartido; caché sin límite.
     - Acotar cantidad/edad/cues y medida de bytes o caracteres de subtítulos en dueño vigente; no truncar texto ni adivinar RAM. R6: glifos visibles y sincronía real.
   * - SUB-02 / P0
     - subtitle-position-boundary / P-E
     - Subtitle/Video
     - Reloj/seek y retiro propietario: 79c0ad1b; RED 4ce5093e y GREEN 149dc666 40/40 reconocido.
     - Mismo trabajo acotado SUB-01/CAT-02; callbacks retirados no llenan caché ni muestran texto, recuperar pista legítima; R6 sincronía efectiva.
   * - SER-01 / P0
     - catalog-presentation-transform / P-E
     - Catalog/SceneGraph
     - Temporada, orden, lista retenida y viewport real; 0d978445 16/16 navegación y 19/19 arte; fallback de tarjeta usa índice como número al faltar datos.
     - RenderVodDetailEpisodes: nombre vacío/número sin corroboración no se inventa; conservar ID/orden, minuto/duración sólo disponibles, retorno exacto y sin autoplay. R3/R7.
   * - SER-02 / P0
     - catalog-state-boundary / I-F
     - Catalog/Video
     - d0928fc6/f474e6b7 aviso no modal en últimos 10 s confirmados; productor14/14 y Home97/97 separados; adyacentes por IDs.
     - R7: modos off/preguntar/temporizado, cancelar/fin conocido y cambio de temporada sólo si admitido.
   * - CAT-01 / P0
     - lab-vod-detail-poster-fallback / P-E
     - Catalog/SceneGraph
     - Estado regional y plazos grid/detalle/episodio ya implementados. Live preview/lista/guía aún usan SetupPoster sin dueño/plazo observados.
     - Live: cada región owner, deadline único, ausencia/error estático, retiro al reemplazar; callback tardío no repuebla hosts ni solicita fallback. R2/R3/R8.
   * - CAT-02 / P0
     - catalog-pagination-owner / P-E
     - Catalog/Library
     - Caché de proyección/metadatos/páginas y retención de búsqueda acotadas; c243b587 Live, 9d070bf5 búsqueda; host hints y subs sin cap.
     - Compartir tareas CAT-01 y SUB-01/02: presupuesto y retiro de hosts/cues, dedup, TTL limitado y negativos de contexto; no cache binaria/proxy ni inferir HTTP/RAM. R3/R9.
   * - CAT-03 / P0
     - catalog-pagination-owner / I-F
     - Catalog/SceneGraph
     - Filtros, parcial/retry, consulta/foco y snapshot acotado; a9cfb753 16/16, aa363a0f sugerencias reales hasta tres, 25/31 controles separados.
     - R3: teclado, filtros, cancelación, páginas y ámbito con proveedor real; sugerencias sólo por datos autorizados.
   * - HOME-01 / P1
     - application-state-restoration / P-E
     - Catalog/Library/SceneGraph
     - Home categorías Continuar viendo/Explorar catálogo/Vistos recientemente; e1ec1fba 21/21 y sugerencias reales posteriores.
     - Faltan filas locales Favoritos VOD y últimos canales confirmados con admisión/identidad y retorno; recomendaciones/recién agregados sólo si llegan datos reales. R2/R3.
   * - LIVE-01 / P1
     - scenegraph-navigation-controls / P-E
     - Catalog/SceneGraph/Network
     - Vista previa, búsqueda local 54b98a31 41/41, favorito y recuperación del último registro elegible; sólo un último canal por alcance.
     - Comprobar explícito/foco y metadata readmitida para fila de recientes Live; logos regionales CAT-01. No reutilizar registro único como listado ni sintonizar por foco. R8.
   * - SET-01 / P1
     - storage-preferences-boundary / I-F
     - SceneGraph/Library/Video
     - Preferencias efectivas audio, SRT, pantalla, seek, calidad y reanudar; 808ba801 readback y orden del diálogo, 27/27 y 13/13 independientes.
     - R9 configuración efectiva y lectura al reabrir, sin cambio silencioso de avance o borrado.
   * - SET-02 / P1
     - connectivity-diagnostics-provenance / P-E
     - Network/SceneGraph
     - 8e2b4203 retiro temporal 24/24 y 98d593e4 estado Portal/Video 18/18; recentVodErrors no tiene consumidor de presentación.
     - Mostrar sólo etapas sanitizadas observadas y alcance dueño/frescura; distinguir último error de renderer actual; CDN/HTTP/DNS desconocidos sin observación; retirar al cambiar contexto. R9.
   * - SEC-01 / P0
     - parental-policy-boundary / P-R
     - Security/Portal/Library
     - Bypass directo y grant de título corregidos; 7ab57e15 sucesor técnico legítimo; 7471ac3f/d97e3fee protegen retiro incierto.
     - Revisar negativos adicionales de consumidor/scope, cancelación y fallo de escritura ordinaria; no declarar defecto sin RED ni añadir cuenta/login/perfil; R8/R10 privada.
   * - QUAL-01 / P0
     - architecture-rtm-boundary / P-R
     - Build/Quality/BA
     - LAB-0013 construido y admitido privadamente sobre ed378038; PR53/54/55 reconocidos en 1a2dc732.
     - Conservar corte histórico; nuevo candidato material tras reunir y verificar tareas ejecutables, sus propias dos fases del Modelo B y Gate. LAB-0014 según admisión, no por cada arreglo. Instalación/aceptación/promoción Dirección.


Orden y coordinación efectiva de las brechas
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

Coordinar por archivo y dueño, no abrir una tarea distinta por
cada etiqueta vinculada. Prioridad P0 primero; P1 puede ejecutarse
en paralelo con ownership separado:

* SceneGraph/Catalog, UX-02: inspección AS-IS/TO-BE y marco
  rectangular único en la ruta real de grid, categorías y guía.
  Registrar negativos de doble anillo y comprobar invariantes
  de foco/geometría/selección antes y después.
* Catalog/SceneGraph, CAT-01/CAT-02/LIVE-01: propiedad de arte Live,
  rutas genéricas, deadline/observer y límites de hints. Conservar
  foco, preview y sintonía; no admitir callback viejo tras cambiar
  categoría/contexto. Esta tarea depende de coordinación con UX-02
  si ambos necesitan HomeScreen. No ampliar caché binaria.
* Subtitle/Video, SUB-01/02/CAT-02: límite aplicativo y rechazo
  explícito de insumos excesivos, caché acotada al dueño/edad;
  conservar pista activa, selección válida, reloj y retiro.
* Catalog/Video, SER-01: número de episodio sólo corroborado.
  Caracterizar ausencia de número/título y metadatos conflictivos,
  preservar orden/IDs y mostrar desconocido sin inventar números.
* Security/Library, RES-01/SEC-01: revalidar persistencia adversa
  ordinaria, consumidores y scope, retiro y recuperación. No
  considerar los cuatro defectos ya corregidos como trabajo nuevo.
* Catalog/Library, HOME-01/LIVE-01: favoritos y últimos canales
  reales, con deduplicación/contexto y regreso exacto. Priorizar
  Favoritos, luego historial Live confirmado; coordinar
  HomeScreen con SceneGraph/Catalog. No inventar fila recomendada.
* Network/SceneGraph, SET-02: utilizar diagnósticos recientes por
  etapa y distinguirlos de Video visible. Etiquetas de error
  sanitizadas, no payload, y estado desconocido explícito.
* Build/Quality, QUAL-01: revisar cada entrega independiente y
  después validar composición exacta del nuevo candidato
  material. El resultado del laboratorio anterior no confiere
  autoridad a su sucesor; instalación/promoción siguen reservadas.
* BA/Documentation/Quality: revisión semántica efectiva de las
  unidades pendientes por ID y ancla histórica, sin sustituir
  su autoridad ni introducir un segundo tablero. DevOps/Security
  mantienen integración de PR y carriles privilegiado/experimental
  independientes, sin bloquear los frentes de producto.

Para cada entrega exigir RED reproducible del comportamiento
productivo, GREEN exacto, regresiones y revisión independiente,
Git Gate e integración CI correspondiente. Actualizar esta
disposición al recibir evidencia real y reasignar capacidad
al siguiente trabajo autorizado. No repetir campañas aprobadas
como evidencia nueva por rutina. No detener el resto del equipo
por un criterio exclusivamente físico o un dato real ausente.
Cuando sólo quede esa dependencia, registrar responsable,
evidencia y acción específica con Dirección; no generar trabajo
artificial.

Se preserva LAB-0013 y sus diez recorridos. Dirección permite
preparar el sucesor y tramitar LAB-0014 cuando reúna necesidad
material y admisiones propias, sin esperar obligatoriamente
la campaña previa; no se autoriza recrear LAB-0013 ni emitir
un laboratorio por cada arreglo. La RTM continúa VISTA PREVIA
por el objeto histórico ausente; no se altera el denominador
original ni se exporta otro libro por esta conciliación.


Conciliación del candidato material sucesor
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El corte de fuentes local d3b85f9a9dbe162175fba4cfdec91aa0b9e6aa1d
integra las correcciones despachadas después de 1a2dc732 y registra
sus nuevos controles en CI. La conciliación anterior se conserva
como antecedente, no como resultado actual. Las evidencias dirigidas
permiten actualizar el alcance observado; no acreditan por sí solas
la CI hospedada del corte, su admisión, instalación o aceptación.
Quality Gate deberá verificar exactamente el candidato combinado.
Los laboratorios 0010 a 0013 no se reconstruyen ni modifican.

La tabla siguiente mantiene los mismos 27 criterios (23 P0, cuatro
P1) y 19 claves canónicas. I-F (20) significa alcance implementado
localmente y pendiente de cualificación física de lo verificado;
I-D (3) conserva además una dependencia de datos, fuente o capacidad
real; P-R (4) requiere revisión transversal o admisión sin otro RED
confirmado. No se detectó un nuevo P-E en las poblaciones revisadas
tras las correcciones; no se garantiza ausencia exhaustiva de
defectos ni se cambia el estado formal de aceptación de ninguna fila.
Los criterios de revisión y físico permanecen abiertos: 17 P0 I-F,
dos P0 I-D, cuatro P0 P-R; tres P1 I-F y un P1 I-D.

.. list-table:: Estado sucesor por clave y etiqueta
   :header-rows: 1

   * - Clave canónica
     - Etiqueta y estado técnico
     - Resultado/condición pendiente
   * - startup-remote-config-boundary
     - UX-01 P0 I-F
     - Rechazo de almacenamiento, recuperación y restablecimiento técnico verificados por alcance. R1: disponibilidad, arranque en frío y recuperación real, sin login.
   * - scenegraph-navigation-controls
     - UX-02 P0 P-R; LIVE-01 P1 I-F
     - Foco único de grid/guía, navegación y Live directo. R2/R8: geometría integral, otras categorías/pantallas y R1/R8 sintonía real. RenderCategories todavía usa la textura de foco anterior; revisar coherencia estática sin inferir píxeles físicos.
   * - lab-vod-detail-poster-fallback
     - UX-03 P0 I-D; CAT-01 P0 I-F
     - Arte Live con dueño y timeout complementa portada, detalle, episodio; R2/R3/R5/R8 arte y lectura efectiva. Relacionados sólo con datos reales disponibles.
   * - live-vod-attempt-state
     - UX-04 P0 I-F; RES-02 P0 I-F
     - Se preserva el contrato mini/full/continuidad anterior. R5/R10 renderer, minuto y pistas efectivas, presión de recursos y audio no oculto.
   * - application-state-restoration
     - UX-05 P0 I-F; HOME-01 P1 I-D
     - Inicio con favoritos tipados y últimos canales confirmados, selección deliberada. R2/R5/R10 foco/regreso y retiro; no inventar recientes del proveedor o recomendaciones sin datos.
   * - playback-track-controls
     - VID-01 P0 I-F
     - Se preserva el control propietario Play/Pause. R4 efecto físico del mando.
   * - lab-vod-compatible-startup
     - VID-02 P0 I-F
     - Seek solicitado distinto de avance confirmado. R4 llegada y tolerancia por medio real.
   * - playback-source-recovery
     - VID-03 P0 I-F
     - Sucesión de fuente y recuperación Live sin cambiar canal directo. R4/R8 interrupción y reintento reales.
   * - lab-vod-buffering-overlay
     - VID-04 P0 I-F
     - Watchdog de origen restituido en CI; no se infiere porcentaje de búfer. R4/R5 primer avance, plazo y mensaje terminal.
   * - native-media-selection
     - VID-05 P0 I-D
     - Se preserva selección nativa, perfil/codec y variante según capacidad. R5 3940MX/3930RW, medios AVC/HEVC disponibles; no forzar 4K ni exigir Bridge.
   * - storage-preferences-boundary
     - RES-01 P0 I-F; SET-01 P1 I-F
     - Restauración de último canal e historial confirmado, controles previos de preferencia y avance. R9/R10 persistencia tras arranque y lectura efectiva.
   * - audio-track-ownership
     - AUD-01 P0 I-F; AUD-02 P0 I-F
     - Inventario/selección efectiva lógica, sin prueba de audibilidad. R6 idioma ofrecido/solicitado/activo/audible.
   * - subtitle-position-boundary
     - SUB-01 P0 I-F; SUB-02 P0 I-F
     - Caché y lectura/análisis acotados, retiro propietario y selección completa. R6 visibilidad, sincronía, modo real y Off.
   * - catalog-presentation-transform
     - SER-01 P0 I-F
     - Tarjeta, ficha y lista retenida sin numeración inventada. R3/R7 identidad, foco y metadatos reales.
   * - catalog-state-boundary
     - SER-02 P0 I-F
     - Se conserva sucesor legítimo y aviso según duración conocida. R7 cancelación y final efectivo.
   * - catalog-pagination-owner
     - CAT-02 P0 P-R; CAT-03 P0 I-F
     - Límites por región, caché de subtítulos, hosts y metadatos/control de solicitudes. R3/R9 dedup/precarga sólo cuando viable; revisar contrato transversal, sin inferir HTTP ni bytes nativos. R3 búsqueda/filtros/retorno.
   * - parental-policy-boundary
     - SEC-01 P0 P-R
     - Negativos concretos de registro, identidad, autorización técnica, historial y retiro corregidos. R8/R10, matriz integral y eventual evidencia adversa no observada; sin login ni perfil propio.
   * - architecture-rtm-boundary
     - QUAL-01 P0 P-R
     - Candidato material local preparado; verificar compilación y controles exactos, CI hospedada/admisiones dos fases. R1 y campaña física independientes.
   * - connectivity-diagnostics-provenance
     - SET-02 P1 I-F
     - Diagnóstico reciente sanitizado, observado y retirado al cambiar contexto; limpieza temporal según contrato. R9 datos por etapa, DNS/HTTP/CDN desconocidos si no observados.

Evidencia dirigida del corte sucesor
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

* UX-02: e2ffc1d4 RED 3 PASS/4 FAIL a 7b98ba10 GREEN 7/7
  independiente. Un marco por foco en grid y guía, estrella y
  canal activo distintos; las pruebas locales de nodos no son
  capturas ni cualificación HD/FHD. Revisar las demás pantallas.
* CAT-01/02: 026cd3e2 a 432ac323 (RED 1 PASS/5 FAIL, GREEN
  13/13 reportados), logo Live y fallback por dueño y plazo.
  Los eventos retirados no llenan hints; no medir memoria/HTTP
  por el solo hecho de conservar Poster. Revisión y composición
  del candidato aún deben mantener las obligaciones transversales.
* SUB-01/02 y CAT-02: 8e210d44 RED 13 PASS/8 FAIL a 0ccd45f1
  GREEN 21/21 independiente; cuatro entradas, 120 s y límites
  lógicos 8192 cues, 262144 unidades de texto y URL 4096. Las
  cues seleccionadas no se truncan ni se pierden por la expulsión.
  f7e0bf62 RED 26 PASS/10 FAIL a 8a84a29f GREEN 36/36:
  rechazo de documento completo, archivo 1 MiB, texto decodificado
  3145728 unidades, 16384 bloques, 8192 cues y 16384 unidades por
  cue. Verifica longitud de lectura y reconsulta el tamaño; no
  identifica sustitución del mismo tamaño ni limita la descarga
  GetToFile. El retiro del temporal se solicita, no acredita
  eliminación física ante falla de filesystem. Regresiones
  de asignación 27, codificación 26, lectura 25, caché 14,
  dueño 12, URL 14 y seek 18 independientes, no aditivas.
* SER-01: 4dcc4bdb a 7bc12396; verificación independiente
  títulos 46/46, tarjetas 16/16 y menú/lista retenida 8/8 y
  20/20. Número sólo corroborado, etiqueta neutral Episodio
  sin inventar ordinal; no se alteran ID, sucesor ni foco.
* HOME-01/LIVE-01: 6411a0d2 a 2064ddbd GREEN 14/14
  independientes, Favoritos VOD por identidad/ámbito. 6c74c5e3
  a 800da165 historial confirmado 13/13; 82b75be9 RED 1 PASS/6 FAIL a 76a83cfb GREEN 10/10: sólo canales
  confirmados, públicos, no duplicados y del ámbito vigente,
  selección explícita sin consultar o sintonizar por foco.
  1bdd9a28 a cb0b0642, dueño RED 10P/5F a 15/15 y
  recuperación RED 8P/3F a 11/11, un reintento del canal
  directo, sin sintonizar otro. 2b18280d a ccb5ba0e,
  teclas RED 0/6 a 6/6 y menú RED 7P/2F a 9/9; normal
  Live/VOD 7/7 y navegación 16/16. Home/Historial Live no se
  clasifican VOD, regreso al origen y menú real sin guía no
  aplicable; ninguna prueba acredita imagen/audio físicos.
* SEC-01/RES-01/UX-01: bd89b0c5, 4a3a0a08 a dc2c8095
  protegen registro técnico y lectura; 10db4678, 416f626a
  a ae1bafba exigen persistencia e identidad antes de activar
  y migrar. 47ed4b8a desde d8a3f82c RED 8P/8F a 18/18
  independiente; cooldown genérico requiere Write/Flush/readback,
  expiración explícita conserva su regla; límites 24, señal
  12 y extracción de contexto 6/1 independientes. a763aa96
  a b7355181 corrigen último canal, candidato 22 controles;
  a00335e6 a 9455ba4e confirma reset técnico antes de Setup.
  1d5b4af1 RED 8P/6F a 6d2fe9a1 GREEN 14/14 independiente:
  restaura bytes o ausencia por escritura rechazada/readback
  contradictorio; no flush si restauración no confirmada,
  incertidumbre impide mostrar recientes. Historial confirmado
  12, ámbito 17, descriptor 18 y restricciones 34 conservados.
  No equivale a durabilidad física ni a atomicidad de registro.
* SET-02: 750475de a 9127c8fa (RED 18P/5F, GREEN 23/23,
  historial14/14). 2cc96c8c a 4b1e08c9 corrigen retiro
  de observación del contexto también en Ajustes visible;
  sólo códigos admitidos, no URL/credencial. No confundir
  observación pasada con estado activo ni inventar DNS/CDN.
* VID-03/04 y QUAL-01: 3b75df00 extrae la implementación
  real StreamFormatForUrl para recuperar arnés watchdog
  previamente incompleto. Independientemente 23/23 tanto con
  fuentes de 1a2dc732 como de 3b75df00, warm 18/18; sin
  cambiar aserciones. d3b85f9a incorpora controles de historial
  confirmado y verifica el orden de ejecución; no suma las
  poblaciones ni sustituye las compuertas.

La preparación documental y experimental conservan sus líneas
independientes: los 190 pendientes proyectados del candidato
documental 6f06a8ca (493 unidades, cohorte 436) requieren su
propia integración y recálculo. No se modifica el censo histórico
233 del último libro ni se presenta un nuevo Excel. El ancestro
13aae673e58e478e7b4d98e19ac7b72e5c5384dc sigue no disponible;
RTM VISTA PREVIA. No se trasladan resultados Linux a Roku.

Complemento local de SUB-01 y RES-01
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

88a815d3 reproduce siete fallas de espera y propiedad en la
descarga de subtítulos (26 PASS, siete FAIL); 65ed6f76 valida
33/33 y conserva los controles independientes de asignación,
codificación, límites, selección y caché. El Task utiliza una
sola transferencia asíncrona con plazo de 15 segundos, descarta
eventos ajenos o no terminales, cancela y libera antes de
limpiar, y presenta un estado de espera agotada depurado.
No se acredita que el dispositivo real cancele o libere
instantáneamente ni que renderice subtítulos; esas pruebas
permanecen en la campaña física. La corrección de arnés
4b244cab mantiene exacta la distinción diagnóstica en Ajustes
y conserva las caracterizaciones históricas de conexión.

Seguimiento material del nuevo candidato
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Corte local de integración:
5dfa2698ae1c477c587ac3e86b95430b7049eb1a. La matriz anterior
conserva sus 27 etiquetas, 19 claves canónicas, 23 P0 y cuatro P1.
Sin cambiar aceptación: 20 I-F (17 P0 y tres P1), tres I-D
(dos P0 y un P1), cuatro P-R (cuatro P0). Los resultados
dirigidos siguientes fueron verificados independientemente;
no son resultados físicos ni una medida de cobertura aditiva.

* HOME-01/UX-05/LIVE-01/RES-01: d2661095 integra la vista
  de hasta cinco filas reales, dos simultáneas y cinco tarjetas
  visibles por fila. b67c850a RED 1P/8F, c8584f9b RED 0P/2F
  y 1b54162a RED 1P/1F; controles GREEN 17/17, 2/2 y 2/2;
  retorno efectivo desde ficha 3/3. Una lectura del historial
  y validación de selección, conserva filtro VOD sin aplicarlo
  a Live. 79042f9c RED 1P/3F para fila única y 1P/3F para
  descriptor legado; 3ce07fa0 GREEN 4/4 y 7/7, con casos
  adicionales de alias válido y etiqueta no admitida. Si una
  fila real existe no explora remotamente ni sintoniza por foco;
  sin filas, recurre a Explorar. Continuar conserva padre,
  identidad y posición exactos y reutiliza el descriptor seguro,
  sin URL firmada, cabeceras ni campos de transporte de registros
  legados. Continuar habitual 21/21; sin evidencia de carga
  física, consumo real de red ni ausencia perceptual de recortes.
* SEC-01/RES-01: d24b766a integra transacciones de Favoritos.
  RED 76b39f82 2P/10F y 26efad11 4P/11F; GREEN 15/15.
  Requiere Write, lectura de retorno, ámbito, Flush y lectura
  confirmados; ante incertidumbre restituye bytes o ausencia
  previos y limita la reparación al mismo ámbito. El bloqueo
  de incertidumbre en memoria no demuestra durabilidad tras
  caída del proceso ni atomicidad física del registro.
* SEC-01/CAT-02/CAT-03/SER-01/SER-02: a8fbb088 RED 1P/8F
  y dd2e9b25 GREEN 9/9; 34815f23 RED 4P/5F y b3d79870
  GREEN 9/9. Una frontera común rechaza marcadores locales
  explícitos ajenos o contradictorios en páginas, búsqueda,
  temporadas, episodios y vecino retenido, sin imponer identidad
  local a entradas normales del proveedor. Conserva el trato
  previo de filas propias restringidas y el diagnóstico de
  grupo inválido, diferente de vacío legítimo. Vecinos season
  13/13, malformed 17/17 y retained 8/8 más 20/20. No se
  declara completada la matriz integral SEC-01 ni el contrato
  transversal de caché, precarga y cancelación.
* QUAL-01: d8dff409 exige defaults hospedados clásicos mediante
  GET autenticado antes del único PUT de merge, sin sobrescribir
  asunto/cuerpo. Lee el asunto exacto, PR, rama, árbol y padres
  después; un resultado inesperado no autoriza un reintento.
  RED sobre ec631b0a, 28 casos con 16 fallas y dos errores;
  GREEN 28/28 de merge, 20/20 de auditoría y 90/90 Git,
  independientes y no aditivos. GitHub no ofrece CAS de defaults;
  este control no acredita actor o escritura del conector reales
  ni elimina la necesidad de preservar la compuerta vigente.

Los cuatro P0 P-R permanecen UX-02 (SceneGraph/Quality:
comparación visual transversal), CAT-02 (Catalog/Library/Quality:
contrato transversal y mediciones cuando disponibles), SEC-01
(Security/Library/Portal/Quality: combinaciones de autorización,
retiro, almacenamiento legado y fallas reales) y QUAL-01
(Build/Quality: corte exacto y admisiones verificadas).
Los P0 I-D UX-03 y VID-05 dependen también de datos o fuentes
reales y de capacidad nativa; HOME-01 P1 conserva I-D, sin
inventar recomendaciones o novedades del proveedor. Como
mejora de recorrido, revisar acceso contextual directamente
desde la vista Inicio sin duplicar las acciones funcionales
existentes en las colecciones ni dejar selecciones obsoletas.

La documentación de conciliación mantiene 493 unidades y
cohorte histórica 436; XPR-KU-00057 continúa P0 de revisión
aunque se corrigió la diferencia entre compilador histórico
y plan actual. La falta del ancestro operativo y la RTM en
VISTA PREVIA conservan su condición independiente. No se
sustituyen antecedentes ni se genera otro workbook.

Complemento de navegación y alcance local
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El corte material 173f273fc515ef62b9382f48d31247bc3b440908
parte del PR 62 integrado en d3bc6f89 y conserva las 27
etiquetas, 19 claves, 23 P0 y cuatro P1. Verificación dirigida
independiente, no física:

* HOME-01/UX-05/RES-01: 45bde8fb RED 1P/4F en Favoritos/Live
  y 1P/3F en Continuar; fcc9fe8a GREEN 8/8 y 7/7 ampliados.
  Options reutiliza acciones existentes por identidad y ámbito;
  Cancelar y Back recuperan el origen, la mutación recompone
  filas reales, y el diálogo retirado o ámbito cambiado no
  consume ni restaura otro propietario. No inicia reproducción
  o consulta remota ni elimina historial ajeno al progreso.
* UX-02: 61bc5615 RED 7P/4F a 9b5d1821 GREEN 11/11. Marco
  rectangular compartido y fondo alineado sólo en la categoría
  enfocada, chips seleccionados sin foco y comportamiento Live
  e Historial conservados. Medición de nodos, no de píxeles
  físicos ni de toda la interfaz HD/FHD.
* SEC-01/CAT-02/LIVE-01: d7d06dfe RED 1P/9F a d1ca902a
  GREEN 10/10. Categorías y canales aceptan filas ordinarias
  sin marcador o propias del ámbito; preservan restricciones
  legítimas. Respuesta sólo ajena no es vacío válido ni
  sustituye caché/vista/foco previamente admitidos. Se verifican
  alias alternativo, retiro y ámbito ausente. Vecinos catálogo
  9/9 y temporada 9/9; no acredita entrega real del proveedor,
  tráfico HTTP ni rendimiento físico.

Conservar 20 I-F, tres I-D y cuatro P-R mientras siga pendiente
la aceptación: UX-02 P-R requiere auditoría visual transversal,
CAT-02 y SEC-01 sus contratos y matrices integrales, QUAL-01
la verificación y admisiones del corte exacto. HOME-01 mantiene
I-D por datos reales restantes, no por la brecha de Options
corregida. Las verificaciones dirigidas no se suman como cobertura.

7530838d incorpora cuatro disposiciones documentales (00020–
00023) de comparación binaria histórica, sin nuevo build ni
equivalencia de PE. b380f918 separa arranque y persistencia
históricos del Modelo B vigente: carga local y sesión técnica,
no autenticación propia. XPR-KU-00011 continúa conciliación
de revisión P1, no disposición automática; XPR-KU-00057
permanece P0. Conservar denominadores 493/436, ancestro ausente
y RTM VISTA PREVIA. No se genera otro libro.

Complemento del sistema de foco y frontera de distribución
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Corte material db8161a282f5b20246671f18d921e4f0746efe5c,
posterior al PR 63 integrado en b0e795fb. UX-02 conserva P0 P-R:
los siguientes controles independientes corrigen diferencias
concretas de foco sin acreditar geometría física transversal.

* Live: d008401c RED 6P/5F a 42087b65 GREEN 11/11. Marco
  rectangular único en el cursor, incluido Favoritos; colores
  de contraste, marca de restricción, selección no enfocada y
  ventana de doce filas conservados. No cambia la sintonía.
* Reproductor: b92cff9e RED 4P/7F a 50036386 GREEN 11/11.
  Marco único en menú, submenú y panel de pistas. Etiquetas
  activa/Off y propietario del inventario separados del foco;
  cierre retira nodos visuales. No cambia eventos, acciones,
  selección efectiva de audio ni renderización de subtítulos.

5c2675d2 identifica en XPR-KU-00015 la frontera material del
Modelo B: anfitrión y biblioteca con manifiestos propios,
biblioteca local embebida y recetas interna/externa separadas.
La revisión independiente verifica fuentes y la identidad del
tramo 1–95, SHA-256
58bf8b012f7bce3462c3213307ae0d4bde3149bbd8f96f28a3968aec798c63b1.
Se conservan el examen histórico, las admisiones independientes
y la conciliación P1 pendiente; no constituye aceptación de la
unidad, nueva construcción ni ejecución nativa acreditada.

Sin cambiar las 27 etiquetas, 19 claves, 23 P0 y cuatro P1:
20 I-F, tres I-D y cuatro P-R. La auditoría visual de todas
las pantallas y la campaña física por dispositivo permanecen
pendientes; no combinar sus resultados con pruebas de nodos.

El primer CI del PR 65 (52809797087) no aprobó el arnés de
opciones: los nuevos nodos FocusFrame declaran frameWidth y
frameHeight, no las dimensiones de Rectangle. 9f6c1ab8 conserva
todas las aserciones previas y mide cada nodo según su interfaz,
incluyendo dimensiones positivas y límites FHD. No modifica
el código productivo ni convierte este control en evidencia
de píxeles físicos.

Conciliación de hallazgos de LAB-0013, v0.7.0
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Base de trabajo 00d89a1ef757d3f17b8ef110283b287af847665e.
Los H son localizadores del registro privado de Dirección; no son
nuevas claves canónicas. El antecedente de integración en cada fila
identifica trabajo relevante, no verificación nueva ni corrección
confirmada del laboratorio físico. Todos permanecen sujetos a la
revalidación del caso exacto. Las 27 etiquetas y las 19 claves
conservan su estado técnico, sin adjudicación adicional.

.. list-table::
   :header-rows: 1
   :widths: 12 25 26 37

   * - Hallazgo
     - Etiquetas relacionadas
     - Antecedente integrado
     - Verificación siguiente / responsabilidad
   * - H01–H04, H25, H32
     - UX-02, UX-05, CAT-01/02/03, VID-05, HOME-01, SET-01
     - PR 59, 62, 63, 65: foco, filas Inicio, admisión Live.
     - Geometría de rail, tarjetas, Ajustes y contraste transversal;
       UX/UI Design y SceneGraph.
   * - H05, H07
     - UX-01/02, LIVE-01, VID-04, CAT-01
     - PR 59, 63, 65: propiedad y recuperación Live, foco.
     - Viewport del spinner, canal enfocado y sintonizado,
       OSD y recuperación; Live/SceneGraph.
   * - H06, H08, H23, H33, H36
     - LIVE-01, SEC-01, SET-02, UX-02, HOME-01, RES-01, SER-01
     - PR 59, 62: favoritos, historial y progreso por ámbito.
     - Contrastar escritura/lectura, contadores, limpieza y
       restauración de contexto; Settings/Security.
   * - H09–H11, H20–H21, H28, H30
     - CAT-01/02, UX-02/03/04, VID-05, SER-01/02, RES-01, HOME-01
     - PR 59, 62: arte, aislamiento y temporadas.
     - Recorrido de temporadas, reintento, identidad, arte
       coherente, selección explícita y retorno; Catalog.
   * - H12–H14, H19, H27
     - VID-01/02/03/04, UX-02/04/05, SUB-02, RES-01/02
     - PR 54, 59: propiedad de intento, progreso y recuperación.
     - Revalidar seek real, buffering, plazo, retiro de sesión
       y reanudación; Video/Media y QA.
   * - H15–H18
     - UX-02, VID-01/05, SET-01, RES-02, AUD-01/02, SUB-01/02
     - PR 54, 59, 65: inventario tardío, espera acotada, foco.
     - Menú y pistas, calidad, OSD sin solape, audible y visible
       según entorno; UX/UI, Audio y Video.
   * - H22, H29, H31
     - CAT-03, UX-02/03/05, SEC-01, SER-01
     - PR 62, 63: admisión de catálogo y ámbito.
     - Paginación parcial, identidades distintas, teclado,
       selección y retorno exacto; Catalog/Search.
   * - H24, H34–H35, H38
     - SET-01/02, SEC-01, UX-01/02, VID-01/02/04/05,
       AUD-02, SUB-02, SER-02, RES-01/02, QUAL-01
     - PR 59: diagnóstico de conexión y observación acotada.
     - Preferencias y diagnóstico verificables, distinguir
       capacidad, salida, fuente y pista efectiva; Settings/Media.
   * - H37
     - SEC-01, SET-02
     - Controles de acceso previos; matriz integral no acreditada.
     - PIN, expiración, fallo seguro y todas las entradas;
       Security/QA.
   * - H26
     - UX-01, QUAL-01
     - PR 65 CI del merge 52811587514 PASS; no prueba física.
     - Candidato exacto y cualificación por dispositivo; QA.

Las filas cubren H01–H38. La aceptación requiere los oráculos
canónicos completos, no sólo estos antecedentes. Conservar los
resultados 470 Python, 192 dirigidos, replay 362 y 121 históricos
como poblaciones distintas reportadas del último corte. La admisión
de LAB-0014 y la promoción a test permanecen bloqueadas por la
adjudicación no concedida del objeto inmutable 56b162a6; no es
un impedimento para cambios ordinarios verificados en develop.
RTM VISTA PREVIA; 135 unidades pendientes declaradas (99 semánticas,
36 conciliación), 493 unidades y cohorte 436 sin cambios.

Continuidad de episodios retenidos y propiedad del modal
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Corte local 28b84f7a1bcb99b0a2ceabff12b978df652c3f3f,
integración de a2192e99866bc48af138018d4542a9239b758794
y 27fd8d19. H21/SER-02 y SER-01 mantienen su vínculo con
la navegación explícita, la identidad exacta y el retorno al
contenido retenido. a28d6833 reproduce la colisión de identidad
de episodios; 27fd8d19 conserva identificadores sin confundir
filas equivalentes por presentación. 612088bf reproduce
eventos no terminales o ajenos al modal; a2192e99 exige cierre
verdadero o botón admitido y, para aceptar el siguiente episodio,
la titularidad del diálogo visible. Un cierre falso no cancela
la solicitud de temporada vigente.

PM reprodujo en el corte local combinado las pruebas dirigidas
retained-identity-green (31/31) y episode-modal-green (88/88)
sobre doble BrightScript, sin agregar sus poblaciones.
28b84f7a incorpora ambas fases a la entrada de verificación
Roku. 5e302bbc corrige el arnés de admisión de búsqueda para
cargar los validadores reales requeridos por la rutina del
corte, preservando aserciones anteriores y compatibilidad con
el contrato histórico. Catalog row scope green: 9/9 en el
mismo corte local. No se cambia implementación productiva
con esa reparación del arnés.

No se adjudican SER-01, SER-02 ni UX-04 por estas pruebas;
los recorridos de reproducción efectiva, datos del proveedor,
regresión integral de la revisión y CI hospedada mantienen sus
comprobaciones independientes. No reemplaza evidencia física
ni modifica LAB-0013 o el NO-GO de LAB-0014.

Recepción integrada del candidato de rediseño
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El PR #66 incorporó 867c1576c475944f9993331d59e05bc7febfb8c5
en 27f945e5a0079c95dc5e2e776267335639bbee19, preservando
los 112 commits sobre 00d89a1e y el árbol del candidato.
La CI hospedada del head exacto (52893817264) fue PASS.
El merge alojado suma un commit de integración, no una
funcionalidad. La verificación local del candidato registró
206 ejecuciones dirigidas y replay histórico 362/362;
no se suman ni se atribuyen al merge sin su propia verificación.

Conservar todos los estados de aceptación de H01–H38 y los
27 criterios de alcance: la recepción acredita integración,
no aceptación física. Continúan pendientes las pruebas compuestas
de navegación, continuidad de minirreproductor, pistas audibles y
subtítulos visibles, respuesta de proveedor, geometría efectiva y
aislamiento transversal. Los siguientes despachos y responsables
constan en :doc:`../project-management/execution-register`.

Mantener RTM VISTA PREVIA, sin nueva declaración de autoridad ni
recuento de unidades a partir de commits. Se conserva la disposición
de 135 unidades pendientes declaradas (99 semánticas, 36 de
conciliación), 493 unidades y cohorte 436 del corte documentado.
LAB-0014 sigue NO-GO; el incidente histórico 56b162a6 no se
adjudica por este registro, y la cualificación física seguirá
siendo distinta de compilación, pruebas locales y CI hospedada.

Continuidad local de separación y propiedad de respuestas
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

En 4cd43fab se combinan los incrementos locales fc386f4c,
c4e1169d, e227c904, 43e89774 y 560a2804. Sus oráculos
dirigidos no equivalen a una nueva adjudicación.

* RES-01, UX-05 y HOME-01: c4e1169d desvincula el almacenamiento
  del ciclo de reproducción, preserva el consumidor Home y la
  frontera de persistencia; 35 fases dirigidas. No acredita
  escritura física, retorno de sesión ni audibilidad.
* AUD-01/02: e227c904 conserva equivalencia regional sin traducir
  regiones distintas ni elegir duplicados ambiguos; 8/8 locales,
  con 2 casos RED. Confirmación audible y continuidad física
  permanecen pendientes.
* LIVE-01, CAT-01/02, SER-01/02 y SEC-01: 43e89774 y 560a2804
  identifican el dueño técnico de respuestas Live y preservan
  la admisión directa y el error episódico de dueño propio.
  10/10 y 13/13 controles separados; no acredita datos reales
  del proveedor ni navegación física.
* QUAL-01: fc386f4c verifica el carril experimental separado
  (20 controles de flujo, 6 de merge alojado, 4 POSIX), sin
  modificar la genealogía ni la autorización de integración.

La recepción del PR #66 mantiene su propia CI del head;
el merge y este corte local conservan una verificación
independiente. No se alteran los 38 localizadores, 27
etiquetas, 19 claves, denominadores ni estados históricos.
RTM VISTA PREVIA; LAB-0014 NO-GO por adjudicación del Gate
histórico y admisión exacta aún pendientes.

SUB-01/02: 3b1951c3 incorpora equivalencia regional en
selección de subtítulos para recuperar fuentes sin confundir
las regiones ni elegir duplicados indistinguibles; mantiene
el modo del sistema. RED 30 PASS/2 FAIL, GREEN 32/32, con
las cuatro fases vecinas separadas (30, 33, 38 y 40 controles).
No constituye acreditación de subtítulos visibles ni
sincronización audiovisual física. Continúan el Quality
Gate exacto, la CI hospedada y las disposiciones de aceptación.

UX-02/04: fe2838216c814c18d11923cf960438155b7446c7
corrige transferencia de foco desde OSD al minirreproductor
(RED 9 PASS/1 FAIL, GREEN 10/10); las fases vecinas 16/16,
7/7 y 16/16 no se suman. No acredita apariencia ni mando físico.
El registro de entrada CI de SUB-01/02 fue corregido por
8ac8a48e (7/7), sin atribuir CI del corte completo.

UX-01, RES-02 y SET-02: 00dedbc845e3e5b788c2865f1e5785134c8d7645
permite renovación técnica manual explícita del propietario
Debug vigente tras fallo terminal, sin reactivar stale
automático, duplicar solicitudes o confundir autorización
del proveedor con autenticación de usuarios. RED 15 PASS/3
FAIL y GREEN 18/18; cuatro oráculos vecinos independientes
21/21, 26/26, 20/20 y 14/14. La prueba usa dobles y no
demuestra disponibilidad ni respuesta del proveedor real,
recuperación en Roku físico o aceptación. Mantener CI exacta
y admisión del laboratorio independientes.

Recepción y controles posteriores al PR 66
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El merge ``27f945e5a0079c95dc5e2e776267335639bbee19`` conserva
el árbol del candidato del PR #66; su CI posterior 52894227879
terminó PASS, distinta de la CI del candidato 52893817264.
La recepción de 112 commits originales no adjudica H01–H38 ni
completa los 27 criterios de alcance. La RTM permanece VISTA PREVIA.

QUAL-01: el corte local 3e1abdc1 contiene 23 commits desde el merge.
La incidencia del merge 56b162a6 del PR #58 conserva CI del
candidato 52801249455 PASS y CI posterior 52801953267 FAIL.
El fallo de identidad corresponde al merge histórico alojado, no al
trabajo nuevo; exige revisión individual de Dirección, no una
excepción general de Git Gate. Ver :doc:`../engineering/ci-cd`.

LAB-0014 sigue NO-GO. La construcción de otro corte exige su propia
admisión, pruebas, procedencia y huellas; ni la CI ni el análisis
local acreditan instalación, reproducción o aceptación física.

Adjudicación puntual de procedencia del PR 58
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dirección adjudicó únicamente
``56b162a6e74d121a8870551f2ec3a0976bbed418`` como procedencia de
merge hospedado histórico. Se conserva el FAIL de la CI posterior
52801953267 y el PASS del candidato 52801249455. La adjudicación
no convierte el FAIL en PASS ni exime otros objetos del Git Gate.
El tratamiento técnico exacto y sus controles negativos se siguen
en :doc:`../engineering/ci-cd`.

QUAL-01: Dirección confirmó la publicación de
``3f82702d9d2e47d29f9f33a692e773674a2cb31e`` en
``refactor/integrated-followup``, preservando los 23 commits de
``3e1abdc1`` y 15 adicionales sobre ``27f945e5``.
La publicación no equivale a integración: verificar por separado
el PR a ``develop``, CI del head, merge y CI posterior. Los
criterios funcionales mantienen sus estados de aceptación; la RTM
sigue VISTA PREVIA. LAB-0014 permanece NO-GO e inmutable. El
siguiente corte requiere perfil, baseline y admisiones exactos;
cualificación física y promoción estable continúan independientes.

Recepción del PR 67 y alcance de construcción técnica
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01: el PR #67 incorporó ``3f82702d`` en develop,
merge ``ecf730ea2dedb10e3d35bf4f6c9377e77efde62a`` con
árbol idéntico al candidato. CI del head 52917199969 PASS;
CI posterior 52917685550 en ejecución al consultar. Se conservan
los 38 commits del candidato y los estados funcionales vigentes.

La construcción técnica privada se distingue de la admisión y
liberación del laboratorio según la disposición posterior de
Dirección. Deben verificarse y registrarse por separado el
corte, insumos, integridad y resultado técnico, así como los
criterios de admisión, decisión de liberación y prueba física.
La construcción no acredita automáticamente ninguno de los
últimos estados. No se registra un paquete construido en este
incremento. LAB-0014 conserva su NO-GO histórico e inmutable;
la RTM sigue VISTA PREVIA y no se modifica la población de
criterios ni se concede aceptación física o estable.

POST: CI posterior 52917685550 PASS, comprobada por separado.
No cambia QUAL-01 ni la disposición NO-GO histórica de LAB-0014.

Recepción técnica privada de LAB-0015
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01: XPR-ROKU-LAB-0015, versión 2.0.58, corte
``1823c808f574ce916ba8659c7d21fd78644785ed``.
Construcción técnica PASS: dos ejecuciones independientes
byte-idénticas, ZIP y recibo verificados por SHA-256 y conservados
en el expediente privado correspondiente a esa identidad.

Admisión NOT_GRANTED; CI hospedada de ese OID pendiente.
Instalación, cualificación física y promoción NOT_RUN.
No se atribuye aceptación funcional a la reproducción del
empaquetado. Los 27 criterios y sus 19 claves conservan la
disposición correspondiente; la RTM continúa VISTA PREVIA.
LAB-0014 permanece NO-GO e inmutable; registrar la evidencia
de la nueva revisión sin sustituir la del laboratorio anterior.

Recepción técnica privada de LAB-0016
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01: XPR-ROKU-LAB-0016, versión 2.0.59, revisión
``dfd839223f9db0f95a464a10c03497473d5e9498``.
Construcción técnica PASS: dos ejecuciones independientes
byte-idénticas y artefacto conservado en su expediente privado.
Admisión NOT_GRANTED; CI hospedada del OID exacto pendiente.
Instalación, cualificación física y promoción NOT_RUN.

El PR #68 se integró mediante ``959b0d51``; CI del candidato
52919795878 PASS y CI posterior 52920218793 aún pendiente en
la consulta. No atribuir dichos resultados al corte construido.
Los criterios de alcance y estados funcionales se mantienen;
RTM VISTA PREVIA. No se alteran LAB-0014 ni LAB-0015.

POST: CI posterior del PR #68, 52920218793 PASS. No se atribuye
el resultado a ``dfd83922``, ni a la admisión de LAB-0016.

Recepción técnica privada de LAB-0017
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01: XPR-ROKU-LAB-0017, versión 2.0.60, revisión
``95e8d8ec5a827d5f972ac2ef63cf67dfdf407e3d``.
Construcción técnica PASS: dos ejecuciones independientes
byte-idénticas; artefacto conservado bajo su identidad privada.

CI posterior del PR #68 52920218793 PASS, atribuida únicamente
a su merge. Publicación y CI del corte nuevo pendientes.
Admisión NOT_GRANTED; instalación, cualificación física y
promoción NOT_RUN. Se preservan los 27 criterios, 19 claves,
38 hallazgos y RTM VISTA PREVIA. No se concede aceptación
funcional por la construcción ni se alteran laboratorios previos.

Recepción técnica privada de LAB-0018
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01: XPR-ROKU-LAB-0018, versión 2.0.61, revisión
``e58cfb02dce6727d1088f1bac7311c1706f46f93``.
Construcción técnica PASS por dos ejecuciones independientes
byte-idénticas, ZIP y SHA-256 en expediente privado.
No se acredita aceptación funcional, audibilidad ni visibilidad
en Roku físico por repetibilidad del empaquetado.

El PR #68 y ambas CI 52919795878/52920218793 conservan PASS en
sus respectivas revisiones. La CI local del corte nuevo seguía
en ejecución; publicación y CI hospedada exacta pendientes.
Admisión NOT_GRANTED; instalación, cualificación física y
promoción NOT_RUN. La RTM sigue VISTA PREVIA y se preservan las
27 etiquetas, 19 claves y los 38 hallazgos, sin alterar laboratorios
previos.

Recepción técnica privada de LAB-0019
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01: XPR-ROKU-LAB-0019, versión 2.0.62, revisión
``46c0b86b88becf53386818c221588b19d7975d8f``.
Construcción técnica PASS, dos ejecuciones independientes
byte-idénticas y custodia privada bajo la identidad lógica.
No acredita aceptación funcional o física del nuevo corte.

Las CI 52919795878 y 52920218793 del PR #68 conservan PASS
en sus revisiones respectivas, no en LAB-0019. CI integral local
del corte en ejecución al consultar; CI hospedada exacta y
publicación pendientes. Admisión NOT_GRANTED; instalación,
cualificación física y promoción NOT_RUN. Se preserva RTM
VISTA PREVIA, las 27 etiquetas, 19 claves, 38 hallazgos
y las disposiciones de los laboratorios anteriores.


Recepción técnica de LAB-0020 y LAB-0021
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01: LAB-0020, versión 2.0.63, revisión
``c8e3d4d81355edcee3453dea4e798888d82be46d``, construcción
técnica repetida con resultado byte-idéntico y verificación
pública local PASS. LIVE-01: preservar dueño de reproducción
al abrir la guía, sin retiro anticipado del intento.

LAB-0021, versión 2.0.64, revisión
``580f9050bb6fafc0a6cfe89d153ea98101198f64``, un ZIP técnico
privado obtenido. LIVE-01 y UX-02: navegación y favoritos por
identidad realmente reproducida; UX-01: activación Portal
utilizable sin asumir autoridad de datos contradictorios;
VID-02 y RES-01: retorno explícito conserva progreso previamente
confirmado, no la posición del error. Pruebas dirigidas sin
fallas en las fases revisadas, sin acreditar recorridos físicos.

Conservar independientes las pruebas públicas, las regresiones
dirigidas, la campaña integral aún pendiente y evidencia física.
CI hospedada y publicación de ambos cortes pendientes; admisión
NOT_GRANTED; instalación, cualificación física y promoción
NOT_RUN. RTM VISTA PREVIA; no se alteran las 27 etiquetas,
19 claves, 38 hallazgos o disposiciones de otros laboratorios.

Corte técnico LAB-0022
~~~~~~~~~~~~~~~~~~~~~~

QUAL-01: LAB-0022, revisión
``c9dc673f4f45c8926af204baa22f89e332089322``, versión 2.0.65.
UX-02 e Inicio: foco alcanzable tras quedar vacía una vista
(128a8dc9); VID-02: rechazo de DRM/HTTP ambiguo (cf8bb59d);
CAT-02: retiro de respuestas por ámbito técnico (5506f114).
Las pruebas dirigidas de retorno de vistas vacías de Continuar
viendo y Favoritos no reportaron fallas.

LAB-0021 conserva dos ZIP independientes byte-idénticos comprobados.
Las verificaciones integrales de los tres cortes se registran
cuando sus resultados exactos estén confirmados; no se presupone
construcción terminada en LAB-0022. Publicación y CI hospedada
exacta pendientes; admisión NOT_GRANTED; instalación, cualificación
física y promoción NOT_RUN. RTM VISTA PREVIA y alcance intacto.

Continuidad de LAB-0023 y LAB-0024
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01: LAB-0022 obtuvo verificación pública PASS y primera
campaña integral Roku FAIL por ETIMEDOUT bajo carga; conservar
el fallo, repetir de forma independiente y no inferir por sí
solo un defecto funcional confirmado.

LAB-0023, 2.0.66, ``d9a0dc17c7a4485928055db5ace0e5464e91239a``:
doble construcción técnica y revisión independiente PASS;
SUB-01/02, 467b1798 retiene SRT al recuperar una ruta para el
mismo título. CI pública e integral Roku en ejecución.

LAB-0024, 2.0.67, ``d5a023311771f3a3a34714ee366c262e266722a0``:
SET-01, e1d6631f coteja persistencia de preferencia de siguiente
episodio mediante readback y rollback; CAT-02, 200ee03f aísla
la caché VOD según configuración técnica del proveedor. Sus
pruebas dirigidas PASS, construcción técnica en ejecución.

No se conceden estados de admisión o cualificación física.
Instalación, cualificación y promoción NOT_RUN; publicación
y CI hospedada exacta pendientes. RTM VISTA PREVIA y alcance
vigente sin cambios ni nuevos identificadores.


Trazabilidad técnica LAB-0025 a LAB-0028
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

AUD-01/02: 92b9c124 separa selección solicitada y efectiva en Live/VOD.
CAT-02: 737b2b9c delimita admisión de páginas VOD; 88feae30 aísla
búsqueda por configuración técnica. VID-05: 4aecad15 exige observación
del renderer vigente y 347ac903 delimita caché por contexto local y
configuración técnica.

SEC-01: 9a3a5f17 distingue ausencia real de PIN de estado incierto;
f3228053 y 85f477bd verifican retiro y escritura de contadores. 0635d9bf
limita PIN Live a la identidad del canal; 209722d1 revoca la autorización
al cambiar la configuración técnica incluso con ámbito local estable.
UX-02: 01567a9e corrige la zona segura de la guía. LAB-0028,
2.0.71, ``efd6d4018604acca9a3f8b95fc6511d8d10fcc5b``, conserva pruebas
dirigidas PASS, sin cerrar la matriz SEC-01 ni acreditar hardware.

QUAL-01: resultados integrales de cada corte registrados por separado;
LAB-0025 primer Roku FAIL ETIMEDOUT y reintento en curso. LAB-0026
pública/Roku local PASS. Admisión NOT_GRANTED, cualificación física y
promoción NOT_RUN; RTM VISTA PREVIA.


Trazabilidad técnica LAB-0029
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

CAT-02/CAT-03: ae684392 clasifica Search en completo, parcial o
inválido sin mutar descriptores del proveedor o filas publicadas.
a6c71533 aplica la admisión explícita a categorías y canales Live;
la vista conserva propiedad, foco y reintento. c017ef16 reintegra
el arnés de propietario Live con 33/33 controles, también PASS
sobre la base anterior con el arnés corregido. No se atribuye
el fallo histórico de extracción a la fuente productiva.

POST: LAB-0025 repetición Roku PASS tras FAIL ETIMEDOUT; LAB-0026,
LAB-0027 y LAB-0028 pública/Roku local PASS. LAB-0029 conserva
Git Gate 92/92, doble construcción técnica y revisión dirigida
independiente PASS. La campaña integral de este corte se registra
separadamente. SEC-01, CAT-02 y UX-02 no reciben aceptación física
por estas pruebas. RTM VISTA PREVIA; admisión NOT_GRANTED.

POST LAB-0029: la verificación pública local y la campaña integral de
fuentes/replay Roku terminaron PASS para el corte 093a7f70.
Los resultados físicos, admisión y promoción continúan independientes;
no se ha ejecutado CI hospedada para este corte.

Conciliación de alcance sobre LAB-0029
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El cotejo PM/BA de la directiva acumulativa v0.7.0 comprende
H01–H38 y sus relaciones con las 27 etiquetas y 19 claves de
la tabla sucesora. Se mantienen 23 P0 y cuatro P1, sin
reclasificar estados por cantidad de commits ni crear nuevas
identidades. LAB-0029, fuente 093a7f70, verificó CI pública local
y campaña Roku integral PASS; b0e625bd es registro posterior.
No constituye revisión visual integral, aceptación física ni
CI hospedada. Se conserva el expediente privado de Dirección.

Los residuales P0 ejecutables de mayor valor son:

* UX-02 / scenegraph-navigation-controls (H01–H04, H05,
  H07, H25, H32): verificar con medidas y recorridos el foco
  único, geometría del rail, estado vacío y carga en todas las
  superficies pertinentes. 128a8dc9/01567a9e corrigen retorno
  vacío y zona segura de guía; no acreditan todos los layouts.
  CatalogStateView está en su módulo propio y acepta viewport;
  la carga Live usa geometría fija. Comparar con su preview
  efectivo, caracterizar y corregir sólo una discrepancia
  reproducida.
* CAT-02/CAT-03 / catalog-pagination-owner y SEC-01 /
  parental-policy-boundary (H06, H09, H22–H23, H28–H31,
  H33, H36–H37): contrastar todos los consumidores de admisión,
  PIN y persistencia con el contexto técnico estable o cambiado.
  88feae30/200ee03f/209722d1 separan ámbitos, ae684392/a6c71533
  separan admisión y vista, y 0635d9bf/85f477bd limitan grant
  Live y protegen intentos. Queda la matriz transversal con
  retiro, respuesta parcial/ambigua, origen/foco, datos legados,
  fallo de actualización y autorización. No inferir una
  vulneración sin caso RED; no introducir login ni perfil propio.
* UX-01, UX-04/05, VID-01–04, RES-01/02, AUD-01/02,
  SUB-01/02, SER-01/02 y CAT-01, en sus claves existentes:
  conservar implementación y oráculos y ampliar recorridos
  compuestos sólo en brechas comprobables. Las rutas de datos
  reales UX-03 y VID-05 (I-D) no se completan con datos
  inventados ni con evidencia Linux/Bridge; la audibilidad,
  sincronía, estabilidad y reanudación físicas se prueban
  separadamente. HOME-01, LIVE-01 y SET-01/02 conservan alcance
  P1 y sus relaciones con defectos de seguridad y foco P0.
* QUAL-01 / architecture-rtm-boundary: controles del corte,
  trazabilidad y revisión independiente de construcción,
  admisión y liberación. No confundir con lógica productiva.

La refactorización funcional de 6.6 conserva las relaciones
anteriores y las actividades de organización modular existentes.
No equivale a un cierre por número de carpetas. Se preservan
los estados de aceptación vigentes (20 I-F, tres I-D y cuatro
P-R como último censo documentado), hasta nueva conciliación
verificada; ningún H recibe aceptación automática. RTM VISTA
PREVIA. Admisión NOT_GRANTED; físico/instalación/promoción
NOT_RUN. No se sustituye el FAIL histórico ni la disposición
de LAB-0014.

Trazabilidad del incremento de propiedad funcional
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Corte ``18ce531fafce8a38cd18d4289af09a24b7147f58``. Se conservan
los resultados dirigidos por identidad de commit; no sumarlos
como medida de cobertura ni atribuirlos al comportamiento
físico:

* UX-02 y organización modular: 570d9091 encapsula FocusFrame
  y LoadingIndicator; RED tres fallas/17 pruebas, GREEN 17/17
  en control independiente. eb378351 adecua arnés compartido,
  26/26. Se conserva ENOENT de spinner_viewport por URI
  histórica de fixture; b1bdd73e corrige el consumidor,
  integrado en e3156cc0. Verificar el corte sucesor.
  b79773f5 ajusta zonas seguras de Settings, RED de diez
  elementos y GREEN dirigido 40/40.
* SUB-01/02, VID-03/04 y RES-02: fc55fcac y 322d1192
  protegen publicación de subtítulos frente a intento terminal
  o renderer terminal antes de su aviso lógico (25/25 y
  36/36 respectivamente; poblaciones separadas). Visibilidad,
  sincronización y recuperación físicas no probadas.
* CAT-02, SEC-01 y LIVE-01: f1044575 vincula columnas Live
  al proveedor técnico, con terminales y recuperación
  independientes, 16/16 dirigidos. 23b8cf37 delimita la
  caché por configuración técnica, 21/21 dirigidos. 75b26c1b limita el PIN
  de categoría fullscreen por identidad y renderer, 57/57.
  La matriz transversal de autorización continúa abierta.
* SET-01/02, SEC-01 y RES-01: af2c2484 evita transacción
  de retiro sin escritura, con 35/35 controles ampliados.
  106d8e6a delimita la cadencia de escritura de progreso
  por dueño, con 54/54. No se acredita almacenamiento físico.

La comprobación integral del corte combinado continúa por
separado. Se conservan H01–H38, las 27 etiquetas y 19 claves,
los estados vigentes y RTM VISTA PREVIA. No se adjudica
aceptación, cualificación física ni promoción de un
laboratorio por estas pruebas.

Recepción técnica de LAB-0030
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01: LAB-0030, versión 2.0.73, corte
``5ed8e075ae227bd822e584fed99bafd8b610a51d``.
Construcción técnica privada Modelo B PASS, expediente y
huella SHA-256 comprobados en custodia privada.
CI pública y Roku integral de ese OID en ejecución al
registrar; no se concede aceptación. Admisión NOT_GRANTED;
instalación, cualificación física y promoción NOT_RUN.
RTM VISTA PREVIA. Se preservan los artefactos anteriores
y no se modifican los criterios funcionales por esta recepción.

Controles dirigidos posteriores a LAB-0030
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01: LAB-0030, fuente 5ed8e075, pública local exacta
PASS, construcción privada repetida byte-idéntica y CRC
10/161 miembros. Cualificación local integral Roku aún en
ejecución al consultar; no se confunde con instalación física.
Admisión NOT_GRANTED; físico/promoción NOT_RUN.

El corte sucesor ``d47b9d06e39eda4f1af95e2429a948e997d8ffc8``
integra 9c5f14df (AUD-01/02, recuperación de pista preferida
sin reemplazar solicitud manual; 24/24), 194d2422 (UX-02/05
rail compacto legible, 27/27), 1ebd52ad (CAT-02/SER-01,
caché por configuración técnica, 30/30) y a014412d
(CAT-02/SER-01/SEC-01, retiro de detalle y temporada por cambio
de proveedor antes de interpretar terminal; 18/18). Cada
control conserva su propia población y RED previo. No se
consideran pruebas físicas ni sustituyen el control integral
de cada revisión. Versión 2.0.74 en preparación; construcción
y verificación exactas pendientes. RTM VISTA PREVIA y alcance
27 etiquetas/19 claves/H01–H38 intacto.

Recepción local LAB-0030 y corte LAB-0031
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01: LAB-0030, 2.0.73, revisión 5ed8e075, pública
y Roku integral local independiente PASS, Git Gate 117/117,
dos construcciones byte-idénticas. Roku: 221 fases dirigidas
y 5337 marcadores crudos; replay histórico 362/362 separado.
No sumar poblaciones ni trasladar resultados a otro OID.

H21, SER-01/02, UX-04 y SEC-01: 50ce851f asocia la transferencia
entre temporadas al contexto técnico vigente; rechaza
respuesta, error o cancelación retirados antes de afectar
el intento sucesor. RED 85 PASS/5 FAIL y GREEN 90/90.
No acredita navegación episódica ni reproducción física.

LAB-0031, 2.0.74, fuente
``29356a0c37ae383d9b278d6e2438766ac890af0d``: construcción
técnica privada PASS, CI local pública/Roku en ejecución.
a3796da0 documenta el diagnóstico de transporte y alcance
para el carril de revisión existente; no se acredita
publicación o CI hospedada. Admisión NOT_GRANTED; instalación,
cualificación física y promoción NOT_RUN. RTM VISTA PREVIA,
sin modificar criterios o entregas históricas.

Verificación local LAB-0031 y duración del sucesor
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01: LAB-0031, versión 2.0.74, fuente
``29356a0c37ae383d9b278d6e2438766ac890af0d``, pública local
PASS y repetición de construcción byte-idéntica PASS. La
primera campaña Roku integral registró FAIL por ETIMEDOUT
en overview-green; control aislado 20/20 PASS. La réplica
integral serial permanece en ejecución. No se reemplaza
el FAIL histórico por una prueba dirigida.

VID-03/04 y RES-01/02: 0a236657 conserva la duración VOD
establecida; ampliación independiente 13 PASS/2 FAIL.
611d7918 conserva evidencia de duración nativa confirmada
durante buffering y la reinicia al instalar o retirar la
ruta. GREEN 15/15 y QA adicional 9/9 son poblaciones
distintas. LAB-0032 permanece en preparación; no se atribuye
aún verificación integral ni construcción a un corte nuevo.

RTM VISTA PREVIA; H01–H38, 27 etiquetas y 19 claves se
conservan. Admisión NOT_GRANTED; instalación, cualificación
física y promoción NOT_RUN. CI hospedada del corte exacto
pendiente. No cambiar los artefactos ni la aceptación.

Recepción LAB-0032 y persistencia del sucesor
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01: LAB-0032, 2.0.75, fuente
``1c2920a61232abebcdc02f3aea1dd53f898ef1fe``, construcción
técnica privada, verificación pública local y repetición
byte-idéntica PASS. Primera campaña Roku integral FAIL
por ETIMEDOUT, réplica serial en curso. El control integral
no se declara PASS hasta concluir con evidencia exacta.

El PR #69 tiene candidato 7e579e2a, base 959b0d51,
revisión especializada local PASS registrada COMMENT;
CI hospedada 52992615962 en curso. No acredita integración,
CI del corte LAB-0032 ni aprobación formal.

UX-01 y SEC-01: 198b6ab5/77505189 restituyen el registro
previo de cooldown Portal ante almacenamiento no confirmado;
no se emite una renovación genérica por ese fallo.
SEC-01: 6b23e14d/31cee7db verifican escritura y flush de
migración de persistencia, revalidan cada colección y
conservan guarda ante datos contradictorios; sólo se
restituyen escrituras propias verificadas. QA independiente
PASS de los controles dirigidos de ambos frentes, sin
aceptación transversal ni acreditación física. Son cambios
posteriores a LAB-0032, integrados en 39cc7bab (versión
2.0.76 en preparación); no se atribuyen al laboratorio
anterior.

RTM VISTA PREVIA, 27 etiquetas/19 claves/H01–H38 intactos.
Admisión NOT_GRANTED; instalación, físico y promoción
NOT_RUN. No se modifican artefactos ni criterios canónicos.

Cierre de verificación LAB-0032 y fuente LAB-0033
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01: LAB-0032, 2.0.75, fuente 1c2920a6, pública local,
construcción privada y repetición byte-idéntica PASS.
Primera campaña Roku FAIL ETIMEDOUT conservada; réplica
serial integral PASS, 223 fases y 5240 marcadores crudos;
replay histórico 362/362 separado.

PR #69 MERGED, 8c09002d, árbol idéntico al candidato 7e579e2a,
padres 959b0d51 y 7e579e2a; CI candidata 52992615962 y
posterior 52993477965 PASS. Revisión técnica COMMENT,
no aprobación formal GitHub (ruleset: cero requeridas).
Esta evidencia hospedada no corresponde a fuentes sucesoras.

LAB-0033, versión 2.0.76, fuente
``1edf614160d9dae313ff0bc914da93b2d12df6f4``: incluye
el merge hospedado; construcción técnica privada y
repetición byte-idéntica PASS, pública y QA Roku local
en curso. No se acredita CI hospedada de ese OID.
Admisión NOT_GRANTED; instalación, cualificación física
y promoción NOT_RUN. RTM VISTA PREVIA, 27 etiquetas,
19 claves y H01–H38 conservados. Ninguna aceptación
funcional se deriva exclusivamente de estas evidencias.

Verificación LAB-0033 y protección parental posterior
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01: LAB-0033, 2.0.76, fuente 1edf6141, construcción,
repetición byte-idéntica, pública local y campaña Roku
integral serial PASS: 225 fases, 5421 marcadores estructurados;
replay histórico 362/362 separado.

SEC-01: defecto de concurrencia de intentos parentales
reproducido en 7e579e2a, 1c2920a6 y 1edf6141. 6587843f
revalida snapshots y restituye únicamente cambios propios
observados, conservando la guarda ante concurrencia;
QA independiente 96/96 y 77/77 en poblaciones separadas.
No atribuir esta corrección al PR #69 ni al artefacto
inmutable LAB-0033; aceptación transversal pendiente.

LAB-0034, 2.0.77, fuente
``47d792c497686da65e1f09152c9afc822c7f73a7``: construcción
técnica privada y repetición byte-idéntica PASS; reintentos
sobre destino existente rechazados por colisión (FAIL 2).
Pública y QA Roku integral del corte en ejecución.
El runner histórico run_vod_timeout_resources reproduce
ENOENT de rutas antiguas en 29356a0c y 0a236657, fuera de
CI vigente; no acredita falla funcional del producto.

RTM VISTA PREVIA; H01–H38, 27 etiquetas y 19 claves intactos.
Admisión NOT_GRANTED; instalación, cualificación física
y promoción NOT_RUN. Sin transferencia de resultados
entre fuentes ni modificación de artefactos.

Verificación LAB-0034 y controles del sucesor
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01: LAB-0034 2.0.77, corte 47d792c4, pública local,
construcción, repetición byte-idéntica y campaña Roku
integral serial PASS: 226 fases, 5517 marcadores;
replay histórico 362/362 separado. Conservar el FAIL
esperado del reintento por destino existente; recibo en
custodia privada. No acredita aceptación física.

SET-01/02 y SEC-01: 74ad62ce retira únicamente eventos
terminales de diálogos y protege acciones destructivas
y foco de eventos retirados. SEC-01: 4309d26c revalida
historial VOD/Live, preserva cambios concurrentes y
mantiene guarda ante restauración no confirmada; revisar
consumidores historial, favoritos y último canal.
QUAL-01: 4c46499b ancla verificación histórica de versión
a merge fijo y manifiestos alcanzables. QA independiente
PASS dirigido, sin aceptación transversal.

Los tres cambios son posteriores a LAB-0034; corte
``7e825a6563e1fcb558d1d3a9a9f6cd56e7101d8f`` (2.0.78),
construcción, pública local y Roku integral exactas
en ejecución. CI hospedada no acreditada; transporte
Git autenticado dry-run rc 128 por credencial.

RTM VISTA PREVIA, H01–H38, 27 etiquetas y 19 claves
intactos. Admisión NOT_GRANTED; instalación,
cualificación física y promoción NOT_RUN.

Verificación de cortes LAB-0035 a LAB-0037
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01: LAB-0035 2.0.78, fuente 7e825a65, pública local
528/14 suites y contrato 121/121 separado; construcción
doble PASS, Roku integral serial PASS 230 fases/5581
marcadores y replay histórico 362/362 separado.

LAB-0036 2.0.79, fuente 46b51b3e, pública local 531/14
suites, contrato histórico 121/121 separado y doble
construcción PASS. QA focalizada PASS de retiro de audio,
diálogo episódico, bootstrap y organización Settings/Debug.
Roku integral FAIL RC1, cuatro fases iniciadas/tres completas,
393 marcadores por conteo fijo de propietarios 4 vs 5;
replay NOT_RUN. a0e03b84 corrige el oráculo con propiedad
explícita y negativos; no modifica el FAIL del corte.

El candidato 364c45ea, con MainScene y WatchPersistence
cohesionados, tuvo preflight público FAIL por ruta obsoleta
en test_library_root_layout; sin ZIP. 3dd72cbc corrige
el localizador preservando equivalencia, tres controles
PASS y seis negativos.

LAB-0037 2.0.80, fuente ebaf0cdd, pública local 540/14
suites y contrato histórico 121/121 separado, construcción
doble PASS, Roku integral PASS: 233 fases/5842 marcadores
PASS y replay histórico 362/362 separado. No sumar las
poblaciones como cobertura única ni trasladar evidencias.

CAT-02: candidato LAB-0038 bb06801c, propiedad de transporte
de SearchScreen. Pública local 542/14 suites y contrato
121/121 separado PASS; construcción y QA Roku pendientes.
RTM VISTA PREVIA, H01–H38, 27 etiquetas y 19 claves intactos.
Admisión NOT_GRANTED; instalación, cualificación física
y promoción NOT_RUN. CI hospedada exacta no acreditada.

Verificación de cortes LAB-0038 y LAB-0039
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01: LAB-0038 2.0.81, bb06801c, pública local
542 pruebas/14 suites y contrato histórico 121/121
separado PASS, doble construcción PASS, Roku integral
PASS 234 fases/5877 marcadores, replay histórico
362/362 separado.

LIVE-01 y QUAL-01: LAB-0039 2.0.82, 2fc89b89, propiedad
de navegación y retorno LiveScreen, rechazo de identidad
ambigua y conservación de fallback vacío. Pública local
544 pruebas/14 suites y contrato histórico 121/121
separado PASS, doble construcción PASS, Roku integral
PASS 235 fases/5921 marcadores, replay histórico
362/362 separado. No sumar poblaciones.

CAT-02, SER-01 y QUAL-01: LAB-0040 2.0.83, 0940a60d,
propiedad del transporte detalle VOD y temporadas en
VodDetailScreen, retiro definitivo de propietario
rechazado; corrección de dobles históricos de navegación
sin alterar expectativas. Pública local 546 pruebas/14
suites y contrato histórico 121/121 separado PASS.
Construcción y QA Roku integral exactas en ejecución.

RTM VISTA PREVIA, H01–H38, 27 etiquetas y 19 claves intactos.
Admisión NOT_GRANTED; instalación, cualificación física
y promoción NOT_RUN. No se acredita CI hospedada exacta
ni aceptación funcional; fallos históricos preservados.

Incidencia física de búsqueda: despacho P0
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dirección informa que búsqueda no funciona en la última
entrega probada. FAIL reportado (clase R, v0.7.0);
atribución provisional a LAB-0040, 2.0.83, 0940a60d,
último ZIP comunicado, pendiente confirmar identidad
instalada. No se conoce dispositivo, consulta, recorrido
ni síntoma específico. PASS local del corte se conserva
sin convertirlo en aceptación funcional.

H22 (P0) y H29 (teclado y retorno, secciones 5.9/5.9.1
del registro v0.7.0) se vinculan directamente a CAT-03,
UX-02/03/05 y SEC-01; CAT-02 apoya la verificación
transversal de deduplicación, caché y límites. La prioridad
P0 deriva del acceso bloqueado reportado, no de una
reclasificación general de H29. Catalog/Search/Library:
reproducir envío, respuesta activa, admisión parcial,
selección de película/serie, Cancelar/Atrás y retorno
con foco; conservar datos válidos, descartar respuesta
retirada, impedir cruce de contexto. QA independiente
verifica RED/GREEN, casos negativos y CI exacta; la
repetición física del recorrido corregido decide el
cierre funcional. No inventar causa ni ampliar alcance.

Backlog existente catalog-pagination-owner, tarea
XPR-TSK-ASIS-C06-01, P0 en curso. RTM VISTA PREVIA:
no generar otro libro, cambiar claves o suplir ancestro.
Los denominadores históricos y el artefacto reportado
se conservan. Admisión y aceptación permanecen separadas.

Diagnóstico dirigido de búsqueda
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

H22/H29, CAT-03 y CAT-02 transversal: 6ba8840f conserva la
acción Historial anunciada sin leer KeyboardDialog.buttons
(WRITE_ONLY). RED: error Count al activar esa acción,
GREEN keyboard-confirmation 31/31 y provider-context
41/41 separados. 34194ddb descarta diálogo o selección
de historial del proveedor anterior: RED 31 PASS/2 FAIL,
GREEN keyboard-confirmation 33/33 y provider-context
41/41 separados. Conserva acceso directo sin login.
Ambos cambios integrados localmente en f6158f82.

56d68ea4 (candidato local independiente) propone acción
explícita ante filtro de códec que oculta resultados
admitidos, sin nueva solicitud ni pérdida del filtro de
tipo; verificación combinada pendiente. La falta de
watch scope local puede impedir acceso a controles aun
con resultados de contexto técnico válido; corrección
en implementación. SEC-01 exige preservar ámbito sin
inventar cuenta ni usar tokens como identidad persistente.

No atribuir estos defectos exclusivamente a la ejecución
física reportada: identidad instalada no confirmada. P0
catalog-pagination-owner permanece en curso, QA independiente
y repetición física pendientes; ningún PASS físico nuevo.
RTM VISTA PREVIA, aceptación no otorgada.

Corrección combinada local de búsqueda y repetición LAB-0041
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

H22/H29, CAT-03, CAT-02 transversal, UX-02/03/05 y SEC-01:
939eb59e integra 56d68ea4/d0d076f3, acción explícita de
recuperación por filtro códec con efecto global persistido,
sin otra consulta ni reset del filtro de tipo. 779a7eff
habilita controles de tipo y reúso de consulta pendiente
idéntica con contexto técnico estable sin watch scope;
RED 33 PASS/2 FAIL; GREEN 40/40 keyboard-confirmation,
26/26 inflight, 41/41 provider-context y 31/31 general
separados. Rechaza contexto no disponible o retirado.
3a170b6f caracteriza callbacks, nodo dueño y admisión
en viaje SceneGraph simulado: éxito, parcial, error,
cancelación y retiro mediante fixture aislado. No acredita
SDK/proveedor privado ni reproducción del defecto físico.

El P0 búsqueda permanece abierto a recorrido físico;
no adjudicar causa única, versión instalada no confirmada.
Verificación integral del corte 939eb59e pendiente de
resultado exacto al registrar.

QUAL-01: LAB-0040 2.0.83 0940a60d, pública 546/14 suites,
contrato 121/121 separado, doble construcción PASS,
Roku PASS 236/5950, replay362 separado.
LAB-0041 2.0.84 b1a47ac0, pública y doble construcción
PASS, primer Roku timeout RC1 conservado; repetición
serial RC0 PASS 237 fases/6002 marcadores, replay362/362
separado. Causa puntual del timeout no demostrada.
No trasladar resultados entre cortes.

RTM VISTA PREVIA, H01–H38, 27 etiquetas y 19 claves intactos.
Admisión NOT_GRANTED; físico y promoción del nuevo corte
NOT_RUN; ninguna aceptación funcional definitiva.

Conciliación física confirmada LAB-0040
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dirección confirma LAB-0040, 2.0.83, como versión probada.
Fuente de construcción 0940a60d; identidad binaria
instalada no comprobada independientemente. Búsqueda:
FAIL físico reportado, sin invalidar evidencia local PASS.
Siete capturas privadas reportadas, no examinadas en este
registro ni publicadas. El informe vincula estos H
existentes, sin adjudicar causa ni inventar síntomas:

* H22/H29 (CAT-03, CAT-02 transversal, UX-02/03/05,
  SEC-01): teclado, consulta, admisión, resultado parcial,
  foco y retorno, P0 por acceso bloqueado.
* H21/H30/H10/H11/H20 (CAT-01/02, UX-02/03/04,
  VID-05, SER-01/02, RES-01): temporadas, episodios,
  ficha, arte, metadatos válidos y retorno.
* H15/H18 (UX-02, VID-01/05, SET-01, RES-02,
  AUD-01/02, SUB-01/02): menú, selección efectiva,
  audio audible y subtítulos visibles según entorno.
* H23/H33 (SEC-01, SET-02, HOME-01, RES-01, SER-01):
  escritura y lectura, contadores, contexto y recuperación.
* H12–H14 (VID-01–04, UX-02/04/05, SUB-02, RES-01/02):
  duración, posición efectiva, buffering, seek y retorno.

Las relaciones y prioridades completas se conservan en la
tabla original de v0.7.0; estas agrupaciones orientan el
despacho a los responsables canónicos. QA debe distinguir
evidencia reportada, causa reproducida, corrección local
y repetición física; no declarar FAIL individual de un
criterio sin su evidencia ni PASS físico del sucesor.
La RTM sigue VISTA PREVIA, sin suplir el ancestro ni
cambiar las 27 etiquetas/19 claves/H01–H38. El corte
LAB-0040 y los controles de LAB-0042 permanecen inmutables.

Correcciones locales posteriores a la prueba física de LAB-0040
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

La evidencia física de LAB-0040 no se modifica. H22 mantiene P0;
H29 conserva P1 salvo que se compruebe bloqueo o salida involuntaria.
El frente de búsqueda requiere repetir el recorrido en Roku: los
nodos SceneGraph y el proveedor sintético no reproducen por sí solos
el fallo físico reportado. Se corrigieron por separado los controles sin ámbito
local, el contexto del teclado y los resultados ocultos por el filtro
global. La causa física única no está acreditada.

H21: los cambios 662fb3a5, fb2df69b, bccd07b6 y c1be2415
conservan la posición, ofrecen la acción explícita de siguiente
episodio y recuperan la temporada admitida al reanudar desde
Historial o Continuar. No hay reproducción automática inferida;
se rechazan identidad, contexto y respuestas retiradas. El módulo
VodResumeSeason es colaborador de HomeScreen, no un servicio nuevo.

H15/H18: el primer OK revela los controles enfocados; Play/Pausa
mantiene su función dentro de submenús. H12-H14: 9ff93dec evita
publicar reloj y posición de una fuente no instalada o retirada.
Estas pruebas no acreditan audio audible ni subtítulos visibles.

H23/H33/H30: bc05854e y c31dae90 conservan canales Live al filtrar
VOD, evitan sondearlos como películas y proyectan únicamente arte
admisible para Historial. El reinicio simulado verifica bytes y
ámbito, no la persistencia física ni la causa reportada. 45f61dea
conserva el foco y hasta cinco temporadas visibles al final del rail.

QA 04602aa4 y c447fa5d caracterizan el recorrido compuesto hasta
la relectura de progreso; se mantiene la sensibilidad a pérdida de
posición. Los 17 maestros SVG se reconstruyeron con igualdad RGBA
respecto a los PNG existentes; cuatro controles del sistema visual
pasaron localmente. No equivale a inspección visual en Roku.

LAB-0042 2.0.85, corte 134062b0: construcción doble y verificación
pública PASS; campaña Roku FAIL por ETIMEDOUT de Continuar viendo.
La evidencia original queda preservada. 676b25ea aísla escenarios
independientes con el plazo original de 15 s por intérprete, sin
reintentos ni pérdida de aserciones. La campaña completa del
sucesor debe verificarse sobre su propio corte exacto.

RTM VISTA PREVIA; P0 físico abierto, aceptación NOT_GRANTED.

La portada de la ficha conserva el panorama como primera opción
y las portadas del mismo título como alternativas limitadas.
No se incorporan rutas privadas al historial. El fallo de una
imagen no debe sustituirla por la de otro título.

b14fb2c3 bloquea selección y avisos de subtítulos cuando el
renderer termina antes que el controlador. b4567c36 recupera la
extracción del contrato histórico de preparación de menús,
14/14 controles. Los arneses históricos run_caption_switch
(owner-green) y run_caption_dedup (green) ya fallaban en
134062b0: faltan colaboradores de extracción; al incorporarlos
sólo para diagnóstico, el primero solicita pistas nativas que
su fixture no ofrece y el segundo espera aceptar un ID ambiguo.
No se cambiaron sus aserciones ni se consideran PASS. El carril
canónico usa run_caption_roster y la prueba de preparación.

H23/H33: 2b5ae936 reproduce una vista vacía después de un
Write/Flush y su restauración fallidos. Al volver a leer, se
recuperan sólo los bytes previos que todavía pertenecen al
contexto; un reemplazo ajeno no se sobrescribe. RED 11 PASS/6 FAIL
y GREEN 17/17, con vecinos independientes. El almacenamiento y
reinicio físicos siguen sin cualificar; no se demuestra que ésta
haya sido la causa del informe de LAB-0040.

Criterios de continuidad, foco y arneses históricos
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

H21, SER-01/02, RES-01 y UX-04/05: comprobar continuidad
entre temporadas con identidad real de serie/temporada/
episodio. No inferir identidad de posición o etiqueta.
Conservar progreso y origen, titularidad de contexto y
respuesta, rechazar retiros, duplicados y respuesta
contradictoria. Catalog/Video/Library y QA: recorrido
compuesto con frontera de temporada, recuperación, cambio
de contexto y retorno; no acreditar reproducción física.

SET-01, UX-02/05: SettingsScreen mantiene foco y acción
válidos por categoría, restaura selección al volver y
rechaza notificaciones de diálogos retirados; ninguna
acción ajena al panel vigente. SceneGraph/Library y QA
verifican cada categoría, extremos, retorno y negativas.
La prioridad de SET-01 no cambia por este despacho.

SUB-01/02, AUD-01/02 y QUAL-01: run_caption_switch
(owner-green) y run_caption_dedup (green) conservan FAIL
histórico documentado. QA y Audio/Video contrastan contrato
actual, extracción, disposición real de pistas y rechazo
de ID ambiguo. Corregir únicamente una causa demostrada
con positivos y negativos; no omitir ni rebajar aserciones
para ocultar regresión. Reincorporar obligaciones vigentes
al carril pertinente o mantener evidencia histórica y
trazabilidad del control canónico. Sin PASS nuevo.

Se conservan estados, 27 etiquetas, 19 claves y H01–H38.
RTM VISTA PREVIA, aceptación no otorgada. El resultado de
cada encargo se registra por revisión exacta posteriormente,
sin modificar el laboratorio previo ni la disposición física.

Continuidad entre temporadas y controles posteriores
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

H21: ea4f56ea acepta sólo la temporada consecutiva identificada
en el directorio del padre verificado. Sin ancla, número único,
restricción válida o respuesta del dueño vigente no se ofrece un
destino inventado. La selección es explícita, conserva el progreso
anterior y no activa reproducción automática. 9f70ea44 prueba el
recorrido compuesto 24/24; la mutación sin guardado falla como se
espera. La primera ejecución del arnés de navegación agotó su plazo;
c49d07e0 conserva las 145 aserciones en cuatro escenarios
independientes, con 15 s por intérprete y salida idéntica.

SET-01/UX-02: 4c47baf0 conserva el foco por categoría de Ajustes
sólo si el control sigue visible; 43/43 verificaciones locales.
SUB-01/02 y AUD-01/02: ece3e710 concilia los dos arneses históricos
con inventario explícito y rechazo de IDs ambiguos. Las expectativas
históricas se conservan; el carril activo verifica los contratos
vigentes y no atribuye audibilidad ni visibilidad físicas.

LAB-0043 permanece inmutable. La cualificación del siguiente corte
se registra por separado; RTM VISTA PREVIA y aceptación NOT_GRANTED.

Disponibilidad física VOD y discrepancias LAB-0043
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Registro acumulativo de Dirección v1.0.1: LAB-0043,
2.0.86, de1457dc, FAIL físico observado/reportado
H04/H05/H09/H26/H34; CAT-01/CAT-03, UX-01, QUAL-01.
Películas, Series, Infantil y Anime no cargan; Live lista
1034 canales, no prueba sintonía audiovisual. LAB-0040
mostraba 96 títulos de Series y ficha/episodio: posible
regresión no demostrada en condiciones equivalentes.
PASS local de LAB-0043 intacto (247 fases, 6224 marcadores,
replay 362/362 separado, pública y doble build PASS).
Búsqueda y VOD reproducción no revalidados físicamente
por impedimento; no asignar FAIL específico nuevo.

P0 disponibilidad: Catalog/Portal/Network/Library y
Architecture con QA independiente contrastan solicitud,
contexto, propietario, respuesta, paginación, vista y
reintento entre ambos cortes. DoD: éxito representativo,
vacío, error observado/desconocido, parcial, retiro,
cancelación, cambio de ámbito, retorno/foco, cuatro
categorías e Inicio funcionales, restricciones aplicadas
y Live intacto. Caracterización RED/GREEN, diagnóstico
saneado por etapa y repetición física del corte corregido.
H34: distinguir enlace, estado guardado y pruebas directas
no realizadas; no inferir causa a partir de mensajes.

H23/H30/H33 (HOME-01, RES-01, SER-01, SEC-01, SET-02):
una entrada sin arte frente a conteos cero. P0 diagnóstico
de persistencia, P1 arte; verificar fuente, alcance,
proyección y registro duradero, reinicio, conteos,
identidad Live/VOD y fallos de escritura, no afirmar
pérdida sin evidencia.
H08/H02 (UX-02, LIVE-01, SEC-01): solape texto/pestañas
Favoritos, P1; estados por tipo, foco, alta/baja y
reinicio separados. No adjudicar H06 por lista vacía.
H35/H38 (SET-01/02, SER-02, VID-05, QUAL-01) y H21:
distinguir acción manual de preferencia automática,
consulta HEVC general frente a Main/Main10 y perfiles
específicos, salida física y capacidad. P1 salvo bloqueo
material demostrado. QA verifica parámetros y variante
sin inventar compatibilidad ni inferir reproducción 4K.

Mantener las prioridades canónicas restantes, RTM VISTA
PREVIA, 27 etiquetas/19 claves/H01–H38 y ancestro
histórico. No publicar capturas ni localizadores privados.
Aceptación integral no otorgada; no bloquear trabajos
independientes ni modificar el laboratorio probado.

Correcciones dirigidas de catálogo y diagnóstico
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

H04/H05/H09/H26/H34, CAT-01/CAT-03, UX-01, QUAL-01:
comparación local 0940a60d/de1457dc/9221cc74 no reproduce
la indisponibilidad general con respuestas válidas.
HTTP 500 y contexto cambiado eran indistinguibles en el
mensaje de error. 58eb7d5b diferencia estados reconocidos
de causa desconocida, sin afirmar fallo de red ni exponer
detalles privados. RED 11 PASS/12 FAIL, campaña ampliada
GREEN sin FAIL. 0847cc0f reintenta página inicial fallida
desde rail seleccionado con dueño vigente, QA 55/55.
9beddbf1/ab106dd0 caracterizan propietario SceneGraph y
scope persistente con proveedor simulado, sin acreditar
contrato físico. P0 disponibilidad sigue abierto.

H23/H30/H33: 8d0cf6f5 evita heredar arte ante identidad
contradictoria/protegida, sin borrar registro. RED
23 PASS/2 FAIL, QA GREEN 25/25. No acredita persistencia
física ni pérdida anterior. H08/H02: e611d974 evita
solape de avisos de capacidad en pestañas Favoritos y
conserva avisos completos en Live; revisión dirigida
local, visibilidad física pendiente.

H35/H38: 9c9b5f58/e7af63c8 distinguen familia, perfil y
nivel probado, con observaciones positiva/negativa/
faltante/mixta y recuperación; 5c5cef0e mantiene
desconocido cuando consulta estrecha negativa no prueba
incompatibilidad de toda resolución. Debug RED 2 PASS/
5 FAIL, GREEN 7/7; QA selección 22/22 separada.
No acredita reproducción HEVC ni capacidad 4K física.

49eb5e2a registra controles en CI local; entrada 7/7 PASS.
Integración local 9597c6a4, siguiente versión candidata:
campaña exacta integral, construcción y CI hospedada
pendientes. Estados/prioridades canónicas preservadas.
RTM VISTA PREVIA; LAB-0043 FAIL físico reportado intacto,
sin aceptación ni publicación de material privado.

Regresión de orden de variantes: corte 2.0.88
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01, VID-01/05 y RES-02: candidato 2.0.88, fuente
0b4cfb18, pública local y doble construcción PASS;
Roku integral FAIL en run_vod_variant_height
(other-codec-green): la recuperación prioriza UHD HEVC
indeterminada frente a HD confirmada. Disposición:
no recomendado para prueba física, FAIL original y
artefactos preservados; no se concede admisión.

cb0fbe42/7563c028, candidato local independiente,
corrigen recuperación para preferir compatibilidad
confirmada; conservan primera indeterminada elegible
si no existe confirmada en sufijo, orden por clase,
cursor monótono y caso mixto original. RED 28 PASS/
6 FAIL, GREEN 34/34. QA independiente 33/33, 29/29 y
17/17 separados; invariantes productivas verificadas.
No acredita reproducción nativa física ni incapacidad
HEVC, ni reemplaza el FAIL de 0b4cfb18.

H34, CAT-01/03, UX-01 y QUAL-01: 17493f3f distingue
etapas locales contexto, preparación de propietario,
observadores e inicio; QA95/95. Contrato y reintento
sin modificación, mensajes saneados. No se demuestra
causa del FAIL físico de catálogo de LAB-0043, que
continúa P0; no se atribuye al selector multimedia.

LAB-0046 2.0.89 en preparación, sin resultado integral,
construcción ni admisión acreditadas. RTM VISTA PREVIA,
aceptación no otorgada; físico y promoción del sucesor
NOT_RUN. Evidencia y criterios históricos preservados.

Recepción local LAB-0046 y residual de arte autorizado
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01, VID-01/05 y RES-02: LAB-0046, 2.0.89, corte
``c83e5558b17f9753ff43041894907a71bf39fd97``, construcción
privada y repetición byte-idéntica PASS, ZIP SHA-256
``8719bfb5f9265dd852e37fd4c9a9e984961ed95b785b571b55c657678ef07a32``.
Pública local PASS, 252 fases Roku dirigidas PASS,
replay histórico 362/362 separado. El FAIL de 2.0.88
0b4cfb18 sigue preservado; no recomendado para prueba
física. No transferir evidencias entre revisiones.

H04/H05/H09/H26/H34, CAT-01/03, UX-01: disponibilidad
VOD física LAB-0043 sigue FAIL reportado, P0 abierto.
La campaña local no acredita recuperación en proveedor
real. CI hospedada de LAB-0046 NOT_RUN; escritura Git
autenticada no verificada. Instalación y cualificación
física NOT_RUN, admisión NOT_GRANTED, sin promoción.

H30, CAT-01/02, UX-03 y SEC-01: referencias de arte
firmadas pendientes de verificación por Catalog/Library/
Security con QA independiente; identidad y vigencia,
fallback seguro, privacidad de persistencia y salida
pública, sin trasladar referencias retiradas o ajenas.
No declarar implementación nueva ni resultado PASS
hasta recibir evidencia del corte siguiente.

RTM VISTA PREVIA, H01–H38, 27 etiquetas y 19 claves
conservadas. No generar nuevo libro ni modificar
artefactos históricos.

Recuperación acotada de arte Live y revalidación de Historial
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

H23/H30/H33, CAT-01/02, SEC-01 y SET-02: ac20a255
rehidrata arte Live durante la vista exclusivamente desde
evidencia de caché de categoría pública vigente, con
solicitudes opcionales limitadas, identidad/contexto
comprobados y expiración. No persiste firma ni referencia
visual privada, ni altera el registro duradero.

a484a1d9 revalida filas de Historial al volver de Ajustes,
conserva vista sin cambios y separa arte transitorio
de snapshot persistido. 78690960 reinicia hidratación
sólo al retorno del overlay vigente y rechaza contexto
retirado. Controles dirigidos 27/27, 17/17 y 34/34 PASS
separados; 06fe42b4 mantiene la revalidación en el carril
CI Roku local. No acredita arranque frío, conteo o
persistencia física ni recuperación de arte sin caché
Live elegible.

H30 abierto, sin atribuir causa física a discrepancia
de LAB-0043. LAB-0047 2.0.90 en preparación, construcción
y campaña integral exacta no acreditadas. P0 disponibilidad
VOD físico abierto; LAB-0046 inmutable. RTM VISTA PREVIA,
admisión y aceptación no otorgadas. No publicar
localizadores ni material privado.

H30: hidratación acotada después de Back explícito
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

abcca466 (H30, CAT-01/02, SEC-01 y UX-05) rehidrata
arte temporal al consumir Back de ficha o Live hacia
el mismo Historial dueño; identidad/contexto/caché
pública vigentes, sin persistir firma ni sustituir
snapshot. No cubre cierre por menú, terminación
automática ni caché fría. Límite 512 por respuesta,
más de 512 no se hidrata; el listado físico de 1034
canales no demuestra tamaño de una columna/respuesta.

QA dirigida independiente 38/38 PASS; 06fe42b4/d0aa7fcf
incorporan recuperación de overlay y return-green al
carril Roku existente. No acredita retorno visual físico
ni arranque frío. H30 permanece abierto; LAB-0047 2.0.90
sin construcción aún. LAB-0046 2.0.89 c83e5558 inmutable,
FAIL 2.0.88 0b4cfb18 preservado. RTM VISTA PREVIA;
P0 disponibilidad VOD físico LAB-0043 abierto,
admisión/aceptación no otorgadas.

Confirmación física de context_changed en LAB-0046
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dirección reporta FAIL físico LAB-0046, 2.0.89,
c83e5558, Roku 3940MX/OS 16.0.4 build 853, en
Películas, Series, Infantil y Anime. Texto observado:
«Catálogo: La solicitud ya no corresponde a esta vista.
Vuelve a intentarlo.» La fuente lo asocia a
context_changed; no acredita la causa de esa condición.
El PASS local exacto de LAB-0046 y recibo previo
NOT_RUN se conservan; no modificarlos retroactivamente.

H04/H05/H09/H26/H34, CAT-01/03, UX-01, QUAL-01:
P0 disponibilidad sigue abierto. En genealogía
0040/0043/0046, 0446e786 introdujo CatalogScreen/
VodPageRequestOwnerAdapter. Hipótesis a caracterizar,
no causa adjudicada: identidad/ticket/generación,
contexto técnico, observadores y propiedad al recibir
respuesta. Catalog/Library/Portal/Network/Architecture
con QA independiente: localizar comparación y etapa
mediante RED/GREEN, negativos de retiro/cambio de
ámbito y ticket incorrecto, parcial/error/reintento,
Live control diferencial. DoD técnico campaña exacta
y cierre funcional cuatro categorías en Roku,
sin degradar Live ni el aislamiento de datos.

H23/H33/H30 no reciben nueva aceptación: conteos,
arte, reinicio y recuperación siguen abiertos.
Los criterios VID/AUD/SUB y menú H12–H18 no se
adjudican por el fallo de acceso al catálogo.
LAB-0047 2.0.90 en preparación sin construcción
acreditada; LAB-0046 inmutable y FAIL 2.0.88
preservado. No atribuir aceptación a CI local.
RTM VISTA PREVIA, H01–H38, 27 etiquetas y 19 claves
conservadas, sin material privado ni nueva promoción.

Identidad coherente y propietario local de catálogo
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

H04/H05/H09/H26/H34, CAT-01/03, UX-01, QUAL-01 y
SEC-01: 19944c17/4888c263 conservan ticket de Home
ligado a nodo/generación, capturan scope/contexto/
clave de caché coherentes una vez, mantienen fórmula
persistida y rechazan divergencia. Retiro y reentrada
Load preservan sucesor; diagnóstico categórico sin
reintento automático ni relajación de aislamiento.

La transición scope/clave inválidos a válidos reproduce
diferencia 0040 vs 0043/0046 en escenario local; una
renovación normal retira el dueño, de modo que la
causa física de context_changed permanece no acreditada.
c9e82f47 comprueba transferencia y callbacks mediante
llamadas SceneGraph simuladas y transporte diferido:
115/115 wire, identidad 36/36, vecinos 95/95, 47/47
y 57/57 separados. f5a25c51 incorpora controles al
carril CI Roku existente. No acredita ejecución física.

LAB-0047 2.0.90 en preparación, construcción y campaña
integral exacta pendientes. P0 disponibilidad física
continúa abierto; H23/H30 y menú independientes sin
nueva adjudicación. RTM VISTA PREVIA y aceptación no
otorgada; preservar LAB-0046 y fallas históricas.

Recepción local LAB-0047
~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01: LAB-0047, 2.0.90, corte
``c31db86e7c2d9353804c2957927662a89e783290``, doble
construcción privada PASS, SHA-256 ZIP
``fc3eb9099ed5afa2e47bc76a6d65100f2511f6cf364b6389b3e73b74fafbba0d``;
pública local PASS y 257 fases Roku dirigidas PASS;
replay histórico 362/362 separado. CI hospedada
NOT_RUN, transporte Git UNVERIFIED, físico NOT_RUN.
Admisión NOT_GRANTED, sin promoción.

H04/H05/H09/H26/H34, CAT-01/03, UX-01: corrección
coherencia identidad y diagnóstico mitigadores, causa
física no acreditada. P0 disponibilidad VOD sigue
abierto; LAB-0046 2.0.89 FAIL físico y candidato
2.0.88 FAIL integral preservados. Cierre requiere
repetición física del corte corregido.

H23/H30/H33: conservar límites de Historial/arte
Live transitorio: contexto y caché pública vigentes,
Back dueño, máximo512 por respuesta; no acreditar
arranque frío ni conteos/persistencia/arte físico.
H15/H18 menú: candidatos independientes 15bd/468,
QA parcial, sin integración ni aceptación verificadas.

RTM VISTA PREVIA; 27 etiquetas, 19 claves y H01–H38
intactos, sin nuevo libro ni cambio de evidencias
históricas. Ninguna aceptación física se deriva
de la verificación local.

Menú: propietario de reproducción y Live directo
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

H15/H18, UX-02/05, LIVE-01 y SEC-01: 15bd1d8d liga
menuAction a generación vigente; 468e1c7f captura
época de selección antes del cambio de fuente y
resuelve Favoritos sobre canal verificado, no cursor
grid. cbb5b787 cubre Live directo desde Historial o
Búsqueda sin fila grid, descriptor y categoría
comprobados, ámbito/generación y control parental
intactos, sin mutar otra identidad o descriptor.

QA independiente RED 28 PASS/2 FAIL en 468e1c7f,
GREEN 30/30 y writer 6/6 PASS separados, negativos de
identidad contradictoria, dueño no directo y fila
restringida. 39465cb7 incorpora el control de propiedad
al carril Roku; intercalación artificial de menú
sigue residual no acreditado. No implica persistencia
o navegación física verificadas.

LAB-0048 2.0.91, 29b03f68 candidato local en preparación
sin construcción ni campaña integral acreditadas.
P0 disponibilidad LAB-0046 FAIL físico preservado;
LAB-0047 2.0.90 cualificación física pendiente.
RTM VISTA PREVIA; aceptación no otorgada.

Recepción técnica local LAB-0048
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01: LAB-0048 2.0.91, fuente
``7cc20866a270daa4b0a836d65f3e3b780dc11582``.
Dos construcciones byte-idénticas, CRC, inventario,
fsck y Git Gate PASS; ZIP SHA-256
``23a43a7fb9d1efcfdf5ff3d794729e02a73a2024b2c14d2e043158ba534cdafb``.
Pública local PASS, 258 fases Roku dirigidas PASS y
replay histórico 362/362 separado. H15/H18: control
menú 40/40 y revisión independiente 42/42 PASS,
poblaciones distintas; físico no acreditado.

H04/H05/H09/H26/H34, CAT-01/03, UX-01: P0 disponibilidad
VOD de LAB-0046 abierto hasta repetir el recorrido
físico en 2.0.90/91; los controles de identidad y
diagnóstico no acreditan causa física única. No se
modifica el FAIL original ni se traslada evidencia
a otro corte. H23/H30 conservan sus limitaciones.

CI hospedada/publicación no acreditadas; admisión
NOT_GRANTED, instalación, cualificación física y
promoción NOT_RUN. RTM VISTA PREVIA, 27 etiquetas,
19 claves, H01–H38 y ancestro histórico conservados.
Aceptación no otorgada, sin modificar artefactos.

LAB-0047: FAIL físico y brecha de identidad de vista
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dirección reporta FAIL físico de disponibilidad en
cinco vistas VOD de LAB-0047 2.0.90, c31db86e,
con sufijo diagnóstico «(vista)». En la fuente
del corte corresponde a reason identity:
CurrentVodPageIdentity devuelve invalid antes
de comparar campos del ticket. Esto localiza la
frontera, no la guardia causal. LAB-0040 había
funcionado físicamente en Series/fichas/episodios;
LAB-0048 no probado físicamente al registrar.

H04/H05/H09/H26/H34, CAT-01/03, UX-01 y QUAL-01:
P0 sigue abierto. La QA local previa con identidad
sintética y fuentes representativas simuladas no
modeló esa condición física de identidad actual
inválida. Catalog/Library/Portal y QA deben ejercitar
la formación de identidad, cada guardia (página,
NAV/categoría/índices, modo, shelf, contexto/tag),
respuesta y retiro; identificar condición concreta
por RED/GREEN y diagnósticos saneados sin relajar
aislamiento. Cierre técnico por campaña exacta;
funcional por repetición física de vistas y control
Live. No afirmar causa raíz ni invalidar PASS
locales anteriores.

LAB-0047 PASS público/build/257 fases y replay362
separados se conservan junto con el nuevo FAIL
físico. LAB-0046 FAIL y 2.0.88 FAIL integral intactos.
LAB-0048 2.0.91 físico NOT_RUN al registrar.
RTM VISTA PREVIA; sin alterar ancestro, H01–H38,
27 etiquetas, 19 claves o aceptación no otorgada.

Diagnóstico prioritario desde 699153ff
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

H04/H05/H09/H26/H34, CAT-01/03, UX-01, QUAL-01,
SEC-01: rama publicada fix/player-menu-ownership
699153ff, base8c09002d, develop intacto, 263 commits
preservados. Carril diagnóstico derivado sólo de
699, no de correcciones funcionales no cualificadas.

Matriz histórica: 0940a60d LAB-0040 Series/fichas/
episodios físicos funcionales; 0446e786 introduce
propietario CatalogScreen/adapter; de1457dc LAB-0043
FAIL cuatro VOD y Live lista canales; 699153ff
LAB-0049 FAIL tres vistas, «tipo de página». Cambios
genealógicos correlacionados, no causa demostrada.
LAB-0050/0051 HOLD/no entregar; 0046/0047 FAIL
físicos y 2.0.88 FAIL integral conservados.

Diferencial local 40 ejecuciones: contexto estable
READY 20/20; llegada de scope READY 5/5 en 0940 y
ERROR 15/15 en 0446/de1457/699. Tipo/valor se conservan
en las fronteras observadas; diferencia scope/cacheKey
sintética no adjudica causa física de tipo de página.

Control local 699: original50/50, 1167 registros
diagnósticos, página1 tipo Integer y caso adicional
página2; mutaciones LongInteger, roLongInteger y
ausencia de campo reproducen rechazo, 54 ampliados
PASS. No inferir tipo físico efectivo a partir de
mutaciones. QA/Architecture/Security e Ingeniería
instrumentarán formación, traslado y comprobación
del ticket con tipo/estado de valor y propiedad
no sensibles, traza física mínima y control Live.
Sin divulgar payload, secretos o datos de proveedor.
Identificar primera frontera divergente antes de
atribuir causa; no aceptar cambio funcional por
evidencia meramente sintética. P0 abierto, RTM
VISTA PREVIA, aceptación no otorgada.

Corte de diagnóstico de frontera de página 2.0.95
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

H04/H05/H09/H26/H34, CAT-01/03, UX-01, QUAL-01 y
SEC-01: corte 51a3e640, base publicada 699153ff,
sonda 1f79960d/c2e19292/93ac52b9 de tipo/valor acotado
en fronteras de página. Línea compacta Diag, campos
y etapas fijas, sin contenido de proveedor ni
cambio de admisión. Instrumentación diagnóstica,
no corrección acreditada del P0. Pública local y
doble construcción privada PASS, 2.0.95 SHA-256
``1a89d69aaf402d5bbb1703d7d8bbbf052a5cf5305a31236613ef144ebae0b8a9``;
campaña Roku integral PASS rc0, 261 fases y replay
362/362 separado. Transporte Git timeout 35 s sin
referencia observada; publicación/CI hospedada e
instalación no acreditadas.

QA/Architecture deben transcribir línea Diag de
las vistas VOD afectadas en Roku, versión y etapa
de error, o registrar su ausencia, con Live control.
Comparar primera frontera divergente; no inferir
tipo/valor privado ni causa si falta evidencia.
No modificar guarda para aparentar disponibilidad.
Modos históricos no canónicos terminal green y
four-k-terminal: una aserción Live FAIL reproducida
también en 699153ff (timer startup/commit del canal).
Conservar FAIL y aserciones sin exclusión ni
debilitamiento; resultado integral por separado.

P0 físico abierto; LAB-0049 FAIL y LAB-0050/0051
HOLD/no entregar intactos. RTM VISTA PREVIA,
aceptación/admisión no otorgadas.

Representación roInteger observada en LAB-0052
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

H04/H05/H09/H26/H34, CAT-01/03, UX-01, QUAL-01 y
SEC-01: Dirección confirma LAB-0052 2.0.95,
51a3e640, ZIP SHA 1a89d69a…; registro adjunto
incongruente 2.0.92/sin Diag conservado como tal,
versión visible y verificación ZIP confirman
el corte diagnóstico. Diag j? = roInteger, valor
no medido. Rechazo Home tras materializar AA.
0446e786 introdujo guardia y CurrentVodPageIdentity
(padre0940a60d), no d05ff67c; éste agregó razón/
propiedad. No adjudicar el valor físico ni todas
las causas funcionales.

83b21400 admite Integer/roInt/roInteger con
desencapsulado y rango entero32 positivo para
página/columna/generación y no negativo para total;
propietario/generación/ámbito/contexto, totales
legacy y rechazo de otros tipos intactos. QA local
dirigida SceneGraph175, identidad103, caché50,
totales68, retiro13, ficha15, Portal50 PASS
separados; base reprodujo comparación Object/Integer
en doble wrapper. No acreditar reproducción física
ni resultado integral del sucesor antes de concluir.

P0 físico abierto: verificar arranque, cuatro
categorías, búsqueda, reproducción de película/
episodio con audio y video, avance/retroceso/
reanudación y controles de aislamiento/propiedad.
El arranque fue reportado OK; los demás recorridos
no están acreditados físicamente. RTM VISTA PREVIA,
sin aceptación, versión nueva ni modificación de
artefactos históricos.

Seguimiento físico de versión 2.0.96
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dirección reporta carga correcta de Películas y Series
en 2.0.96, fuente asociada 7fbaec1f. No acredita
identidad binaria instalada independiente ni cierre
integral P0. Se reportan además foco/abajo/opciones,
temporadas duplicadas/episodios no cargan, búsqueda
no carga e Historial sin portada.

H04/H05/H09/H26/H34 (CAT-01/03, UX-01, QUAL-01):
verificar todas las vistas y retornos, no extrapolar
Películas/Series OK a otros recorridos. H15/H18
(UX-02/05, controles VID): D-pad, opciones y foco
con dueño vigente. H20/H21/H28/H30 (CAT-01/02,
SER-01/02 y RES-01): identidad real, deduplicación,
admisión episódica, recuperación, retorno y foco.
H22/H29 (CAT-03/CAT-02 transversal, UX-03/05,
SEC-01): teclado, envío, respuesta y selección,
filtros y retorno sin exigir login. H23/H30/H33
(HOME-01, RES-01, SEC-01, SET-02): arte del mismo
título, alcance y conservación del registro; no
inferir pérdida por ausencia de portada.

Criterios/roles existentes, QA independiente y
RED/GREEN por revisión exacta; repetir físicamente
los casos después de corregir. No adjudicar causas o
PASS de trabajos aún en curso. RTM VISTA PREVIA,
H01–H38, 27 etiquetas y 19 claves conservadas;
P0 abierto y aceptación no otorgada.

Correcciones dirigidas posteriores a 2.0.96
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

H15/H18: 8722c1ae Down/Up mueve foco de Opciones
sin seek/pausa; horizontal y apertura/cierre conservados,
22/22 dirigidos PASS. H22/H29: 6879c0b1 permite
consulta nueva en acceso directo sin adoptar snapshot
sin scope, requisito persistente intacto;
SceneGraph6/6 y navegación35/35 separados.

H20/H21/H28/H30: af466240/a7a98b50 conservan directorios
contradictorios para solicitud explícita, rechazan
asignación numérica contradictoria y reproducción raíz
sin vínculo de directorio; aviso explícito y otras
temporadas válidas intactas. Identidad15/15, vecinos
172/172, tarjetas22/22 y detalle48/48 separados.

H23/H30/H33: cbcfebb8 valida identidad/tipo/padre/
scope externo antes de arte anidado y rechaza
controles ASCII de URI completa, conserva query
legítima; envelope40/40, VOD51/51 y cold41/41
separados. 7131aac9 incorpora controles al carril
Roku existente. No acreditar arte físico, persistencia
ni reproducción por controles dirigidos.

Campaña integral del sucesor pendiente; P0 físico
abierto, aceptación no otorgada, RTM VISTA PREVIA.
No atribuir cambios a bytes previos ni declarar
causa física única. Sin capturas o datos privados.

Buffering y cola de recuperación de arte
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

H15/H18: 11b8d763 permite Opciones durante buffering
con renderer instalado y foco dueño, sin seek/pausa
ni Back indebido; RED24 PASS/4 FAIL, GREEN29/29,
vecinos7/14/16 separados. Interacción física pendiente.

H23/H30/H33: 12db8307 drena ventana acotada de diez
filas, tarea única/plazo, revalidación por identidad
y sin repetir fallo en misma vista. RED0 PASS/3 FAIL,
GREEN3/3, envelope40/VOD51/cold41/return38 separados.
cbcfebb8 rechaza cinco contradicciones de sobre/URI;
18be1986 integra cola al carril CI Roku. No acredita
arte físico ni cierre de P0; RTM VISTA PREVIA.

Retención LAB-0054 y oráculo de orquestación
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01: LAB-0054 2.0.97 f324cad3, doble construcción
privada, HOLD/no entregado; pública integral FAIL
en tres pruebas test_roku_verify_entry debido a seis
entradas faltantes en RUNNERS. 297b661e incorpora
esos modos sin omitir ni debilitar aserciones de
orden/staging/fail-fast. 11/11 PASS dirigido.
Preservar FAIL original y bytes del corte retenido.

b0827358, 2.0.98 sucesor: campaña pública/Roku integral
exacta pendiente. Sin aceptación física ni cierre
P0, RTM VISTA PREVIA; no modificar históricos.

Retención LAB-0055 y extracción de búsqueda
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01 y CAT-03: 2.0.98 e6f4650f, construcción
privada, HOLD/no entregado; Roku integral FAIL
catalog-state-view por extracción incompleta de
HandleSearchTypeKey. 37530b60 usa manejador real y
consulta emitida en fixture, sin debilitar aserciones.
Control31/31 PASS, sufijo88/88 y prefijo previo PASS,
poblaciones separadas; no reemplazan FAIL original.

2.0.99 f7a90621 reserva sucesor; campañas completas
y cualificación física pendientes. P0 abierto,
RTM VISTA PREVIA, aceptación no otorgada. No se
modifican artefactos ni disposiciones históricas.

Distinción visual de identidades de temporada
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

H20/H21/H28, UX-02, CAT-01/02, SER-01/02: candidato
2.0.99 construido privado HOLD por etiquetas ambiguas.
c706ab7c numera opciones únicamente para IDs distintos
con número visible compartido, conserva orden/foco/ruta
y temporadas únicas. RED48 PASS/2 FAIL, GREEN51/51,
tarjetas22/22 separado. No acredita episodio físico
ni resolución de identidad contradictoria.

2.0.100, 9faf53d7, campaña integral/físico pendientes.
P0 abierto, RTM VISTA PREVIA, aceptación no otorgada;
conservar expedientes y estados históricos.

LAB-0057: construcción y verificación en curso
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01: LAB-0057 2.0.100, fuente
``f66f79df81e613d350c005310246c1ec41e6c3a4``, doble
construcción privada PASS, SHA-256 ZIP
``d349b79e3e41f86b3e31847847e487f119fd6a3e9a9f1f949ca331836d8166f5``;
replay histórico 362/362 PASS. Pública Node24 PASS,
perfil canónico Node22 y Roku integral exactos en
curso. No declarar equivalencia ni PASS integral.

H22/H29 búsqueda visible y scope persistente; H15/H18
foco y Opciones en buffering; H20/H21/H28/H30 dueño
de temporada, opciones visuales, 758426ba ordinal
intrínseco y baf0c7a2 identidad episódica roInteger;
H23/H30/H33 arte Historial con ventana acotada y
negativos de sobre contradictorio. Evidencias de
cada revisión separadas. Dirección reportó carga
Películas/Series en 2.0.96, otras incidencias
abiertas. P0 espera recorridos físicos del corte
nuevo, no atribuir causa ni aceptación por pruebas
locales.

RTM VISTA PREVIA, físico NOT_RUN, admisión
NOT_GRANTED, sin promoción. Preservar artefactos
retenidos 2.0.97–99 y FAIL históricos.

Resultado local final LAB-0057
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01: f66f79df 2.0.100, pública full Node22.16
PASS, Roku integral PASS 267 fases y replay362/362
separado, BSC separado. La ejecución exploratoria
cold-green tuvo timeout bajo carga paralela;
campaña canónica posterior PASS con el mismo
límite. Conservar ambos resultados; no relajar
oráculo ni imputar PASS integral al intento previo.

1fb96963 sólo documental, Gate/fsck/estructura y
cinco pruebas PASS; no modifica ZIP construido.
Físico NOT_RUN, no publicación Git acreditada,
P0 abierto y aceptación no otorgada; RTM VISTA PREVIA.

Recepción física 2.0.100: búsqueda y navegación
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dirección reporta LAB-0057 2.0.100, f66f79df,
búsqueda sin resultados visibles (P0), Historial
sin portada, siguiente abre ficha en lugar de
reproducción, menú flotante y toggle Contraer/Ampliar.
No deducir causa única ni aceptación; conservar
PASS locales previos y reporte 2.0.96 de carga parcial.

H22/H29, CAT-03/CAT-02 y SEC-01: 3c1708fe código
Portal roInteger sin coerción amplia (RED10P/6F,
GREEN16/16 y nativo16/16 separados), 652b1336
identidad de tarjeta visible y consulta/filtro,
77109b3b rechazo de sobre sin grupos preservando
filas anteriores (RED33P/10F GREEN43/43,
regresiones353/353 separadas). P0 físico abierto.

H21: 5a47bf2c revoca renderer previo antes de STOP,
protege carga y dueño sucesores; RED21P/4F GREEN25/25.
H23/H30/H33: f06444df valida identidad externa y
temporada, comprueba campos internos, mantiene arte
transitorio; QA owned-envelope8/8, retorno38/38,
restart14/14, overlay17/17 y owner18/18 separados.
UX-02/H15/H18: 3e9bc438 dock inferior con foco
rectangular y rail principal fijo sin toggle,
RED11P/7F GREEN18/18; Ajustes/ficha en integración
separada, no acreditar resultado físico.

bd0f5d29/07a240f4 CI Roku local, entrada11/11 PASS.
2.0.101 reservado en 93e6ed77; pruebas completas,
ZIP y físico pendientes. No atribuir cambios al
ZIP 2.0.100 ni sumar poblaciones. RTM VISTA PREVIA;
P0 abierto, sin aceptación ni promoción.

Retención LAB-0058 y verificación de banda de pistas
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01: LAB-0058 2.0.101, fuente 188afe8a, doble
build privado PASS, SHA
``5d693cae4f99e82927b2a66791612c8b029183a7cdcfd47129539ec159f6ac33``,
pública local PASS; Roku integral FAIL badge-green
por arnés de cuatro filas en banda de tres. HOLD/no
entregar. 0f8bacdb sólo arnés: Down desplaza ventana,
preserva negativos y no aplica pista, RED16P/1F
GREEN17/17. No sustituir FAIL original.

UX-02/05, SET-01 y CAT-01: rail Home visible en
Ajustes (2f35079b, 46/46), ficha VOD normal
(d794dba1, 9/9) con selección/retorno y retiro antes
de navegar; video nativo retenido conserva excepción
y coordenadas. 188afe8a control CI de ficha.
Referencias oficiales Roku de foco, Video y teclado
consultadas, no acreditar aspecto físico ni lectura
del documento privado de Dirección.

LAB-0059 2.0.102, 0c256076, campañas completas en
curso y construcción pendiente. P0 físico abierto,
RTM VISTA PREVIA y aceptación no otorgada; no
modificar artefactos ni fallas históricas.

Resultado técnico local LAB-0059
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

QUAL-01: LAB-0059 2.0.102, fuente
``0c256076afbcce6eb465dc07de24ad89ec018101``, doble
construcción privada PASS, SHA-256 ZIP
``d5f9224b5c03cd271f827abc793af4d3d27f78a05faf81c46aa7f46d63441464``.
Pública full Node22 PASS; Roku integral271 fases y
replay362/362 separado PASS; BSC/Gate/fsck PASS.
Físico NOT_RUN, aceptación/admisión NOT_GRANTED,
sin publicación Git acreditada por dry-run no
autenticado. P0 físico abierto, RTM VISTA PREVIA;
preservar LAB-0058 HOLD y su FAIL original.

Trazabilidad del rediseño aprobado y verificación pendiente
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dirección aprueba implementar el alcance de las once imágenes de esta
ejecución; no concede cualificación física. Sobre e33ae65e se mantienen
las etiquetas y claves canónicas, prioridades y denominadores RTM. Las
imágenes y datos del proveedor no forman parte de este registro público.

* VID-01–04, RES-01/02 y UX-02/04/05 (H12–H14):
  4d7ebaee liga rebuffering al seek dueño sin prolongar plazo,
  18/18 dirigidos; 5a6a61c3 conserva último progreso confirmado al
  pausar/detener, 55/55. Verificar +/-15, llegada efectiva, avance,
  recuperación, pausa y reapertura físicos; no confirmar destino
  solicitado ni descartar error prematuro sólo por CI.
* AUD-01/02, SUB-02 y H15/H18: 38beda34 confirma identidad numérica
  compatible de pista, 17/17; 012af94c/d44833c4 superficie de controles
  y delegación a menú dueño. Distinguir pista solicitada, efectiva
  y audible, subtítulos visibles, calidad y foco.
* SER-01/02, VID-05, RES-01 (H21): a17b6588/9fee146f tarjetas con
  progreso confirmado, Visto por finalización registrada y barra
  por duración válida, 5/5. Verificar identidad, temporada, episodio,
  anterior/siguiente y reapertura.
* CAT-01, UX-04/05, RES-01: 17dcd90f panorama propio y degradado,
  indicador de película, diálogo Continuar/Reiniciar existente y
  mini sin alteración de apertura, 7/7. Recomendaciones pendientes
  de contrato real; verificar geometría física y continuidad.
* SET-01/02, UX-02/05: 11264928 ordena categorías y acciones
  efectivas, 52/52. Comprobar preferencias, foco, diagnóstico y retorno.
* CAT-02/03, SEC-01 y UX-02 (H22/H29): 46520ba1/75da4967 estados
  y controles de búsqueda, 13/13. P0 abierta: resultados reales,
  consulta, filtro, cancelación, contexto y selección físicos.
* HOME-01, LIVE-01, RES-01, SEC-01 y SET-02 (H23/H30/H33):
  Inicio/Historial siguen en alcance integral; no se acredita nueva
  composición completa ni portada física por cambios de tarjeta o ficha.
  Sólo información real con ámbito técnico válido.

Poblaciones independientes. cf94ab72 incorpora cuatro controles al
carril local, no acredita CI hospedada ni el resultado integral de otro
corte. LAB-0059 inmutable, FAIL histórico LAB-0058 conservado. P0 físico
abierto, RTM VISTA PREVIA, aceptación no otorgada.
Responsables, controles y procedencia:
:doc:`../project-management/execution-register`.

Nueva observación física LAB-0059 / 2.0.102
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dirección reporta buscar sin funcionar y ausencia de Agregar a
Favoritos en fichas de película/serie; portada de serie repetida y
controles antiguos. Catálogo y canales favoritos visibles. Se conserva
P0 CAT-02/03 abierto, sin aceptación física global. CAT-01, HOME-01,
RES-01 y SEC-01: exigir acción visible Agregar/Quitar en las fichas,
persistencia por ámbito, restauración y restricciones; comprobar que
no sólo se modifica un indicador. SER-01/02 y VID-05: comprobar imagen
del capítulo y control efectivo en siguiente corte. No atribuir estas
observaciones a cambios posteriores ni alterar el laboratorio.

Continuidad UX/UI posterior a LAB-0061
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

La observación de Dirección sobre 2.0.104 mantiene CAT-02/03 como P0:
la pantalla visible y el teclado no acreditan resultados efectivos.
Se conserva el texto original de consulta y se permite un solo intento
normalizado cuando ambos grupos válidos están vacíos. Errores,
resultados parciales, restricciones y propietarios retirados no
autorizan ese intento. La búsqueda real y la apertura de fichas
requieren comprobación con el proveedor y el Roku físico.

* VID-05, SER-01/02 y RES-01: la continuación automática no solicita
  confirmación; el control manual usa la ruta de reproducción del
  episodio. Se conservan identidad, ámbito y cancelación al cambiar
  de temporada. La acción de continuar en serie sólo usa episodios
  identificados en temporadas ya admitidas.
* CAT-01, UX-02/04/05 y HOME-01: ficha de película con información y
  acciones a la izquierda y arte o video retenido a la derecha;
  estrella sin texto permanente. Episodios sin miniatura propia usan
  una tarjeta compacta. El inicio proyecta progreso y panorama sólo
  cuando existen datos válidos del título y ámbito.
* SET-01/02: categorías con iconos y filas separadas de nombre y valor
  actual; los controles conservan sus operaciones existentes.
* SEC-01, AUD-01/02 y SUB-02: preferencias de pistas identificadas
  sólo mediante datos confirmados y ámbito válido. No se conservan
  URLs ni identificadores temporales de pistas.

Los resultados dirigidos son técnicos, no aceptación visual o de
reproducción. Persisten la comprobación de audio audible, subtítulos
visibles, búsqueda, continuidad, foco, datos de temporada no cargados
y fuentes reales de arte y recomendaciones. No se incorporan
capturas privadas ni datos del proveedor. Mantener LAB-0061 y sus
resultados históricos sin cambios.

Adjudicación integral posterior a LAB-0062
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Esta matriz pertenece al registro de trazabilidad existente. La numeración
corresponde a los 15 apartados de la directiva de Dirección, no a nuevos
identificadores de requisitos. Las etiquetas canónicas conservan su alcance.
La base técnica es 23cbe27f; LAB62 designa la evidencia privada de
XPR-ROKU-LAB-0062, no una aceptación física. Las poblaciones de pruebas
se informan por separado. Los resultados posteriores se incorporarán por
OID y no sustituyen los FAIL históricos. Las rutas de componentes que
comienzan por components/ o source/ son relativas a xupertv-lib/src/.
Los ejecutores dirigidos están en build/roku-only/node/.

.. list-table:: Matriz de cumplimiento de la directiva integral
   :header-rows: 1
   :widths: 13 8 15 23 11 19 18 20 24

   * - Apartado / requisito
     - Prioridad
     - Responsable
     - Componente y archivos
     - Estado real
     - Pruebas ejecutadas
     - Evidencia
     - Brecha pendiente
     - Criterio de aceptación
   * - 1. Alcance y Modelo B
     - Transversal
     - Software Architect / coordinación
     - xupertv-app/; xupertv-lib/; build/roku/
     - PARTIALLY_IMPLEMENTED
     - bootstrap; BSC app/lib
     - LAB62: ZIP dual, 10+179 entradas; Gate PASS
     - Continuidad física y autonomía no acreditadas
     - Una distribución local, sin Bridge ni descarga obligatoria; conservar genealogía.
   * - 2. Búsqueda · CAT-02/03
     - P0
     - Roku Catalog/Search
     - HomeScreen/SearchCatalog.brs; SearchScreen/; PortalService/PortalApi.brs
     - PARTIALLY_IMPLEMENTED
     - run_search_scenegraph_journey green; run_search_result_owner; run_portal_scene_recovery
     - e161d55a: recorrido 36/36; vecinos 213/213 por separado; RED de sobre y sucesor tardío
     - Acceso real al proveedor, búsquedas parciales/acentos y selección en Roku pendientes
     - Texto→solicitud autorizada→respuesta→tarjetas→ficha; filtros, error, vacío, cancelación y retorno correctos.
   * - 3. Reproductor · VID-01–04 / UX-02
     - P0
     - Roku Media
     - components/VideoPlayer/; PlaybackTransportControls.brs; VodControlFocus.brs
     - PARTIALLY_IMPLEMENTED
     - run_playback_status_projection percentage-green; run_vod_seek_intent; run_vod_watchdog
     - fc79177b: porcentaje 30/30; 218 vecinos separados; seek-origen 24/24 en revisión
     - Sólo porcentaje de fase informado por Video, no tramo temporal de búfer; medición física pendiente
     - Controles sobre video, ±15 o intervalo elegido, posición sólo confirmada; pausa conservada y sin error terminal prematuro.
   * - 4. Progreso · RES-01/02
     - P0
     - Roku Media / Audio
     - WatchPersistence/WatchProgressStore.brs; VideoPlayer/vod/VodWatchProgress.brs; HomeScreen/HomeContinueWatching.brs
     - PARTIALLY_IMPLEMENTED
     - run_vod_watch_tracks green; run_watch_progress_storage green; run_vod_resume_choice
     - 28001616: 35/35; ca1dc49a: 29/29; pruebas independientes de propietarios
     - Reapertura en dispositivo y posición efectiva pendientes; no usar posición solicitada como avance
     - Guardar avance observado con cadencia y al salir/pausar; ofrecer continuar o reiniciar con identidad y ámbito válidos.
   * - 5. Siguiente episodio · VID-05 / SER-02
     - P0
     - Roku Media
     - HomeScreen/HomeScreen.brs; source/VodNextEpisodePreference.brs; VideoPlayer/vod/
     - PARTIALLY_IMPLEMENTED
     - run_vod_episode_navigation auto-immediate; run_vod_menu_readiness episode-transition
     - LAB62: 33/33 automático y 25/25 transición simulada
     - Frontera física, cancelación y último episodio por verificar
     - Reproducción automática por defecto sin confirmación; botón siguiente inicia episodio válido; cancelar y retirar no duplican sesión.
   * - 6. Ficha película · CAT-01 / UX-04
     - P1/P0 continuidad
     - UX/UI / Software Architect
     - HomeScreen/HomeScreen.brs; VodDetailLayout.brs; source/VodMetadataPresentation.brs
     - PARTIALLY_IMPLEMENTED
     - run_vod_detail_title cinematic-movie; run_vod_detail_title detail-favorites
     - 8a8f4392: cine 26/26; 0c45e952: foco de favorito 16/16
     - Fila por género sólo con catálogo vigente; comprobar composición y navegación en Roku
     - Información izquierda, arte/video derecho, título y metadatos reales, sinopsis, acciones y retorno coherentes.
   * - 7. Serie y episodios · SER-01/02
     - P0
     - UX/UI / Catalog
     - HomeScreen/HomeScreen.brs; VodDetailLayout.brs; source/VodSeasonPresentation.brs
     - PARTIALLY_IMPLEMENTED
     - run_vod_detail_title series-resume; episode-compact; technical-season-labels
     - 0c45e952: foco/reanudación 6/6; 8a8f4392: tarjetas 22/22
     - Comprobar foco, temporadas y arte realmente disponibles en Roku
     - Temporadas horizontales; tarjetas sólo con arte propio o filas compactas; progreso/duración reales y selección correcta.
   * - 8. Audio y subtítulos · AUD-01/02 / SUB-01/02
     - P0
     - Audio/Subtitle
     - VideoPlayer/audio/; VideoPlayer/subtitles/; WatchProgressStore.brs
     - PARTIALLY_IMPLEMENTED
     - run_vod_watch_tracks green; run_subtitle_selection; run_subtitle_lifecycle
     - 28001616: 35/35 y 178 vecinos; SRT restaura sólo idioma inequívoco con licencia vigente
     - Audibilidad, visibilidad y sincronía físicas pendientes; no guardar URL ni cambiar CC del sistema
     - Sólo pistas disponibles y selección confirmada; no guardar URL; restituir preferencia únicamente si es inequívoca y autorizada.
   * - 9. Favoritos · SEC-01 / CAT-01
     - P1
     - UX/UI / Library
     - HomeScreen/VodFavorites.brs; HomeScreen/HomeScreen.brs; source/WatchPersistence/
     - PARTIALLY_IMPLEMENTED
     - run_vod_favorites green; run_vod_detail_title detail-favorites
     - 0c45e952: foco 16/16; 28/28 en ciclo live_catalog_layout tras liberar el marco
     - Persistencia y estrella sin texto permanente se deben confirmar con mando físico
     - Estrella vacía/llena sin texto permanente; OK guarda o retira con ámbito y restricciones; mando accesible.
   * - 10. Inicio · HOME-01
     - P1
     - UX/UI / Catalog
     - HomeScreen/HomeOverview.brs; HomeScreen/HomeContinueWatching.brs
     - PARTIALLY_IMPLEMENTED
     - run_vod_favorites overview-green; overview-focus; overview-single
     - 4e3c15c7: 49/49; panorama 368×207 y acción real con retorno; vecinos separados
     - Hero desplazado editorial; sin fuente de recomendaciones por título. Escala física pendiente
     - Destacado real, continuar horizontal con progreso, filas no vacías reales y foco restaurable; no inventar recomendaciones.
   * - 11. Ajustes · SET-01/02
     - P1
     - UX/UI / Roku
     - components/SettingsScreen/; source/VisualTheme.brs
     - PARTIALLY_IMPLEMENTED
     - run_settings_visual green; run_settings_sidebar green
     - LAB62: 10/10 visual; navegación por modo independiente
     - Valores, foco, legibilidad y operaciones en Roku pendientes
     - Categorías con iconos, valor actual y acción real; persistencia, diagnóstico y confirmaciones independientes.
   * - 12. Sistema visual · UX-01–05
     - P1/P0 navegación
     - UX/UI / Architecture
     - source/VisualTheme.brs; components/FocusFrame/; build/roku/branding/icons/
     - PARTIALLY_IMPLEMENTED
     - run_vod_detail_title cinematic-movie; run_vod_favorites overview-green; run_live_catalog_layout green
     - 8a8f4392: cargas centradas 26/26; fa6ad7ae: liberación de foco 28/28
     - Comparación de píxeles, mando y escalado HD/FHD sólo en dispositivo
     - Componentes reutilizables, azul aprobado, foco visible, iconos originales y navegación con mando.
   * - 13. Referencias técnicas
     - Transversal
     - Architecture / Documentation
     - Referencias Roku indicadas por Dirección; doc/architecture/television-design-system.rst
     - BLOCKED
     - Se leyó la directiva pegada; no se pudieron leer las fuentes .sources.md
     - HTTP 403 al contenido de referencia; revisión de código propio y documentación SDK, no de ejemplos completos
     - Adjuntar fuentes de ejemplos y LoadingIndicator.brs.txt/.xml.txt para contrastar su implementación
     - Contrastar ejemplos individuales y registrar procedencia, versión y aplicabilidad sin copiar recursos ni declarar revisión no realizada.
   * - 14. Criterios físicos
     - P0
     - Quality Engineering / Dirección
     - doc/requirements/traceability.rst; build/ci/roku_verify.sh
     - PHYSICAL_QUALIFICATION_PENDING
     - Pruebas dirigidas independientes; CI y construcción se registran en recibo del corte
     - QA sobre 3d0ac156: ocho fases dirigidas PASS; no sustituye el dispositivo
     - Búsqueda, reproducción, audio, subtítulos, episodios, retorno y foco físicos NOT_RUN
     - Repetir búsqueda, video/audio, seek, reanudación, episodios, subtítulos, favoritos, Live, foco y privacidad en dispositivo identificado.
   * - 15. Continuidad y entrega
     - Transversal
     - Project Manager / DevOps / Documentation
     - doc/project-management/execution-register.rst; planning/backlog/modular-refinement.json; build/ci/
     - IN_PROGRESS
     - Git Gate G01/G02; fsck; CI pública, Roku y construcción del corte exacto
     - Commits de trabajo preservados; resultados finales por corte en recibo privado
     - Publicación Git, CI hospedada, instalación y aceptación se verifican por separado
     - Entregar código y evidencias con genealogía íntegra, matriz actualizada y ZIP sólo tras controles aplicables; no promover ramas protegidas.

Procedencia del incremento posterior
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

* Búsqueda (e161d55a): desenvuelve roString en el sobre cifrado;
  un callback conserva generación, ámbito y consulta antes de procesar y
  rechaza sucesores incluso si ya terminaron. Se reprodujo el reemplazo
  obsoleto con fuentes productivas y transporte simulado. La traza
  XPR_SEARCH_TRACE sólo registra etapas, estados y conteos; no consultas,
  identificadores, URLs ni credenciales. Esto no acredita la causa del
  dispositivo ni acceso real al proveedor.
* Reproductor (fc79177b): porcentaje únicamente del campo nativo y del
  propietario/epoch vigente; no es un rango temporal descargado. Se conserva
  el control de posicionamiento confirmado y el ciclo de sesión.
* Persistencia y pistas (ca1dc49a, 28001616): revalidar ámbito después de
  leer; restaurar SRT externo sólo por idioma inequívoco de licencia nueva,
  tras avance confirmado y respetando CC del sistema y selección manual.
* UX (0c45e952, 8a8f4392, 8623c6c7, 4e3c15c7, fa6ad7ae): foco visible
  después de retirar acciones, indicador centrado y destacado panorámico
  con acción VOD real y retorno. No se inventan imágenes ni recomendaciones.
* Revisión independiente: 3d0ac156, ocho fases dirigidas PASS; la limpieza
  posterior del marco se verifica separadamente. La matriz visual compara
  composición de código con descripciones autorizadas; no acredita una
  comparación física de píxeles. Los cortes, poblaciones y resultados
  completos de construcción se consignan en el recibo privado.

Comparación visual individual de la directiva
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

La comparación describe composición y contratos observables en código,
no equivalencia de píxeles ni cualificación física. Las referencias son las
diez vistas descritas por Dirección; no se incluyen capturas ni se
realiza una comparación física de píxeles.

.. list-table:: Diferencias por pantalla después de LAB-0062
   :header-rows: 1
   :widths: 15 23 23 28 22

   * - Pantalla
     - Resultado esperado
     - Base implementada
     - Brecha por comprobar o corregir
     - Control de referencia
   * - Inicio
     - Hero panorámico y acceso a Continuar viendo, colecciones reales
     - Destacado panorámico con acción VOD real; tarjetas y arte en caché verificada
     - Verificar proporción, retorno de foco y filas en Roku; no inventar relacionados.
     - run_vod_favorites overview-green; overview-focus; overview-single
   * - Ficha de película
     - Información/acciones izquierda, imagen o video 16:9 derecha, relacionados debajo
     - Distribución 832×468 derecha y acciones visibles
     - Relacionados por género sólo si hay catálogo vigente; comprobar apertura y retorno del video.
     - run_vod_detail_title cinematic-movie
   * - Ficha de serie
     - Información y continuar a la izquierda; panorama a la derecha
     - Ficha y acción para episodio inequívoco de temporada cargada
     - Validar composición y continuidad con temporada no cargada; no adivinar episodios.
     - run_vod_detail_title series-resume
   * - Selector de temporadas
     - Selector horizontal con foco y selección distintos
     - Selector horizontal existente con identidad de temporada
     - Verificar desplazamiento, temporadas repetidas y foco al regresar.
     - run_vod_detail_title episode-cards
   * - Tarjetas y filas de episodios
     - Tarjetas panorámicas propias o filas compactas sin imagen
     - Arte propio o fila compacta, progreso y Visto cuando constan
     - Validar duración, legibilidad y rechazo de arte heredado en Roku.
     - run_vod_detail_title episode-compact
   * - Reproductor integrado
     - Entrada, reproducción y retorno sin reiniciar la sesión
     - Retención nativa de sesión pausada; imagen cuando no hay sesión
     - No acredita reproducción dentro de ficha desde cero; comprobar z-order y retorno físicos.
     - run_vod_retained_detail green; run_vod_retained_pause green
   * - Controles superpuestos
     - Controles sobre video, tiempo, avance y búfer sólo si se mide
     - OSD y seek con propietario; no hay rango temporal de búfer VOD acreditado
     - Distinguir porcentaje de carga nativo y tramo de video; validar ±15 y foco físico.
     - run_vod_control_focus green; run_vod_seek_intent green
   * - Audio y subtítulos
     - Dos columnas, pistas disponibles, foco distinto de selección
     - Panel por pistas nativas/SRT y confirmación del estado
     - SRT externo no tiene ID estable de archivo; comprobar idioma inequívoco y restauración real.
     - run_vod_watch_tracks green; run_subtitle_selection green
   * - Reanudación
     - Título, posición/total, barra, continuar y reiniciar
     - Acciones directas y progreso confirmado cuando hay duración
     - Validar persistencia tras cerrar la aplicación, no usar seek solicitado como avance.
     - run_vod_resume_choice green; run_vod_watch_progress green
   * - Ajustes y transición automática
     - Ajustes en dos columnas; siguiente automático sin pregunta, cancelable
     - Valores separados y preferencia automática por defecto
     - Verificar mando, valores persistidos y cancelación de cambio de temporada en físico.
     - run_settings_visual green; run_vod_episode_navigation auto-immediate

Seguimiento del siguiente incremento ejecutable
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Tras la base técnica 3d92a8fd se conservaron las evidencias anteriores.
Los cambios siguientes son locales y no acreditan proveedor ni Roku físico:

* CAT-02/03 (f50c3fe3): la consulta original no cambia. Sólo cuando ambos
  grupos confirman vacío se prueba una vez la variante sin acentos,
  incluidas vocales con marcas combinantes; se conserva ñ. GREEN 38/38,
  vecinos de propiedad 59/59 y paginación parcial 55/55.
* VID-05 / SER-02 (ff03de83, 2263770a): una transición automática sin
  temporada verificable no deja el reproductor cargando; una respuesta
  retirada durante el análisis no cancela al sucesor. GREEN 140/140 para
  navegación, vecinos de reproducción 153/153 en la revisión independiente.
* AUD-01/02 y SUB-01/02 (4edffa05): normalizar el índice entero encapsulado
  de audio TS y SRT sin aceptar texto, flotantes ni booleanos. RED real en
  el intérprete de prueba; GREEN 55 y 215 controles vecinos separados.
* RES-01/02 y UX-02 (0e69c0d4): retener la sesión de ficha sólo si el
  contexto técnico, el contenido y el renderer corresponden al intento.
  La ausencia de identidad persistente no impide el acceso técnico directo
  válido. Home 22/22, Player 23/23; revisión integrada 281/281 controles
  dirigidos de retención y pistas.
* SEC-01 (a06b6770): revalidar la exclusión de sesión después de leer el
  registro. GREEN 21/21, reset 32/32; revisión separada 412/412 controles.
  No se demuestra una secuencia transitoria completa durante la lectura.
* La revisión documental registra la directiva de continuidad en
  :doc:`/project-management/governance`. La revisión de ejemplos Roku
  completos y la equivalencia visual física continúan pendientes.

Las comprobaciones anteriores no son una suma de cobertura ni aceptación
del producto. Búsqueda efectiva con proveedor, audio audible, subtítulos
visibles, continuidad física, mando y equivalencia visual requieren Roku
identificado. Los estados de LAB previos no cambian.

Resultado de control y corrección de la carga de ficha
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

LAB-0063 / 2.0.106, corte 3d92a8fd: pública PASS, pero Roku local
FAILED en tres aserciones de run_vod_detail_loading. El oráculo
esperaba caja de 48 px y texto lateral; el diseño autorizado utiliza
una banda centrada y texto inferior. Se conserva el FAIL completo.
No se construyó ZIP ni se concede aceptación. La versión 2.0.106 no se
reutiliza para contenido distinto.

En 3c9bcc95 se comprueba la geometría del renderizado productivo:
banda y texto centrados, separación, límites del lienzo, foco y ciclo
de vida. GREEN 19/19 y tres mutaciones detectadas, además de 64
controles vecinos separados. No se afirma equivalencia de píxeles.
8ce784a3 incorpora los modos de índice encapsulado al carril CI;
las pruebas existentes mantienen sus negativos.

Ajustes (dea1b268) usa una sola lectura efectiva para mostrar el formato
y confirmar el guardado; si otro escritor cambió el valor, no declara
guardado el destino anterior. RED 20/1, GREEN 21/21, vecinos separados.
La revisión física permanece PHYSICAL_QUALIFICATION_PENDING.

Evidencia del ciclo posterior
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

* Pistas (3b39e6a7 y 23ef9f58): vincular el propietario temporal al contexto
  técnico vigente. Se rechazan avisos y tareas SRT retirados, sin persistir
  ese contexto ni perder la preferencia de una nueva sesión autorizada.
  RED del segundo borde 42/3; GREEN 45/45 y 129 vecinos.
* Historial (c2c892a3): separar episodios con el mismo identificador sólo
  si sus padres son explícitos y distintos. La respuesta debe coincidir
  con el padre; si el proveedor no lo identifica, no asignar una portada
  ajena. GREEN 9/9 y 232 vecinos separados.
* Ajustes (bd6e714d): una confirmación consumida de un ámbito retirado
  no borra datos y comunica la cancelación sin revelar identidades.
* La revisión independiente y los controles de cada frente permanecen
  separados de la validación física. Estos cambios son posteriores al
  corte de LAB-0064 y no modifican su artefacto.

Acciones manuales ante cambio de contexto
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El cambio 2db8ac5d rechaza acciones manuales de audio y subtítulos VOD
cuando el renderer pertenece a un contexto técnico retirado. Se conservan
Live y el acceso directo sin ámbito local. RED 47/5, GREEN 52/52 y 200
controles vecinos separados. No acredita audibilidad ni visibilidad física.

Cualificación pendiente del candidato técnico anterior
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

LAB-0064 / 2.0.107 se construyó desde
7e465161cdb07223e896244096a57547519614dd. Dos construcciones privadas
del Modelo B y sus recibos fueron idénticos. SHA-256 del ZIP:
7b7630a94d9744a70a44f2914f1a5617c2282bd0aed775ff650d63bae172d859.

La verificación pública pasó; la campaña Roku local completó 315 fases
y el replay histórico separado 362/362. La revisión técnica no equivale
a cualificación física ni autorización de instalación o promoción.
Mantener PHYSICAL_QUALIFICATION_PENDING para la experiencia real.
El corte posterior no modifica el artefacto anterior.

Verificación técnica del corte intermedio
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

LAB-0065 / 2.0.108, corte 3efc94fbea42263d29e0ab485d855b650515dc99:
pública PASS, Roku local PASS (316 fases), replay 362/362 separado y
doble construcción privada idéntica. El SHA-256 del ZIP es
0d07b671f629401230dc0fadc4dd472f9a25a02e8c6741727140263c105d2477.
La cualificación física continúa pendiente; no se concede aceptación.

Retiro de ficha ante cambio de contexto
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

59f0c0c6 centraliza la propiedad técnica de la ficha retenida. El aviso
de estado 47a84dc8 también comprueba ese contexto antes de cerrar:
una ficha retirada no se vuelve a mostrar ni confirma progreso. Si el
contexto continúa vigente se conserva el retorno normal. GREEN 27/27 y
29/29 corresponden a recorridos distintos. La validación física queda
pendiente; no se modifica el candidato anterior.

Candidato técnico anterior y revisión del retiro
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

LAB-0066 / 2.0.109, corte 58e8743f06fcfe3f92bbda87d3ec140285cc0e5f:
pública PASS, 316 fases Roku locales y replay 362/362 separado.
Dos construcciones privadas y sus recibos coincidieron; SHA-256 del ZIP:
b257fdcb183d3c81079f7d22102602b101b47c8c8ecc05164bf9ca4f714d178b.
El rechazo inicial por directorio de custodia ausente no produjo artefacto;
se conservan los registros originales.

La revisión independiente del delta 47a84dc8 reprodujo el orden de avisos
de estado y pausa: RED 28/1, GREEN 29/29. Los 250 controles vecinos se
ejecutaron por separado. El corte 7748515d pasó cinco recorridos dirigidos;
no equivale a cualificación física del renderer ni del mando.

Películas relacionadas por género
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

La fila identifica explícitamente títulos del mismo género, no una
recomendación personalizada. Sólo usa películas públicas, visibles y
sin ambigüedad de la página de catálogo activa, con identidad y género
coincidentes con su caché verificada. Sin esos datos no muestra la fila.
No solicita portadas ni añade llamadas de red. El foco entra desde las
acciones de ficha; OK abre la ficha y Atrás restaura la selección.
La composición y el mando se deben verificar físicamente.

El modo related-movies verifica navegación, aislamiento, geometría y
tipos de metadatos. La revisión independiente comprueba además valores
estructurados malformados sin aceptar identidades ambiguas.

Verificación independiente de relacionados
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El modo de películas relacionadas usa identidades inequívocas de la
página activa y coincidencia de género declarado. Los índices locales
a la proyección se construyen una vez por colección, con límite de 128;
duplicados y metadatos estructurados se rechazan. No se conservan entre
contextos ni se introducen consultas nuevas.

La revisión independiente del corte 8ebed4b8 verificó tres variantes
de 14/14 con el límite original del arnés. Se conserva el timeout anterior
de 633fcfc3 y los negativos de identidad. El modo está registrado en el
carril CI; la prueba de mando, legibilidad y navegación física sigue
pendiente.
