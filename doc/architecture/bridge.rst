Acuse del puente
================

D-04 · WS03, WS04, WS09, WS13 y WS14. En 69f16db, StopPcBridge
(5ac93.brs:709) crea una tarea sin observar su resultado. RunBridgeTask
(Tasks/BridgeTask.brs:53) devolvía éxito incluso al fallar el envío.
XuperTvBridge.cs:306–312 llama a KillActiveStream y responde con HTTP
200 y un objeto JSON con ok verdadero. Se corrigió el resultado de
la tarea. No se agregó una espera a la interfaz.

.. image:: diagrams/bridge.svg
   :alt: Vida del cierre y estados de confirmación

BR1. Con host configurado, enviar POST /stop una vez. Distinguir fallo de
envío, silencio, evento inesperado, error HTTP, rechazo y objeto incorrecto.
Cancelar la transferencia al vencer 1200 ms. Sin acuse no se sabe si el
servidor recibió la petición. Repetirla podría cerrar una sesión posterior
porque el puente usa una sesión activa global. No reintentar automáticamente.
El acuse tampoco acredita que haya terminado FFmpeg ni cierra el servidor.

Ejecutar python3 .agents/tools/bridge.py desde la raíz. El ensayo usa brs con
reloj y transporte sustituidos. Conserva generación, JSON, cancelación y
plazos. Incluye ping (2 s), session (18 s) y acción desconocida.
D-05 requiere observar el plazo del cliente y el proceso del servidor
durante cambios rápidos. No se ejercitó HTTP real ni el planificador.

.. literalinclude:: ../../research/runs/bridge.log
