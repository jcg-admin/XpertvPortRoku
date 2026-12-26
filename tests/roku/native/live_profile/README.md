# C06: perfil temporal BrightScript sobre Roku-only 0004

**No instalado, no empaquetado y no es 0005.** Dirección debe autorizar una
instalación física. El monitoreo de `1805b0e` informó 33 muestras: 25
con la app al frente y 8 no disponibles; entre las 25 consultas de media
hubo 23 HTTP 403 y 2 fallas de transporte. No se observó estado del nodo.
La matriz física de 0004 conserva su adjudicación anterior.

## Qué permite la consola de 0004 sin cambios

Se verificaron procedencia y SHA-256 del ZIP oficial
`644a09c7e622588ace8fd47437b9d33d27b432af596f3f531a7cd3915416e380`
(69 miembros, commit de origen `2085da3`). En
`components/5ac93.brs`, `PlayUrl` imprime intención y
`OnVideoState` imprime `playing` o `error`, con código en el segundo
caso. Se observan `state` y `position` internamente, pero el
`OnPosition` existente no ofrece una cronología Live compuesta por
posición, buffering, descargas y ciclo de vida. Consola sirve para
contrastar el inicio/error y excepciones reconocibles; no es evidencia
suficiente para diagnosticar la continuidad de Vivo. Las marcas anteriores
también pueden preceder al filtro de eventos de sesión, así que no se les
atribuye automáticamente pertenencia a la selección vigente.

`monitor --console-only` no consulta ECP ni abre o instala el canal.
En modo mixto, un 403 suspende el endpoint de media o listado al que
corresponde hasta la siguiente ejecución del monitor. Primer plano y
consola siguen independientes. Ejemplo en PowerShell con la app intacta:

    $env:XPR_ROKU_IP = Read-Host 'IPv4 privada del Roku de prueba'
    $zip = Read-Host 'Ruta del ZIP exacto 0004'
    $out = Join-Path $env:TEMP ("xpr-console-" + [guid]::NewGuid())
    py -3 -B .\tests\roku\native\run_native.py monitor --archive "$zip" --version 2.0.54 --console-only --seconds 90 --out "$out"

## Perfil temporal evaluado

`evaluate_live_profile.py ZIP BSC BRS` verifica los 69 miembros y los
recibos Git. Compila una copia efímera con sólo dos anclas añadidas y
el observador anexado a `components/5ac93.brs`. BrighterScript 0.73.9
valida el conjunto; brs 0.45.0 ejecuta el oráculo puro en BrightScript.
La copia se destruye y no se genera un ZIP. No hay cambios en las fuentes
productivas, compilador fijado o BLD07.

- Los callbacks SceneGraph leen estado, posición, origen por número de
  intento, visibilidad, porcentaje/underrun y, cuando existe el campo,
  resultado y secuencia de `downloadedSegment`. Inicio de intento o
  discrepancia no heredan estado del intento anterior. No se prueba
  propiedad de eventos tardíos con estado idéntico en el mismo Video.
- El muestreo a 1 s captura una posición constante aunque no se emita
  otra transición. Se limita por intento a 90 s y a 180 marcas,
  incluyendo la marca de corte. Ocultar desarma la prueba. No se modifican `control`, contenidos ni decisiones de recuperación del Video.
- El reporte externo acepta únicamente campos enumerados y números
  acotados. No se copia ningún objeto SceneGraph completo, URL, título,
  cuenta, token, identificador ni texto de error. Excepción BrightScript
  es una categoría aparte del código numérico de Video. No se usa un
  depurador que suspenda la reproducción.

## Campaña física, para autorizar aparte

| Prueba | Ejecución y evidencia requerida |
| --- | --- |
| Estado y continuidad | Una fuente sintética autorizada y una fuente de prueba Live aprobada. Dirección marca primer cuadro, último audio y pantalla negra según observación. Cotejar `state`, posición y código; avance o descarga no prueban imagen ni audio. |
| Buffer y recuperación | En fuente controlada, provocar una espera breve y restaurarla. Distinguir buffering inicial, rebuffer y salida mediante marcas de Video, porcentajes y descargas, sin atribuirlo al episodio original. |
| Cambio de fuente/tardíos | Dos intentos sucesivos con fuente controlada, provocar respuesta tardía de la primera. Comprobar marcas de inicio y discrepancias. Sin procedencia inequívoca de un evento en el mismo nodo, criterio REVIEW. |
| Ciclo de vida | Contrastar cerrar reproductor, volver a Vivo y salir a Home. La visibilidad del reproductor, la app al frente, el listado y el paquete instalado son señales distintas. No repetir instalación para medirlo. |

Para una instalación autorizada, obtener recibo separado del perfil, con
revisión 0004, diff del único miembro, huellas, nombre diagnóstico y
plan de reversión. Ejecutar primero con un canal sintético, después con el
caso físico aprobado. Ningún resultado del laboratorio se usa como PASS físico.

