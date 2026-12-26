# C06: distinguir quién solicitó stop de lo que Video observó

## Evidencia física y límites

Dirección informó 45 s en LAB 2.0.154: consola conectada, 122 eventos,
seis intentos HLS, 43 marcas de buffering, máximo 33% en cada intento,
posición sin avance, cinco transiciones a stopped y un intento inconcluso.
No se observaron playing ni errores explícitos. Es un fallo de inicio
distinto de la pantalla negra después de imagen y audio en 0004.
No se recibió la cronología por evento; no atribuir al proveedor, a la red
ni al códec.

## Rutas de código

- `PlayLiveItem` arma un watchdog de 15 s por generación antes de
  resolver la fuente. `OnRecoveryWatch` verifica dueño, generación y
  estado; `RecoveryQueue` agenda la transición y, si procede, cambia
  de canal. Cinco vencimientos de inicio consecutivos no caben en 45 s.
  El temporizador de rebuffer de 20 s requiere haber registrado playing;
  no explica por sí mismo este episodio.
- `OnChannelCodeSet` ordena stop y limpia contenido al abrir otra
  selección. `OnControlChanged` también lo hace al cerrar o agotar
  recuperación. `PlayUrl` puede ordenar stop al restablecer un nodo que
  estaba en error o finished. Un stopped en el observador es un estado,
  no prueba cuál comando lo produjo; puede pertenecer al contenido retirado.
- `OnProxyReady`, `OnProxyError` y la alternativa de `OnVideoState`
  pueden iniciar otro PlayUrl sin cambiar la generación de Home. El
  listener local del proxy puede avisar ready antes de recibir datos:
  no es primer byte, segmento, cuadro ni éxito del proveedor. Se
  reprodujo que el dueño no retirado aceptaba callbacks tardíos en
  0004 y LAB. La corrección queda en la capa futura; no se afirma
  que los callbacks inyectados ocurrieran físicamente en los seis intentos.

## Evaluación local aislada

    python -B tests/roku/native/live_causes/stage.py <LAB-2.0.154.zip> <nuevo-directorio>

El script verifica la identidad exacta del LAB y cambia únicamente
los dos scripts del árbol temporal: marcadores de watchdog (armar,
vencer y encolar), stop explícito, rutas proxy/directa/alternativa y
decisión de cambiar o repetir canal. Son marcas pasivas, antes del
comando correspondiente; no se modifica su condición ni su resultado.
No genera ZIP ni instala. La combinación de generación, intento y
tiempo monotónico de captura separa causas: al marcar cambio de canal,
la generación ya es la nueva y el contador aún corresponde al intento
que se retira; al marcar PlayUrl, se etiqueta el próximo intento.
Un contador cero en Home significa que aún no hay identificador
del intento en ese componente.

El receptor externo acepta sólo fases enumeradas y correladores enteros;
no exporta el objeto, URL, ruta, título, cabecera o identificador del usuario.
Si Dirección dispone del `results.json` depurado ya capturado, no se
necesita repetir esa prueba para alinear tiempos existentes. La instrumentación
nueva debe cualificarse antes de empaquetar; no altera el LAB instalado.

## Segunda observación de Dirección

En otra corrida del LAB original, Dirección observó **90 s de imagen y
audio sin interrupción en un canal**, 90 muestras de monitor, pero
sin conexión a la consola, sin eventos internos y sin casos JUnit
ejecutados. Es evidencia manual positiva de esos 90 s. No acredita cambio
de canal, no explica el episodio de arranque anterior y no se atribuye al
watchdog futuro, ausente en el paquete instalado.

La capa futura de transición Live→VOD retira el proxy Live antes de
cualquiera de las dos entradas VOD, después de la capa de propiedad
Live que ya se validó. La regresión reproduce un callback de Live que
pisaba el VOD directo; no se imputa a ninguna de las pruebas físicas
Live. La ruta VOD por identificador se compiló, sin ejecutar el
flujo de proveedor. La prueba es local y deliberadamente causal en
el código, no una inferencia desde los segundos observados.
