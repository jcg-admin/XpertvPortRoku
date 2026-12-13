R05 · Identidad y transición del inventario de audio
====================================================

XPR-W01-BUILD-0020-01, versión 1.0.0. Padre local inc-0011;
referencia xpr-integrated-0018. No se repiten las construcciones
históricas aceptadas ni se genera otro Channel.zip. El target integrado
es provisional. Las autorizaciones optimized y diagnostic corresponden
exclusivamente a 74992ee0, no al HEAD de coord-0020. BLD07 sigue abierta.

Hechos y límites de observación
------------------------------

R05-0012-01 (hecho multimedia). Se conservaron forward.ts y reverse.ts
con sus huellas de inc-0011. Se remultiplexó forward.ts eliminando PID
257 y conservando PID 263, idioma spa, sin recodificar. remaining.ts
se persistió antes de la inspección. Se verificaron las tres secciones
PMT completas y su CRC MPEG-2 mediante lectura independiente de PSI:
forward: 257, 263; reverse: 263, 257; remaining: 263. Los dos primeros
miden 3196 bytes; el derivado 1880 bytes. Las tres PMT tienen PID 4096,
versión 0, y offset 376. Sus tamaños son 38, 38 y 27 bytes; sus huellas
son distintas. FFprobe confirma la pista única del derivado. Una versión
PMT igual no acredita continuidad entre representaciones. Los tonos de
los originales no distinguen identidad acústica. Son tres medios
separados, no una transición efectiva observada en un productor Roku.

R05-0012-02 (hechos estáticos). En components/5ac93.brs,
GetAudioChoices obtiene Track/TrackName/Id para opciones native y los
campos Language/Name para etiquetas. No se presume que Video exponga PID.
GetActiveAudioTrackId consulta audioTrack y currentAudioTrack.
PatchPmtPacket en Tasks/TsAudioProxy.brs publica idx, pid y lang;
OnTsProxyTracks exige identidad de nodo y vodGen y conserva el JSON.
GetAudioChoices descarta el PID en la opción tsidx y conserva el ordinal
local ti, la etiqueta y el indicador active. ApplyAudioChoice consume
trackId, idx o varIdx y no revalida explícitamente inventario ni generación.
El camino TS asigna vodTargetAudioIdx y solicita PlayVodUrlAt; LaunchVodStream
lo entrega a StartTsAudioProxy y su campo targetAudioIdx. El PID es un
dato contextual del PMT, no una identidad universal de pista.

HandleMenuKey y el ciclo rápido reconstruyen la lista; no se atribuye una
invocación con un objeto obsoleto al camino completo de la interfaz.
La selección por cursor todavía requiere demostrar correspondencia entre
lo mostrado y lo confirmado. OnAvailableAudioTracks solo comprueba que
existe contenido actual; consulta Video vigente, no lee el evento.
La guarda manual evita selección automática. El efecto de una notificación
anterior sobre contenido sucesor requiere adjudicación, no es por sí solo
un defecto. GetAudioChoices marca la primera opción nativa activa si no
hay coincidencia con el identificador actual; no se presume que Video
acepte una asignación inválida.

R03/R05-0012-03 (hecho estático e hipótesis discriminante). El parser
PatchPmtPacket elige por targetAudioIdx si es válido y publica inventario
solo si reportedPmt es falso. La sección con una sola pista retorna antes
del reporte de múltiples pistas. Se debe observar si, en una transición
de inventario dentro del mismo contexto de tarea, la PMT emitida y el
reporte previo dejan de concordar. No se afirma que esta transición sea
alcanzable en un transporte efectivo sin otra prueba.

Contratos preparados
--------------------

Se reutilizan routine y array de prepare_media_probes.py (inc-0010),
los patrones de dobles de evento y nodo de inc-0004 y el CRC de inc-0007.
Se recuperan 13 rutinas reales para audio-choice.brs y 10 para
audio-pmt-transition.brs. Se conservan 15 casos en audio-contracts.json:
ocho controles positivos, seis candidatos y una observación de semántica
pendiente (A09). Los identificadores native-a/b son sintéticos y no se
asocian a los PID. Los dobles observan llamadas en la frontera de
reproducción; no implementan el selector. Las pruebas directas de
ApplyAudioChoice no acreditan alcanzabilidad de una opción anterior en
la UI. No se adopta una política de fallback unilateral.

El programa de PMT usa tres paquetes reales por medio. P01/P04/P05 son
controles con contexto fresco; P02/P03 observan entrega consecutiva dentro
del mismo contexto de prueba. Se conservan las observaciones completas de
PMT y reporte para contrastar CRC, PID y selección. El evaluador admite
solo registros completos, ordenados y no duplicados; controles fallidos
impiden interpretar los candidatos como RED. No se generan logs BRS
sintéticos ni se considera ejecución una regeneración de programas.

Para ejecutar cuando se disponga del runtime cualificado, usar la CLI
verificada en dos procesos separados, con logs completos y código de
salida 0, desde la raíz del repositorio::

   brs research/worker01/inc-0012/programs/audio-choice.brs > player.log
   brs research/worker01/inc-0012/programs/audio-pmt-transition.brs > pmt.log
   python -B research/worker01/inc-0012/evaluate_audio_probes.py \
       player.log pmt.log audio-observations.json

El resultado del evaluador no acredita ejecución nativa SceneGraph.
Registrar identidad y versión del runtime, logs y códigos antes de
adjudicar discrepancias; cualquier cambio productivo requiere RED real,
GREEN y regresiones. Las rutinas de transporte y UI no ejecutadas deben
cualificarse por separado.

Frontera
--------

brs/bsc no localizados en PATH ni rutas privadas consultadas; sin nuevos
originales npm en Library. Node 22.16.0/npm 10.9.2 siguen siendo perfil
candidato. No repetir restauraciones fallidas sin cambio de condiciones.
Se verificaron los programas fragmented-pmt.brs y unsampled-pts.brs
preexistentes, sin regenerarlos. R01 y R02: conservar evidencia y cola
anterior, sin repetir contratos; R03/R04: ejecución dirigida pendiente;
R05: observación PSI nueva y preparación de contratos, no ejecución BRS.
X01 deshabilitada, X02 abierta P0, X03 abierta. No N4 integral ni N5.