## Referencias

Se cotejaron las 20 entradas de Library; cinco nuevas evaluadas en
`../engineering-references.md` y quince con inventario del trabajo
previo de catálogo. La selección del perfil toma: oráculos acotados
y asincronía de Rooibos; resultado explícito por caso del Roku Unit
Testing Framework; separación emulador/dispositivo del brs-testbed;
observación dirigida de RTA y distinción entre excepción y estado de
Roku Debug. No se adoptan sus dependencias ni sus agentes de dispositivo.
La documentación primaria de [Roku Video](https://developer.roku.com/dev/docs/video)
define los campos y la [guía de depuración](https://developer.roku.com/dev/docs/debugging-best-practices)
distingue consola, errores y suspensión del depurador.

## Paquete de ingeniería opcional (disposición posterior)

Para preparar un ZIP diferenciado, `evaluate_live_profile.py` acepta
`--output XuperTV-Roku-0004-LAB-C06.zip` y produce un recibo reproducible.
Este modo cambia sólo `manifest` (nombre LAB y versión **2.0.154**) y
`components/5ac93.brs` respecto al 0004 original. No incorpora código
productivo nuevo, BLD07, RTA, Debug ni dependencias Node al canal.
`0004 (2.0.54)` continúa siendo la referencia productiva y de reversión.
`installed=false` y todos los casos físicos siguen **NOT_RUN** hasta
autorización local. El modo sin `--output` conserva el flujo no empaquetado.

Herramientas externas fijadas y pruebas aisladas:
[`engineering_tools`](../engineering_tools/README.md).

Después de recibir y autorizar la instalación, compruebe primero el
paquete sin contactar el Roku:

    py -3 -B .\tests\roku\native\run_native.py verify --archive "$lab" --version 2.0.154

Tras el sideload **manual a cargo de Dirección** y sólo en el Roku de
laboratorio, use `monitor --console-only --archive "$lab" --version 2.0.154
--seconds 90 --out "$out"` y capture las marcas visuales y de audio junto
con `results.json`. El monitor no instala ni confirma la versión en el
dispositivo en modo consola: Dirección debe confirmar que está ejecutando
LAB C06 2.0.154. No use su monitor durante la verificación de autonomía
con la computadora apagada. Para revertir use el ZIP original 2.0.54
verificado, no borre el registro ni actualice BLD07.

## Comprobar la traza después de la ejecución supervisada

    py -3 -B .\tests\roku\native\verify_live_trace.py "$out\results.json"

Esta revisión offline coteja el expediente con el recibo de LAB C06 y
verifica el orden, el inicio, el final y el presupuesto de marcas de cada
intento. Use un expediente separado por ejecución del canal; si vuelve a
abrir la aplicación, inicie otro monitor. Conserve como incertidumbre
una consola desconectada, una traza parcial o un intento retirado antes
de su marca terminal. `review_incomplete_trace` no significa que falló
la reproducción. Incluso `bounded_trace_observed` no prueba el ZIP
instalado ni el audio, la imagen o la continuidad física. La observación
directa de Dirección y el resultado del Roku son necesarios para adjudicar.

En `monitor.console`, `elapsed_ms` de `live_probe` es relativo al
inicio del intento. En `monitor.console_timeline`, `elapsed_ms` para
esas marcas sigue siendo relativo al intento y `monitor_elapsed_ms`
es relativo al inicio de la captura. Use el reloj de captura para
cotejar el segundo del primer cuadro, último audio o pantalla negra.

### Si hay imagen y audio pero no hay consola

Un intervalo observado directamente no es un PASS automatizado. El
monitor guarda el expediente aunque falle la captura y distingue:

- Código de salida `2`: no se estableció la conexión. Se conserva el
  motivo de transporte saneado si está disponible (`connect_timeout`,
  `connect_refused` o `connect_unavailable`).
- Código `3`: conexión sin eventos saneados, pérdida de conexión o
  interrupción. Se conserva lo capturado y el diagnóstico JUnit queda
  **omitido**, no aprobado. No se reconecta dentro de la misma captura.
- Código `0`: captura con eventos, sin afirmar reproducción ni identidad
  instalada por sí sola. No añade casos físicos a JUnit.

El modo monitor abre un solo lector de 8085 y no hace una conexión
preliminar a ese puerto. La [documentación de Roku](https://developer.roku.com/dev/docs/rsg-sdk-standing-docs-runtime-and-debugging-rk-logs)
indica que el dispositivo admite una conexión por puerto. Antes de una
captura nueva, cierra otros clientes de consola tuyos, si los hay. No
interrumpas una sesión ajena ni reinstales el canal por una falla de captura.
La limitación es una explicación posible, no comprobada en el episodio
de Dirección.
