# C06: cualificación permanente del canal completo Roku-only

**Estado:** herramientas verificadas localmente; ejecución física a cargo de
Dirección. **Roku-only 0005 (2.0.55)** es el candidato físico vigente
ya instalado y con identidad validada por Dirección. 0004 se conserva
como antecedente y reversión manual; 0001 a 0003 son históricos. Los
ejemplos de esas revisiones no son instrucciones para repetirlos.
Consulte primero [el seguimiento de 0005](#roku-only-0005-seguimiento-de-c06).

## Qué verifica cada capa

- **BrightScript / SceneGraph:** el perfil de prueba 2.0.53 es la aplicación
  completa de 0003, no un canal diagnóstico. Usa el mismo VideoPlayer y
  manifiestos productivos. En el propio Roku consulta CanDecodeVideo para
  AVC, HEVC y AV1; ejecuta dos oráculos del selector HLS con un máster
  sintético que no se solicita por red. Los observadores existentes de
  Video reportan estado, avance y código de error; el selector HLS emite
  fase, familia, índice, intento y causa. No emite URLs, títulos, valores
  de autenticación, IDs de cuenta ni datos de red.
- **Python:** valida ZIP y procedencia Git, envía teclas ECP autorizadas y
  compara posición/estado/formato con la consola de solo lectura. No
  contiene lógica del reproductor. Con el 0003 sin instrumentar sólo
  hay observación ECP y trazas previas: no se inventa la decisión HLS.
- **Dirección:** confirma imágenes, sonido audible, subtítulos, fuente
  autorizada, estados de UI y condiciones de RO-15 a RO-18. El informe
  no concede aceptación funcional ni demuestra autonomía con PC apagada.
  Para ese criterio, ejecute la comprobación manual con el monitor
  apagado y la PC físicamente apagada; no use una fuente que dependa de ella.

## Windows: preparación sin tocar el Roku

En PowerShell, abra la raíz del repositorio con el incremento integrado.
Use Python 3.12–3.14; no se requiere pip, WebDriver, FFmpeg, Bridge, Datadog
ni Installer Desktop. Mantenga los ZIP originales de este corte y del
candidato previo. No publique el modo desarrollador ni la consola en WAN.

    py -3 -B -m unittest discover -s .\tests\roku\native -p 'test_*.py'
    $zip = Read-Host 'Ruta local del ZIP 0003'
    py -3 -B .\tests\roku\native\run_native.py verify --archive "$zip" --version 2.0.52

La verificación coteja SHA-256, tamaño, todos los miembros, versión de
manifest, commit y comprobante versionado. No contacta la red. Si Git no
reconoce la revisión, recupere el incremento autorizado; no desactive
el control.

## Monitor continuo con 0003 ya instalado

    $env:XPR_ROKU_IP = Read-Host 'IPv4 privada de tu Roku de pruebas'
    py -3 -B .\tests\roku\native\run_native.py check --archive "$zip" --version 2.0.52
    $run = Join-Path $env:TEMP ("xpr-monitor-" + [guid]::NewGuid())
    py -3 -B .\tests\roku\native\run_native.py monitor --archive "$zip" --version 2.0.52 --seconds 600 --out "$run"

Navegue con su control remoto. Observe segundo inicial, buffering, dos
posiciones crecientes, finalización y código de error si está disponible.
El monitor no envía teclas, no instala y no abre canales. Ctrl+C guarda
el resultado parcial. El directorio nuevo guarda únicamente results.json
y junit.xml. Un informe sin casos es observación, no aprobación.

## Campaña supervisada del canal completo

Copie plan.example.json a una ruta **fuera del repositorio**. Las teclas del
ejemplo prueban la configuración del ejecutor, no adivinan un catálogo real.
Calibre el punto de partida de cada caso con fuentes autorizadas: deje el
reproductor inactivo y el foco en el elemento aprobado. Si no confirma el
ancla, el caso queda NOT_RUN. Use un caso por comando si las pantallas no
comparten punto de partida. No automatice entrada de cuenta, PIN o claves.

    $plan = Join-Path $env:TEMP 'xpr-plan-local.json'
    Copy-Item .\tests\roku\native\plan.example.json $plan
    notepad $plan
    $run = Join-Path $env:TEMP ("xpr-ro14-" + [guid]::NewGuid())
    py -3 -B .\tests\roku\native\run_native.py run --archive "$zip" --version 2.0.52 --attest-installed --case RO-14 --plan "$plan" --interactive --out "$run"

El arranque compara el ID fijo del slot de desarrollo y la versión devuelta
por ECP. En el modo manual, el SHA del instalado sigue siendo una
atestación del operador, no una lectura de bytes del Roku. El ejecutor
reintenta consultas de sólo lectura con tiempo límite; no repite teclas,
launch o instalaciones. Si cambió el foco tras una falla, reestablezca el
ancla y ejecute sólo ese caso en un directorio nuevo.

- **RO-01:** canal foreground más observación del arranque visible.
- **RO-04:** posición avanza más imagen, audio y cambio de canal observados.
- **RO-05:** avance, pausa, reanudación; confirmar además búsqueda, imagen y audio.
  La duración que reporta el jugador no sustituye contrastar un recurso de
  duración conocida, continuidad y posición final.
- **RO-14:** incompatible → Atrás → título compatible. Confirmar aviso,
  que no se quede visible y que el nuevo título avance.
- **RO-15/16:** evidencia de alternativa AVC en fixture autorizado y
  clasificación de catálogo contradictoria. Correlacione decisión
  instrumentada, estado Video, avance y códec efectivo. Sin esa
  telemetría el resultado es REVIEW, aunque se vean cuadros.
- **RO-17:** distinguir lista enteramente incompatible de la sonda
  indeterminada; confirme ambos controles por separado. Un VOD-005 aislado
  no demuestra ausencia de AVC.
- **RO-18:** preservar grupos alternos y confirmar audio y subtítulos
  observables. La delegación del máster no prueba que sean audibles o visibles.

Los controles previos de audio/HLS/TS y de SrtTask/VodDurTask quedan como
antecedentes de RO-04 a RO-07 y RO-15 a RO-18, no como campañas activas
adicionales. Incluya RO-06 y RO-07 mediante observación manual de selección
de pistas, dos cues y Off; documente subtítulos por separado de descarga.
Registre los subcasos de la matriz vigente que el monitor no puede juzgar.

## Instalación automatizada sólo por autorización local

El perfil instrumentado 2.0.53 es una variante **de pruebas** del mismo canal
completo. Use el ZIP instrumentado registrado si necesita decisiones HLS
y aserciones nativas. No sustituye la identidad pública de 0003 ni hereda
su instalación física. Guarde previamente el ZIP que desea conservar.

    $trace = Read-Host 'Ruta local del ZIP instrumentado del canal completo'
    py -3 -B .\tests\roku\native\run_native.py verify --archive "$trace" --version 2.0.53
    $run = Join-Path $env:TEMP ("xpr-native-" + [guid]::NewGuid())
    py -3 -B .\tests\roku\native\run_native.py run --archive "$trace" --version 2.0.53 --install --allow-replace --case RO-01 --interactive --out "$run"

Escriba INSTALAR y después la contraseña de desarrollo en la terminal local
(no en argv, archivos ni chat). Se requiere validación del puerto 80 y
protocolo Digest del Development Application Installer. Un timeout tras el
POST o un HTTP 200 sin estado reconocido devuelve REVIEW; compruebe el
instalador manualmente. Si el puerto 80 falla, puede usar el modo monitor
cuando ECP funcione; no borre ni reenvíe el ZIP automáticamente.

## Contrato y referencias

Códigos: 0 correcto, 1 criterio observado fallido, 2 preparación bloqueada,
3 REVIEW o NOT_RUN. JUnit separa fallo de omitido/revisión. JSON vincula
cada caso a XPR-REQ-TOBE-ROKU-AUTONOMY y XPR-TSK-ASIS-C06-01.
Devuelva sólo JSON y JUnit ya revisados, nunca consola/XML crudo, medios,
capturas, rutas, IP, serial, URLs, tokens o credenciales. Después elimine
la variable local con Remove-Item Env:XPR_ROKU_IP.

Se revisaron dev-doc v2.0 (CanDecodeVideo, Video.state/position/errorCode,
ECP), Hello World (Development Application Installer y app.mk), Multi Live
Channel (Video y cambio de selección), Maestro 0.72.0 (suites de unidades
y componentes), y Playlet 0.48.11 (ECP vs. estado interno de reproductor,
pruebas de transporte y adversariales). No se copió código ni se
incorporaron sus dependencias. SDK moderno rk sirve como referencia
operativa; no es dependencia. WebDriver no se adopta: Roku anunció fin
de soporte el 31-ene-2027.

- [ECP oficial para desarrollo](https://developer.roku.com/dev/docs/external-control-api)
- [Consola de desarrollo](https://developer.roku.com/dev/docs/debugging)
- [Development Application Installer](https://developer.roku.com/dev/docs/developer-setup)
- [Método de instalación en muestra oficial](https://github.com/rokudev/trickplay-samples/blob/master/app.mk)
- [Deprecaciones de Roku](https://developer.roku.com/dev/docs/deprecated-apis)

## Roku-only 0005: seguimiento de C06

La campaña preliminar de 0005 informó 3 PASS, 5 FAIL y 3 NOT_RUN.
No identificó los casos individuales de ese total. El arranque informado
no completa RO-01. Los síntomas de Vivo y cambio de canal no asignan
un resultado individual a RO-04. El mosaico ausente bloquea la reapertura
**desde el menú** y no demuestra desinstalación; no se suman esos
criterios a los once resultados. Tampoco se hereda la reapertura ECP
observada en 0004. No vuelva a instalar ni inicie otra campaña completa.

**Contraste acotado, sólo bajo control de Dirección y sobre la versión ya
instalada:**

| Observación | Qué anotar por separado |
| --- | --- |
| Vivo, una fuente autorizada de referencia y una que mostró la falla | Primer cuadro visible, primer audio audible, intervalo observado y si hubo interrupción; el estado o la posición de Video no sustituyen cuadro ni audio. |
| Un cambio manual de canal | Tiempo relativo de la acción, intento posterior, primer cuadro/audio o interrupción; no clasificar cambios manuales como reintentos automáticos. |
| VOD AVC conocido | Apertura, inicio, continuidad, pausa/reanudación y búsqueda cuando el escenario lo permita. Si no consta el material, dejar pendiente; no transferir el resultado de Vivo. |
| Home, fuera de una reproducción | Primer plano antes/después, mosaico visible/ausente, presencia del slot si puede observarse, reapertura desde el menú o vía alternativa por separado. HTTP 403 no es borrado. |
| Autonomía | Sesión y catálogo en dispositivo, reproducción con la computadora apagada y una fuente que no dependa de ella. No usar el servidor de un fixture ni el monitor de PC para acreditar independencia. |

El contraste local puede compartir una fuente HLS sintética entre Vivo y
VOD para observar selección y entrega al reproductor. Respuesta HTTP,
ventana con segmentos, orden de arranque, estado playing y continuidad
audiovisual son criterios distintos. Las correcciones locales posteriores
no estaban en el 0005 que ejecutó Dirección y no prueban su causa física.
Use sólo marcas relativas y descriptores genéricos; no devuelva identidad
del medio, datos de cuenta, IP, medios ni consola sin depurar.

## Roku-only 0004: separar Home, slot y reproducción Live

Ejemplo conservado únicamente para reconstruir la cualificación histórica
de 0004 (2.0.54). 0003 y el perfil instrumentado 2.0.53 son antecedentes;
no reinstale ninguna de esas versiones para continuar C06.

    $zip = Read-Host 'Ruta local del ZIP 0004'
    $env:XPR_ROKU_IP = Read-Host 'IPv4 privada del Roku de prueba'
    $run = Join-Path $env:TEMP ("xpr-0004-live-home-" + [guid]::NewGuid())
    py -3 -B .\tests\roku\native\run_native.py monitor --archive "$zip" --version 2.0.54 --observe-slot --seconds 180 --out "$run"

Dirección confirmó que el instalador sigue mostrando 0004 después de
Home, aunque la ficha no se ve. La pérdida del paquete no explica el
episodio. El monitor sigue siendo de sólo lectura; compare primero el
ciclo Home sin reproducción para no confundirlo con un error de Video.

1. Abra 0004 y deje el catálogo en primer plano. Dentro de la ventana del
   monitor, seleccione un canal autorizado y anote el segundo relativo
   del intento, si hubo primer cuadro y si el audio fue audible. No anote
   el nombre del canal, la URL ni los datos de la cuenta.
2. Oprima **Home** una vez. Anote el segundo y si la ficha sigue visible;
   revise también el final de la cuadrícula. La documentación de
   [modo desarrollador de Roku](https://developer.roku.com/dev/docs/developer-setup)
   señala que el canal de desarrollo se muestra al final por omisión.
3. Si la ficha aparece, reabra desde ella. Si falta, registre que esa
   vía está bloqueada; verifique en el instalador sólo si el slot
   sigue ocupado, **sin subir, borrar ni reinstalar**. Si se autoriza un
   relanzamiento independiente de la ficha, úselo como observación
   separada. Si Dirección decide usar ECP, ejecute el relanzamiento una
   sola vez en otra consola local y compruebe después, en el monitor, la
   versión en primer plano. HTTP 200/204 sólo acredita la respuesta al
   comando, no que el Roku haya mostrado la aplicación:

       $url = "http://${env:XPR_ROKU_IP}:8060/launch/dev"
       (Invoke-WebRequest -Method Post -Uri "$url" -TimeoutSec 4).StatusCode

   Registre si volvió al catálogo sin pedir datos; no provoque
   vencimientos, borre el registro o escriba credenciales para esta prueba.

`foreground`, `dev_slot` y `player` proceden de consultas ECP
separadas. `not_listed` significa sólo que un listado válido no incluyó
`dev`; no prueba borrado. Un HTTP 403, timeout o XML no esperado queda
`unavailable`, nunca `not_listed`. Un fallo de media-player no cambia
la observación de primer plano. La salida conserva exclusivamente
estados, formatos, posiciones y códigos permitidos; la salida de
consola original no se guarda. El monitor no envía comandos, no concede
PASS y funciona aunque un endpoint falle inicialmente.

Referencia: [consultas ECP de Roku](https://developer.roku.com/dev/docs/rsg-sdk-mcp-ecp)
y [nodo Video](https://developer.roku.com/dev/docs/video). Un intento
`live_play_intent` sólo demuestra la orden al nodo Video; un
`live_player_event` y el avance de posición son observaciones distintas.
El formato HLS no identifica un códec ni la causa de una falla. Los
resultados de Home tampoco acreditan reutilización o renovación de
sesión; anote estos criterios por separado. Devuelva sólo `results.json`
y sus observaciones depuradas.

### Pantalla negra después del primer cuadro

Dirección observó que 0004 abre por ECP sin reinstalación y reutiliza la
sesión sin pedir credenciales. En un canal hubo imagen y audio iniciales
y, segundos después, pantalla negra. La renovación no se calificó.

Con la app ya abierta, ejecute el monitor sin automatizar el cambio de
canal. Anote el tiempo relativo del primer cuadro, del último audio
audible y de la pantalla negra; si es posible, observe muestras antes y
después del fallo. Registre si la app siguió en primer plano y si la
posición avanzó durante la pantalla negra. No infiera un código cuando
el campo no esté disponible:

| Patrón observado | Alcance |
| --- | --- |
| `playing` con avance durante pantalla negra | La posición avanza; no prueba cuadro visible ni sonido. |
| `buffering` o posición estancada | Señal para contrastar transferencia o fuente, no diagnóstico de red. |
| `stopped`, `closed` o `error` | Registrar orden relativo y código, si se conoce; no confundir con cambio de canal. |
| Falla de `query/media-player` | Límite de observabilidad ECP. No es respuesta del proveedor. |

Para contrastar recuperación, use un canal de prueba autorizado y
registre si vuelve espontáneamente o sólo al cambiar y volver. No
reinstale ni altere la cuenta. El probe local conserva una ventana
previa durante respuestas vacías y verifica que una ventana posterior
agrega sólo el segmento nuevo. Usa transporte simulado: no valida
descarga sostenida ni vigencia de fuentes del Roku físico.

El monitor agrega `playback_windows`, con inicio y fin de las muestras,
conteo de avances y posición constante observada, y `console_timeline`,
con tiempo relativo de marcas depuradas. Las ventanas se cortan ante
pérdida de observación. Véase [evaluación de referencias](engineering-references.md)
para los límites de ECP, RTA y Roku Debug; no se requiere instalar ninguna
de esas dos herramientas.
