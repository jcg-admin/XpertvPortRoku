C06: origen VOD, transferencia y evidencia de captura
=====================================================

En la preimagen de 0005, ProbeCompatibleHls promovía el primer cuerpo no
vacío aun si no tenía cabecera HLS. El control sintético entregó HTML al
primer origen y una maestra AVC válida al segundo. En RED, el segundo
origen no se consultó y se eligió el primero (6 PASS, 6 FAIL).
El overlay futuro descarta el cuerpo sin señal de HLS y conserva las
cabeceras del segundo origen al elegir su lista hija. La incompatibilidad
explícita sólo se afirma si todos los candidatos la acreditan; una lista
con cabecera HLS no reconocida o con códec desconocido sigue indeterminada.
GREEN: 12 PASS. La combinación fuente compila y conserva las 35
regresiones HLS y los 15 controles comparativos Vivo/VOD. Las campañas
son de código, no de reproducción física, y no se suman a la calificación
de 0005. No hay cambios en el ZIP instalado ni en su identidad.

El contraste HTTP de loopback usa la misma lista en el control con cuatro
segmentos descargados y decodificados y en el control que inyecta 404 en
el tercero. Las siete aserciones de BrightScript se mantienen en ambos.
El control negativo decodifica dos segmentos y el arnés no solicita el
cuarto. Esto separa el ensamblado de la lista de la transferencia, sin
afirmar cómo se recupera el reproductor nativo. Ejecutar en forma local::

    python -B tests/roku/run_hls_loopback.py --brs /ruta/al/brs --ffmpeg /ruta/al/ffmpeg
    python -B tests/roku/run_hls_loopback.py --brs /ruta/al/brs --ffmpeg /ruta/al/ffmpeg --missing-third-segment

El resumen de captura considera un límite de observación si falta el
reloj de la muestra, es inválido o la respuesta contradice el primer
plano o el estado del transporte. No traslada el estado anterior a través
de ese límite. Se comprobó sin dispositivo ni proveedor; el criterio
de continuidad audiovisual y C06 siguen abiertos.
