Identidad, vigencia y publicación de resultados
================================================

Autoridad: XPR-COORD-W01-QUALIFICATION-0002, versión 1.0.0.
Padre: worker-01-inc-0018. Se conservan F01–F12 sin repetir sus
contratos. F12 pertenece a Coordinación, no se reclama como resultado nuevo.

F13 — Bridge: fracaso no equivale a retiro
-----------------------------------------

B2: una respuesta positiva, seguida por error vigente, conserva el nodo,
SID y control RUN; el error establece PLAYBACK_FAILED y nocodec. Una nueva
invocación positiva del mismo resultado admite otra intención PlayUrl,
aunque las proyecciones de estado anteriores siguen visibles en el doble.
RetireVodSelection solicita STOP, retira el nodo y registra StopPcBridge
con SID. El evento posterior del nodo retirado no admite efecto. El mismo
contenido de un nodo nuevo con generación igual sí admite PlayUrl.
No se acredita que un productor nativo emita esa secuencia ni que PlayUrl
productivo conserve el estado observado en el doble.

F14 — Ready y campos actuales
-----------------------------

T5: una notificación true retenida admite la URL B aun con ready actual
false; el payload false no incrementa llamadas; true con URL vacía tampoco.
No se presupone intercalado nativo ni entrega de URL. OnTsProxyReady usa
payload del evento y URL actual, no una identidad única de resultado.

F15 — Observaciones iguales e identidad de pista
------------------------------------------------

T6/A2: dos invocaciones de inventario idéntico incrementan dos veces el
registro de RenderPlayerMenu. Un payload antiguo no coincide con el JSON
actual y se rechaza. El inventario reordenado con etiquetas spa iguales y
ordinal 1 cambia el PID de 258 a 257. El retiro solicitado no borra por sí
solo el inventario; el evento del productor retirado no lo cambia. El nuevo
productor publica [] y el índice -1, manteniendo la preferencia ordinal 1.
No se impone identidad por PID ni selección por idioma.

F16 — Supresión en el productor frente a admisión en consumidor
-------------------------------------------------------------

T7 ejecuta el fragmento exacto de publicación PMT con entradas preparadas.
La primera publicación ocurre, la repetición consecutiva se suprime,
el cambio exclusivo de índice publica, el inventario vacío publica, y el
retorno al contenido anterior publica. El control final verifica 2 pistas
con índice 1. No se ejecuta el analizador PMT completo ni el scheduler.

Mapa de fronteras
-----------------

* BridgeTask: RunBridgeTask captura generation al inicio y publica un
  resultado terminal por rama ejecutada. El XML declara alwaysNotify en
  result. No contiene ID de operación o resultado adicional. El SID viene
  de la respuesta; playUrl es un valor del resultado. Esto es inspección,
  no prueba de ejecución de red ni multiplicidad de invocaciones Task.
* TryStartVodViaBridge: retira la selección, crea un nodo, asigna generation,
  action, bridgeHost y payload, consume pendingVodSeek en startSec y pide
  RUN. El nodo y generation delimitan propietario, no identidad universal
  del resultado. RetireVodSelection y TryNextVodVariant pueden retirar
  propietario sin incrementar generation. PlayVodUrl usa un intento
  adicional vodProbeAttempt en ProbeTask; no se extrapola a BridgeTask.
* LaunchVodStream: invalida el inventario y fija URL/headers directos;
  StartTsAudioProxy por sí solo solicita retiro del Task anterior y crea otro.
  OnVideoState observa estado y consume seek sin un ID de intento explícito.
* TsAudioProxy: generation más ruta con UUID identifica la solicitud del
  proxy, no necesariamente cada publicación. Publicación PMT compara JSON
  e índice; ready y detectedTracksJson declaran alwaysNotify en el XML.
* OnTsProxyTracks verifica nodo, generation, igualdad con JSON actual en
  dos lecturas y rango de índice; no distingue observaciones iguales por
  identidad causal. OnTsProxyReady verifica nodo, generation, payload true
  y URL no vacía, no compara el ready actual. El resultado no acredita
  atomicidad ni reproducción efectiva.
* RKU-04: no se repiten P1–P6. La vida nativa del sucesor, causalidad de
  notificaciones y finalización de STOP requieren SceneGraph/socket nativo;
  registrar como dependencia específica, no bloqueo global.

Aprendizaje: separar valor, propietario, operación, observación, admisión,
transferencia y finalización. No deduplicar universalmente por igualdad.
No se demostró un defecto frente a un oráculo productivo adjudicado; no hay
RED productivo ni modificación de fuentes. X01 deshabilitada, X02 P0, X03
abierta. BLD07 candidato, no admisión automática.
