# C06: cualificación permanente del canal completo Roku-only

**Estado:** herramientas verificadas localmente; ejecución física a cargo de
Dirección. Roku-only 0003 (2.0.52) sigue siendo el candidato vigente. 0001 y
0002 son históricos; 0002 se retira de cualificación activa. RO-14 sigue
pendiente en la campaña vigente, no se vuelve a ejecutar sobre 0002.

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
