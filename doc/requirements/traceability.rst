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

.. list-table:: Etiquetas del despacho y disposición por alcance
   :header-rows: 1
   :widths: 10 13 21 30 26

   * - Etiqueta / prioridad
     - Implementación al corte
     - Clave / especialidad
     - Evidencia y TO-BE
     - Evidencia integrada y alcance residual
   * - UX-01 / P0
     - parcial
     - startup-remote-config-boundary / App/Network
     - Bootstrap/error local; LAB0011 instalación y arranque parciales. Inicialización técnica y recuperación proveedor/red sin login propio, espera indefinida ni acceso no autorizado.
     - Bootstrap local, activación/propiedad y reintento Portal integrados (run_embedded_library_bootstrap, run_owned_cold_startup, run_portal_activation_owner, run_portal_retry_rearm). Falta recorrido enlazado de inicialización técnica, disponibilidad del proveedor/red perdida/restablecida, cancelación y estados claros de recuperación/error. LAB0011 arranque PASS parcial; físico posterior NOT_RUN. App/Portal/Network.
   * - UX-02 / P0
     - parcial
     - scenegraph-navigation-controls / SceneGraph/Quality
     - 2629b7a4, e42f6744 y 02a5762a: foco/Ajustes/geometría local. HD/FHD, textos largos, zona segura, D-pad y foco físico.
     - Foco, overlay, viewport y sidebar integrados; run_catalog_overlay_focus, run_spinner_viewport, run_vod_mini_viewport, run_settings_sidebar. Falta comparación visual transversal de todas las pantallas, tokens y texto largo; HD/FHD, salida 4K y mando físico NOT_RUN.
   * - UX-03 / P0
     - parcial
     - lab-vod-detail-poster-fallback / Catalog/SceneGraph
     - 1a5e03cc y 51bc8571: portada/sinopsis. Arte 16:9 o placeholder, metadatos válidos, sin autoplay.
     - Portada/sinopsis y apertura mini pausada cb55fed8 integradas. run_vod_detail_poster, run_vod_detail_title, run_vod_mini_viewport. Falta ficha cinematográfica inicial panorámica/placeholder, favorito película/serie, acciones contextuales sustentadas y composición completa; frame/z-order físico NOT_RUN.
   * - UX-04 / P0
     - parcial, mini retenido implementado
     - live-vod-attempt-state / Video/Architecture
     - Live embebido y arranque VOD existentes. Al regresar a ficha pausar una vez; misma sesión o recrear controladamente conservando minuto.
     - PR37–39: pausa confirmada, apertura retenida, restauración fullscreen antes de reanudar; viewport9/9, retained18/18 (5 mini). run_vod_return_origin y run_vod_retained_detail. Falta recorrido con cambio de pista/error/recreación y presión de recursos; frame, sonido y minuto físico NOT_RUN. No autoplay en ficha.
   * - UX-05 / P0
     - parcial
     - application-state-restoration / Catalog/Video
     - Guardas de intento, foco y progreso locales. Guardar/liberar dueño, sin audio oculto; restaurar origen/consulta/temporada.
     - Revocación reproducción69/69, catálogo/búsqueda13/13 y foco VOD ID único24/24 integrados. Falta retornar consulta/filtros/foco/scroll completo en todas las vistas, cancelación/límite y guardado/liberación al salir; físico NOT_RUN.
   * - VID-01 / P0
     - implementado localmente
     - playback-track-controls / Video
     - LAB0011 fallo reportado; dc3a9047 usa transporte existente. Play/Pause directo una operación sin menú, con OSD oculto o visible.
     - Transporte directo y foco integrados: dc3a9047, run_vod_control_focus, run_player_options y run_video_position_owner. Falta comprobar entrada real PLAY/PAUSE con OSD visible/oculto y teclado remoto; fallo LAB0011 histórico, físico posterior NOT_RUN.
   * - VID-02 / P0
     - parcial
     - lab-vod-compatible-startup / Video/Media
     - LAB0011 VOD-002; 8977481d y 83cf08e8 distinguen intención y posición. Seek ambos sentidos y ráfagas, aterrizaje, tolerancia y continuidad observados.
     - Seek por intención/posición observada integrado, run_finite_seek observed-green y run_vod_seek_intent; 7 casos seek de LAB0012. Falta tolerancia por fuente, ráfagas, continuidad real y confirmar que VOD-002 no se dispara indebidamente; fallo LAB0011, posterior NOT_RUN.
   * - VID-03 / P0
     - parcial
     - playback-source-recovery / Video
     - run_finite_seek.mjs y run_seek_context.mjs existentes. Pausa/búfer y near-end: destino acotado, sin herencia de título.
     - Guardas de seek durante pausa, startup y destino acotado: run_finite_seek, run_vod_seek_intent, run_video_position_owner. Falta recorrido combinado pausa/búfer/near-end con preservación de intención y duración desconocida; físico NOT_RUN.
   * - VID-04 / P0
     - parcial
     - lab-vod-buffering-overlay / Video/Network
     - 83cf08e8 y 7da30a3c: indicación seek/carga local. Distinguir arranque, espera y recuperación; error terminal, conservar progreso.
     - Watchdog y proyección inicial/rebuffer integrados: run_vod_watchdog mature-recovery-green, run_playback_status_projection foreground/rebuffer, run_vod_first_error; LAB0012 rebuffer22. Falta transición completa fallo/recuperación con progreso confirmado y mensajes acotados por fuentes; físico NOT_RUN.
   * - VID-05 / P0
     - parcial
     - native-media-selection / Media
     - Selección declarada/nativa y ensayos HLS/MP4/TS sintéticos. Matriz AVC/HEVC por equipos, no asumir decode ni dependencia Bridge.
     - DirectPlay y evidencia codec/altura/AVC integrados: run_codec_identity, run_vod_score_capability, run_avc_capability_evidence, run_vod_variant_height. Loopback histórico 4 formatos ≠ decodificación Roku. Falta selección efectiva AVC/HEVC por variante real, límites equipo y autonomía; físico NOT_RUN. Spike transcode separado.
   * - RES-01 / P0
     - parcial
     - storage-preferences-boundary / Library/Video
     - LAB0011 reinicio reportado; d0010cb4 y 0025d7bd elección/posición/duración local. Reabrir/reiniciar con minuto confirmado; cero explícito o sin dato.
     - Registry contexto técnico verificable, elección reanudar/reiniciar, progreso observado: run_vod_watch_scope, run_vod_resume_choice, run_vod_watch_progress; LAB0012 12 progreso/21 elección. Falta consumidor Inicio/retirar progreso y reapertura real/reinicio canal, fallo LAB0011 histórico; posterior NOT_RUN.
   * - RES-02 / P0
     - parcial
     - live-vod-attempt-state / Video/Audio
     - Propiedad, elección y progreso locales en 4b4ee655. Cambiar calidad/audio y error preserva pausa, posición/pistas; aviso retirado rechazado.
     - Dueño, posición, retirada y recuperación integrados: run_native_audio_request, run_terminal_video_renewal, run_video_position_owner, run_vod_watch_scope. Falta recorrido calidad/audio/subtítulo/formato/error que preserve pausa, minuto y pistas efectivas sin avisos retirados; físico NOT_RUN.
   * - AUD-01 / P0
     - parcial
     - audio-track-ownership / Audio
     - LAB0011 cambio efectivo no acreditado; 27a571e8 y 35c867e1 UI/PMT. Película multitrack: activo confirmado y audible, minuto conservado.
     - run_native_audio_request route/menu/ownership, run_audio_tracks_owner effective-green y resumen 87682a2c 12/12 integrados. Falta cambio audible con posición/pausa preservada y recuperación de selección fallida; fallo físico LAB0011 histórico, posterior NOT_RUN.
   * - AUD-02 / P0
     - parcial
     - audio-track-ownership / Audio/Media
     - run_audio_menu_owner.mjs y fallo físico reportado. Serie multitrack: disponible/solicitada/activa diferenciadas, recuperación efectiva.
     - Misma frontera nativa con pistas por ID, inventario y marca efectiva; run_ts_audio_roster anchor-green, run_audio_tracks_owner. Falta recorrido por episodio, cambio de fuente y audio audible/idioma real; no sumar 12/12 resumen como segunda campaña. LAB0011 fallo, posterior NOT_RUN.
   * - SUB-01 / P0
     - parcial
     - subtitle-position-boundary / Audio
     - LAB0011 subtítulos no visibles; arneses SRT/UTF8. Cues visibles, sincronizados y ajustables; apagar sin residuos.
     - SRT lifecycle/cache/encoding, payload, selección y status integrados; BOM UTF-8 malformado rechazado. Falta flujo de descarga autorizada/render, tamaño/offset persistible y verificación perceptual; LAB0011 no visible, físico posterior NOT_RUN.
   * - SUB-02 / P0
     - parcial
     - subtitle-position-boundary / Audio/Video
     - run_caption_overlap_seek.mjs y run_subtitle_lifecycle.mjs. Cambio pista, seek y episodio: cue dueño y zona segura, sin duplicar render.
     - 61df1fbf reloj no observado limpia texto/cursor sin perder selección/offset, 8/8; run_caption_clock, run_caption_roster, run_subtitle_lifecycle. Falta zona segura/OSD y sincronía real durante seek, audio/calidad y cambio episodio; físico NOT_RUN.
   * - SER-01 / P0
     - parcial
     - catalog-presentation-transform / Catalog
     - a05b5571, aadae28a y 41244a54: número, etiquetas y progreso. ID temporada, orden/nombres fiables, fila horizontal y retorno exacto.
     - Rail horizontal b3028b25, pruebas 7/7+124/124+40/40; run_vod_season_ids, run_vod_detail_title y run_vod_progress_projection integrados. Falta fila de episodios panorámica/arte, metadatos y retorno visual de temporada exacta, lista desde reproductor; físico NOT_RUN.
   * - SER-02 / P0
     - parcial
     - catalog-state-boundary / Catalog/Video
     - Rail inicialmente sin destinos acreditados; TO-BE destino permitido real, aviso cancelable, auto según preferencia y fin correcto.
     - Manual/fin con opt-in temporizado10s, previa confirmación; temporada adyacente cargada y resolución itemData a5afebe6, límite estricto8267527b Home84/84, regresiones47/47. Falta aviso antes del fin fiable por posición (no cuenta regresiva tras fin como equivalente), cancelación/seek/pausa/OSD y físico NOT_RUN.
   * - CAT-01 / P0
     - parcial
     - lab-vod-detail-poster-fallback / Catalog/SceneGraph
     - 4b54345c estado Live, 1a5e03cc portada. Spinner por región/solicitud visible, fallo distinto, foco intacto.
     - Grid artwork14/14, spinner viewport y fallback integrados: run_grid_artwork_state, run_catalog_state_view, run_catalog_poster_shape. Falta carga/ausencia/error homogéneos para logo, backdrop, portada, episodio y catálogo; concurrencia/retardo y foco físico NOT_RUN.
   * - CAT-02 / P0
     - parcial
     - catalog-pagination-owner / Catalog/Library
     - Propiedad de páginas/resultados retenidos; caché completa no acreditada. Medir límites, deduplicación, scroll, caché fría/caliente, cancelación.
     - Live FIFO y VOD4/128/120s16/16, restauración24/24 integrados, run_catalog_cache y run_vod_page_cache. Falta caché transversal de arte/fichas/temporadas/episodios/búsqueda, deduplicar en vuelo, prefetch acotado y medir bytes/memoria y frío/caliente; físico NOT_RUN.
   * - CAT-03 / P0
     - parcial
     - catalog-pagination-owner / Catalog
     - PR31 integrado; run_search_result_owner.mjs. Retener parcial, reintentar página, rechazar consulta vieja sin perder foco.
     - PR31 recuperación de página parcial y dueño de consulta integrados; run_search_result_owner y SearchCatalog. Falta experiencia integral con consulta visible, filtros y retorno de resultados/foco/scroll; sugerencias sólo reales, privacidad y fallo de página; físico NOT_RUN.
   * - HOME-01 / P1
     - parcial
     - application-state-restoration / Catalog/Library
     - 0025d7bd duración/progreso; filas Inicio y acción completa pendientes. Datos reales, identidad única, sin recomendaciones o autoplay ficticios.
     - Identidad por contexto técnico, historial17/17, favoritos/PIN12/12, progreso y elección ya integrados. HomeScreen LoadCategoriesForSection/RenderHeader aún usa catálogo Recomendados, no rail Continuar viendo; faltan consumidor, retirar progreso, filas reales y favoritos multimedia. El aislamiento previo es parcial; falta el contexto estable sin ID de usuario de la nueva directiva, además de privacidad/físico.
   * - LIVE-01 / P1
     - parcial
     - scenegraph-navigation-controls / Catalog/SceneGraph
     - 77b7ad0a último canal confirmado; run_live_preview_owner.mjs. Restaurar dueño elegible sin sintonía accidental; logo/nombre y favorito coherentes.
     - Último canal por contexto técnico 2921d4f5 13/13 y vecinos10/15/25 integrados, run_last_live_scope, run_live_item_observer_owner. Falta vista previa/composición completa y búsqueda canal, imagen/sonido/avance y foco; entrada Favoritos aún puede sintonizar automáticamente. Físico NOT_RUN.
   * - SET-01 / P1
     - parcial
     - storage-preferences-boundary / SceneGraph/Library
     - e42f6744 ocho categorías/acciones existentes; no toggles ficticios. Preferencias tipadas reales, persistencia, foco, datos completos.
     - Ocho categorías, Device info, modo episodio off/ask/auto y borrado de contexto técnico 13/13 integrados. SettingsScreen HighlightSettings/ActivateSetting exponen cinco acciones. Faltan preferencias reales de reanudar, intervalo seek, calidad, audio/subs, formato/pantalla y caché; retorno y persistencia física NOT_RUN.
   * - SET-02 / P1
     - parcial
     - connectivity-diagnostics-provenance / Network/SceneGraph
     - Internet informado y confirmaciones existentes. Diagnóstico por etapa autorizado, limpiar caché no borra progreso/favoritos.
     - ShowConnectionSnapshot / BuildSettingsConnectionPresentation separan enlace e Internet informado; borrado explícito contexto técnico conserva otros/legado. Falta diagnóstico por etapa Portal/CDN/Video y limpieza exclusiva de caché sin tocar progreso/favoritos. Físico NOT_RUN.
   * - SEC-01 / P0
     - parcial
     - parental-policy-boundary / Security/Portal
     - Control parental/PIN existentes; no sustituyen revisión transversal. Restricciones en búsqueda, caché, favoritos y continuidad; sin divulgar datos.
     - Revocación reproducción69/69, catálogo13/13, historial17/17, favoritos/PIN12/12, borrar contexto13/13 integrados. Faltan favoritos por tipo/identidad, comprobar restricciones en nuevos consumidores/cache/arte/recomendados y contextos A/B mismo ID; sin divulgar secretos. Físico NOT_RUN.
   * - QUAL-01 / P0
     - implementado por corte histórico
     - architecture-rtm-boundary / Build/Quality
     - LAB0012 construcción privada y cuatro admisiones; PR33 develop. Evidencia por candidato, CRC/SHA/inventario, instalación y físico separados.
     - LAB0010–12 inmutables; LAB0012 admisiones4 y construcción privada validada. PR37–39 integrados develop5f79d730, no equivalen a nuevo candidato. RTM ce13b73c strict PASS/VISTA PREVIA, ancestro ausente. LAB0013 requiere P0 ejecutables, CI combinada, gates; construcción independiente de físico NOT_RUN. No aceptación.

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
contextos. La implementación y las pruebas de la nueva regla de
persistencia están pendientes de verificación independiente: las
pruebas anteriores llamadas account o scope corresponden a su
contrato previo de aislamiento técnico y no acreditan esta
ampliación. Ajustes, Inicio, historial, favoritos, progreso, último
canal, caché y reproducción deben operar sin requerir login.
