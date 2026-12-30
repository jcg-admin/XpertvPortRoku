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

.. list-table:: Etiquetas del despacho y disposición por alcance
   :header-rows: 1
   :widths: 10 13 21 30 26

   * - Etiqueta / prioridad
     - AS-IS
     - Clave / especialidad
     - Evidencia y TO-BE
     - Dimensiones al nuevo corte
   * - UX-01 / P0
     - parcial
     - startup-remote-config-boundary / App/Network
     - Bootstrap/error local; LAB0011 instalación y arranque parciales. Recuperación sesión/red, sin espera indefinida ni acceso no autorizado.
     - Implementación parcial; GitHub parcial; QA local previa de alcance. LAB-0011 PASS físico parcial; posterior NOT_RUN; aceptación pendiente.
   * - UX-02 / P0
     - parcial
     - scenegraph-navigation-controls / SceneGraph/Quality
     - 2629b7a4, e42f6744 y 02a5762a: foco/Ajustes/geometría local. HD/FHD, textos largos, zona segura, D-pad y foco físico.
     - Implementación parcial; GitHub parcial; QA local previa de alcance. Físico posterior NOT_RUN; aceptación pendiente.
   * - UX-03 / P0
     - parcial
     - lab-vod-detail-poster-fallback / Catalog/SceneGraph
     - 1a5e03cc y 51bc8571: portada/sinopsis; mini era pendiente al corte anterior. Arte 16:9 o placeholder, metadatos válidos, sin autoplay.
     - 5620a742 incorpora apertura de ficha 16:9 para Video nativo retenido y pausado; sin confirmar imagen visible. QA local dirigida; z-order/HD/FHD y Roku físico NOT_RUN.
   * - UX-04 / P0
     - parcial
     - live-vod-attempt-state / Video/Architecture
     - Live embebido y arranque VOD existentes. Al regresar a ficha pausar una vez; misma sesión o recrear controladamente conservando minuto.
     - 0047450f/3ef41067: apertura mini sólo del dueño de pausa confirmada; restaurar fullscreen antes de reanudar, conservar foco y transporte separados. Viewport 9/9, dueño retenido 18/18 (5 mini incluidos); no acredita frame físico.
   * - UX-05 / P0
     - parcial
     - application-state-restoration / Catalog/Video
     - Guardas de intento, foco y progreso locales. Guardar/liberar dueño, sin audio oculto; restaurar origen/consulta/temporada.
     - PR37 y dc24aecd/9bbeeadc revocan reproducción (69/69 previo); 88e40550 catálogo/búsqueda 13/13. e2fbd011 restaura ID único y offset acotado de VOD en alcance vigente (24/24); duplicado/ausente vuelve al primero. Físico NOT_RUN.
   * - VID-01 / P0
     - defecto físico abierto
     - playback-track-controls / Video
     - LAB0011 fallo reportado; dc3a9047 usa transporte existente. Play/Pause directo una operación sin menú, con OSD oculto o visible.
     - Implementación parcial; GitHub parcial; QA local previa de alcance. LAB-0011 fallo reportado; posterior NOT_RUN; aceptación pendiente.
   * - VID-02 / P0
     - defecto físico abierto
     - lab-vod-compatible-startup / Video/Media
     - LAB0011 VOD-002; 8977481d y 83cf08e8 distinguen intención y posición. Seek ambos sentidos y ráfagas, aterrizaje, tolerancia y continuidad observados.
     - Implementación parcial; GitHub parcial; QA local previa de alcance. LAB-0011 fallo reportado; posterior NOT_RUN; aceptación pendiente.
   * - VID-03 / P0
     - parcial
     - playback-source-recovery / Video
     - run_finite_seek.mjs y run_seek_context.mjs existentes. Pausa/búfer y near-end: destino acotado, sin herencia de título.
     - Implementación parcial; GitHub parcial; QA local previa de alcance. Físico posterior NOT_RUN; aceptación pendiente.
   * - VID-04 / P0
     - parcial
     - lab-vod-buffering-overlay / Video/Network
     - 83cf08e8 y 7da30a3c: indicación seek/carga local. Distinguir arranque, espera y recuperación; error terminal, conservar progreso.
     - Implementación parcial; GitHub parcial; QA local previa de alcance. Físico posterior NOT_RUN; aceptación pendiente.
   * - VID-05 / P0
     - parcial
     - native-media-selection / Media
     - Selección declarada/nativa y ensayos HLS/MP4/TS sintéticos. Matriz AVC/HEVC por equipos, no asumir decode ni dependencia Bridge.
     - Implementación parcial; GitHub parcial; QA local previa de alcance. Físico posterior NOT_RUN; aceptación pendiente.
   * - RES-01 / P0
     - defecto físico abierto
     - storage-preferences-boundary / Library/Video
     - LAB0011 reinicio reportado; d0010cb4 y 0025d7bd elección/posición/duración local. Reabrir/reiniciar con minuto confirmado; cero explícito o sin dato.
     - Implementación parcial; GitHub parcial; QA local previa de alcance. LAB-0011 fallo reportado; posterior NOT_RUN; aceptación pendiente.
   * - RES-02 / P0
     - parcial
     - live-vod-attempt-state / Video/Audio
     - Propiedad, elección y progreso locales en 4b4ee655. Cambiar calidad/audio y error preserva pausa, posición/pistas; aviso retirado rechazado.
     - Implementación parcial; GitHub parcial; QA local previa de alcance. Físico posterior NOT_RUN; aceptación pendiente.
   * - AUD-01 / P0
     - defecto físico abierto
     - audio-track-ownership / Audio
     - LAB0011 cambio efectivo no acreditado; 27a571e8 y 35c867e1 UI/PMT. Película multitrack: activo confirmado y audible, minuto conservado.
     - 87682a2c resumen muestra pista observada o no confirmada, distingue inventario disponible y pendiente: 12/12 local. Audio oído/idioma físico y aceptación pendientes.
   * - AUD-02 / P0
     - defecto físico abierto
     - audio-track-ownership / Audio/Media
     - run_audio_menu_owner.mjs y fallo físico reportado. Serie multitrack: disponible/solicitada/activa diferenciadas, recuperación efectiva.
     - 87682a2c resumen VOD observado 12/12 local; no transfiere prueba de cambio real de pista, audibilidad ni idioma en serie. Físico NOT_RUN.
   * - SUB-01 / P0
     - defecto físico abierto
     - subtitle-position-boundary / Audio
     - LAB0011 subtítulos no visibles; arneses SRT/UTF8. Cues visibles, sincronizados y ajustables; apagar sin residuos.
     - Implementación parcial; GitHub parcial; QA local previa de alcance. LAB-0011 fallo reportado; posterior NOT_RUN; aceptación pendiente.
   * - SUB-02 / P0
     - parcial
     - subtitle-position-boundary / Audio/Video
     - run_caption_overlap_seek.mjs y run_subtitle_lifecycle.mjs. Cambio pista, seek y episodio: cue dueño y zona segura, sin duplicar render.
     - dd5e1487 conserva selección y offset SRT, pero limpia texto/cursor con playhead desconocido: 8/8 local. Sin acreditar sincronía, visibilidad física ni aceptación.
   * - SER-01 / P0
     - parcial
     - catalog-presentation-transform / Catalog
     - a05b5571, aadae28a y 41244a54: número, etiquetas y progreso. ID temporada, orden/nombres fiables, fila horizontal y retorno exacto.
     - b3028b25 rail horizontal y foco de temporadas, carga sólo al confirmar destino: 7/7 dirigidos y poblaciones vecinas 124/124 y 40/40 separadas. Geometría/foco físicos NOT_RUN.
   * - SER-02 / P0
     - parcial
     - catalog-state-boundary / Catalog/Video
     - Rail no anuncia destinos ficticios; anterior/siguiente no acreditado. Destino permitido real, aviso cancelable, auto según preferencia y fin correcto.
     - 4e1a3ef1 modo opt-in 10 s; 609d1b9c/7158b6a0 navegan límites de temporadas adyacentes ya cargadas mediante padre+hijo exactos: Home59/59, menú12/12, progreso45/45 separados. a5afebe6 añade carga asíncrona de temporada adyacente conocida con dueño validado: Home73/73, menú13/13, terminal47/47. 8267527b caracteriza el extremo original antes de admitir: Home84/84 y regresiones47/47, poblaciones separadas. Físico NOT_RUN.
   * - CAT-01 / P0
     - parcial
     - lab-vod-detail-poster-fallback / Catalog/SceneGraph
     - 4b54345c estado Live, 1a5e03cc portada. Spinner por región/solicitud visible, fallo distinto, foco intacto.
     - f3cb242a integra estado de arte del grid con dueño: QA 14/14 local. No acredita toda la carga de catálogo ni el dispositivo; integración pública del corte pendiente.
   * - CAT-02 / P0
     - parcial
     - catalog-pagination-owner / Catalog/Library
     - Propiedad de páginas/resultados retenidos; caché completa no acreditada. Medir límites, deduplicación, scroll, caché fría/caliente, cancelación.
     - 26f29dab instantáneas VOD por cuenta/columna/género, 4 entradas/128 filas/120 s (16/16); e2fbd011 restaura foco de ID único y offset acotado (24/24), fallback primer elemento si duplicado/ausente. Rendimiento/red/físico pendientes.
   * - CAT-03 / P0
     - parcial
     - catalog-pagination-owner / Catalog
     - PR31 comunicado; run_search_result_owner.mjs dueño local. Retener parcial, reintentar página, rechazar consulta vieja sin perder foco.
     - Implementación parcial; GitHub parcial; QA local previa de alcance. Físico posterior NOT_RUN; aceptación pendiente.
   * - HOME-01 / P1
     - nuevo
     - application-state-restoration / Catalog/Library
     - 0025d7bd duración/progreso; filas Inicio y acción completa pendientes. Datos reales, identidad única, sin recomendaciones o autoplay ficticios.
     - PR36 previo; 8107b887/d49ae892 historial por cuenta 17/17 previo; 27937ed1 favoritos por cuenta y PIN retirado en alcance 12/12. Consumidor Inicio integral y UX física pendientes; no aceptación.
   * - LIVE-01 / P1
     - parcial
     - scenegraph-navigation-controls / Catalog/SceneGraph
     - 77b7ad0a último canal confirmado; run_live_preview_owner.mjs. Restaurar dueño elegible sin sintonía accidental; logo/nombre y favorito coherentes.
     - 96f64476 último canal confirmado por cuenta verificada, restaura sólo cuenta vigente y bloquea escritura obsoleta: 13/13, vecinos 10/15/25. Conserva legado; no acredita la restauración en Roku físico.
   * - SET-01 / P1
     - parcial
     - storage-preferences-boundary / SceneGraph/Library
     - e42f6744 ocho categorías/acciones existentes; no toggles ficticios. Preferencias tipadas reales, persistencia, foco, datos completos.
     - 5f979047 borrado explícito sólo de cuenta verificada vigente 13/13, preserva otras cuentas y legado. 86c1af89 preferencia de oferta episódica apagada por defecto, Ajustes 11/11 y preferencia 8/8. Verificación física pendiente.
   * - SET-02 / P1
     - parcial
     - connectivity-diagnostics-provenance / Network/SceneGraph
     - Internet informado y confirmaciones existentes. Diagnóstico por etapa autorizado, limpiar caché no borra progreso/favoritos.
     - El borrado explícito de datos por cuenta (5f979047, 13/13) conserva otros contextos y claves legadas. No equivale a verificar diagnóstico de conectividad, borrado exclusivo de caché ni ejecución física.
   * - SEC-01 / P0
     - existente válido local, cobertura parcial
     - parental-policy-boundary / Security/Portal
     - Control parental/PIN existentes; no sustituyen revisión transversal. Restricciones en búsqueda, caché, favoritos y continuidad; sin divulgar datos.
     - 27937ed1 y 24085b76: favoritos desde frío por cuenta y retiro PIN al revocar contexto, 12/12 dirigidos; 88e40550 catálogo revocado, 13/13. Aislamiento transversal y físico pendientes.
   * - QUAL-01 / P0
     - existente válido por corte
     - architecture-rtm-boundary / Build/Quality
     - LAB0012 construcción privada y cuatro admisiones; PR33 develop. Evidencia por candidato, CRC/SHA/inventario, instalación y físico separados.
     - LAB-0012 congelado; PR38 integrado cb41985d. RTM ce13b73c strict PASS/VISTA PREVIA. ae841d93 sólo evidencia dirigida; full combinado/hosted y físico pendientes, LAB-0013 no seleccionado.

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
