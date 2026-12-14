Cualificación de fronteras semánticas
=====================================

Autoridad: XPR-COORD-W01-QUALIFICATION-0003, 1.0.0. Padre: inc-0019.
La referencia conceptual SEM-01–SEM-05 v0.1.0 se conserva como copia
exacta de Library (semantic-authority.json). No es requisito aprobado.
Su fuente Roku coincide con el SHA-256 de result.json de inc-0019.

Consolidación de evidencia reconocida
------------------------------------

* SEM-01/05: F01 consume seek antes de lanzar el fallback; F02 distingue
  error vigente de retirado; F11 cerca respuestas positivas por nodo y
  generación; F12 distingue positivos iguales y diferentes sin una
  identidad individual; F13 distingue error de retiro. B3 prueba la
  transición posterior al positivo y al lanzamiento directo.
* SEM-02/04: T1–T2 (F03) distinguen A/B/A y cambio de propietario; T3–T4
  (F04) evidencian límites de doble lectura con barreras artificiales;
  T5 (F14) contrasta payload y ready actual; T6 (F15) registra render
  repetido y cambio de PID; T7 (F16) suprime publicación consecutiva.
  F10 distingue error vacío de ready=false. El modelo SEM-MODEL-01
  separa publicación, observación, admisión y finalización.
* SEM-03: F05 y F15 conservan inventario anterior; A3 contrasta PID
  reutilizado, ausencia de selección, vacío, recuperación y unknown.
* SEM-05: P1–P6 y F06–F10 delimitan procesamiento, aceptación, retorno
  del sucesor, STOP solicitado y notificación. No se repiten. Pendiente
  runtime nativo SceneGraph, sockets y evidencia de entrega.

B3 — Resultado positivo y vigencia posterior
-------------------------------------------

TryStartVodViaBridge crea el propietario y transfiere seek 13 a startSec.
El resultado positivo registra PlayUrl, todavía sin playing observado.
Se prepara intencionalmente un nuevo seek 31, TryNextVodVariant retira
Bridge, conserva generation 8 y programa fallback. LaunchVodStream
se invoca explícitamente con HLS directo (no se dispara el timer). El
positivo retenido del Bridge se rechaza; un playing inyectado desde
otro nodo consume seek 31 en el video actual. Un segundo playing del
video actual, tras reiniciar el centinela de seek para detectar escritura,
no vuelve a consumirlo. El estado PLAYBACK_PLAYING no acredita entrega.

F17 propuesto: el fencing del resultado Bridge y la admisión de playing
no son equivalentes. No se afirma que un evento ajeno llegue nativamente
ni que la política de restauración de seek deba cambiar. El productor
Bridge publica por rama terminal; generation, action, SID y URL no son
identificadores universales. ProbeTask dispone de intento adicional,
no extrapolable a Bridge o a cada callback de video.

T8/A3 — Inventario e identidad entre propietarios
------------------------------------------------

StartTsAudioProxy solicita STOP del anterior y crea otro nodo. El nuevo
propietario conserva el inventario anterior hasta observación admitida.
El mismo PID 257 y ordinal 1 con etiqueta replacement se admite como
nuevo inventario; no se acredita identidad audible. Índice -1 en
inventario no vacío se admite; índice 0 con [] se rechaza; [] con -1
se admite. El retorno de contenido se admite. LaunchVodStream HLS fija
inventario invalid e índice 0 y solicita STOP del Task. Preferencia 1
permanece constante. Se distingue unknown, retained, observed-empty,
nonempty-unselected y selected. F18 propuesto: PID/ordinal no acreditan
continuidad entre propietarios. Política de invalidación y selección
reservada; no se acredita terminación nativa del Task.

Modelo experimental SEM-MODEL-01
--------------------------------

Tres mundos hipotéticos comparten owner, generation, payload y URL;
difieren en repetición de identidad de observación y coherencia de
publicación. La proyección idéntica no permite decidir esas propiedades.
Dos estados con efecto admitido difieren en finalización. F19 propuesto
como límite de información del modelo, no hallazgo de runtime.
Los testigos de publicación/observación son etiquetas experimentales,
no campos exigidos ni una API aprobada. La política de repetición queda
reservada. Otra lectura consecutiva no demuestra atomicidad.

Suficiencia y límites
---------------------

Tres contratos (dos de rutinas y un contramodelo), 18 filas de rutina y
cinco estados hipotéticos del modelo. Los dobles sustituyen únicamente
creación de nodos declarada y dependencias auxiliares; las rutinas
extraídas y transformaciones se identifican en source.json. No se
acreditan scheduler nativo, reproducción, sockets ni finalización STOP.
Se reducen ambigüedades del modelo, no se cierran obligaciones SEM ni se
introducen cambios de producción. X01 deshabilitada, X02 P0, X03 abierta.
BLD07 candidato, no admisión; coord-0031 continúa activo.
