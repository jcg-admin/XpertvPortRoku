# C06 / 0004: referencias para aislar la interrupción audiovisual

**Decisión:** mantener 0004 instalado. Python sigue siendo el orquestador
externo y BrightScript el lenguaje productivo. Ninguna referencia se instala,
se ejecuta o se incorpora como dependencia. La compatibilidad física no se
ha cualificado. Los estados de la matriz y la causa de la pantalla negra no
cambian por este análisis.

## Comparación de herramientas

| Referencia | Utilidad | Límite y decisión |
| --- | --- | --- |
| Roku Test Automation 3.0.0-alpha.5 | El componente de dispositivo permite `getValue`, `getValues`, `getNodesInfo` y espera por cambio mediante `onFieldChangeOnce`. Es apto para contrastar una secuencia de estados o visibilidad cuando hay instrumentación en la aplicación. | Inspeccionar el árbol completo requiere incorporar e inicializar su componente en un paquete de pruebas. No existe ese componente en 0004. La comprobación de instalación o `launch` vía ECP no sustituye el juicio sobre la ficha de Home. No copiar componentes, habilitar mutaciones ni usarlo como reemplazo de Python. |
| Roku Debug 0.24.9 | El adaptador DAP separa eventos de compilación, suspensión y excepción; puede exponer mensajes y frames con correspondencia de código fuente. | La ruta `launchRequest` prepara y despliega el paquete; la excepción puede suspender la ejecución y variar el comportamiento temporal. No usarla para observar 0004 intacto. Si un laboratorio autorizado la necesita, preservar procedencia y correr en una sesión aparte, sin exportar variables, URLs ni valores de autenticación. |
| Roku Deploy 3.18.5 | Referencia para separar disponibilidad, instalación y lanzamiento. | No satisface `4.0.0-alpha.10`. El instalador nativo Python conserva consentimiento local, comprobación del ZIP, un solo POST y confirmación posterior por separado. No automatizar instalación en el monitor. |
| BrighterScript 0.73.10 | Referencia compatible con el rango declarado de Roku Debug. | No reemplaza 0.73.9 validado para los perfiles vigentes; la compatibilidad del compilador no queda demostrada por semver. |
| VS Code BrightScript Language 3.0.1 | Referencia para diagnóstico interactivo en IDE. | Declara VS Code ^1.81.0, e incorpora rangos de RTA y Roku Deploy alfa. No es un sustituto transparente de las herramientas operativas. No instalar la extensión para esta investigación. |

En los tarballs revisados, RTA declara `roku-deploy ^4.0.0-alpha.10`;
Roku Debug declara `roku-deploy 4.0.0-alpha.10`,
`brighterscript ^0.73.10` y `@vscode/debugadapter ^1.68.0`/
`@vscode/debugprotocol ^1.68.0`. Ambos carecen de una exigencia Node
explícita en `engines`. Una futura cualificación debe fijar el árbol
resuelto y el runtime, validar un canal sintético de laboratorio y
confirmar que no se hacen sustituciones, cambios de debugger o guardados
de información sensible fuera de la prueba. No se presupone compatibilidad
del transitorio alfa por haber descargado Deploy 3.18.5.

## Contraste con el código existente

- Playlet 0.48.11, `PlaybackTelemetry.bs` y `LoadBufferSpinner.bs`,
  separa carga inicial, rebuffer y recuperación. El monitor externo
  agrupa **muestras** de estado, sin equipararlas a eventos continuos.
- Emby, `source/VideoPlayer.brs`, separa espera de buffering y fallo
  de reproducción con respaldo. En XuperTV deben distinguirse el último
  segmento aceptado, una respuesta vacía y los estados posteriores del nodo.
- VideoPlayer, `components/VideoScene.brs`, distingue el resultado de las
  tareas de contenido y registro de la presentación. Ver catálogo o
  recuperar sesión no explica la continuidad de Video.
- SGDEX, `extensions/SGDEX/Views/VideoView/VideoView.brs`, separa
  contenido, control y cierre de la vista. Una posición que avanza
  no prueba que el reproductor siga visible o que se oiga audio.
- Maestro 0.72.0 documenta generación de archivos por el plugin; se
  mantiene como referencia de organización de código, no como ejecutor
  importable ni sustituto de los observadores de la aplicación.

## Datos que puede recoger 0004 intacto

1. `query/media-player`: estado, posición, formatos y código numérico si
   el Roku los devuelve. Con el monitor, `playback_windows` divide los
   estados observados y se corta cuando ECP no deja observar. Una serie
   de muestras iguales no demuestra por sí sola que la imagen esté negra.
2. `console_timeline`: alinea marcas saneadas de consola al mismo reloj
   relativo, incluidas categorías de excepción de BrightScript presentes
   en el flujo. No conserva el texto de la excepción, un stack ni valores.
   Ausencia de una marca no demuestra ausencia de excepción.
3. `query/active-app` mide primer plano, `query/apps` informa listado
   y el instalador acredita el paquete. La ficha de Home se verifica
   visualmente y la reapertura ECP se anota aparte. 403/timeout significa
   consulta no disponible, no desinstalación.
4. Para el intento de Vivo registre el segundo de primer cuadro/audio,
   el de pantalla negra y si sigue en primer plano. Compare esos tiempos
   con muestras y consola. Si falta el tramo crítico, registre REVIEW;
   no infiera segmentos, fallo HEVC, autenticación ni conectividad.

Si con este contraste aún falta el evento, una futura instrumentación
BrightScript dedicada puede observar `state`, `position` y
`bufferingStatus` y emitir sólo fase, tiempo relativo y código de error.
Antes de usarla debe existir una hipótesis discriminante y aprobación
para reemplazar un canal de laboratorio. No se genera otro ZIP ahora.
No tome `query/media-player` como acceso a campos nativos arbitrarios.

Fuentes de contraste adicionales: [Video de Roku](https://developer.roku.com/dev/docs/video),
[depuración de Roku](https://developer.roku.com/dev/docs/debugging-best-practices),
[consultas ECP](https://developer.roku.com/dev/docs/rsg-sdk-mcp-ecp),
[RTA de RokuCommunity](https://github.com/rokucommunity/roku-test-automation)
y [Roku Debug](https://github.com/rokucommunity/roku-debug). Para versiones
y API se usaron los artefactos de Library, no el HEAD público.

## Identidad de los cinco ingresos

```text
effe8aed400b2d8f7867ccbc9240b85619c7989a7d3be61e49af5f4e4943e0a5  brighterscript-0.73.10.tar.gz
ac7c69bbae3b733dfe002a65255e5be820a41cb4c20a3f4773e955230cdad92a  roku-debug-0.24.9.tar.gz
840eb2d8f07b500f369cee99c2440ceed34507f5a4689a36e7c6713dacd85bb5  roku-deploy-3.18.5.tar.gz
426277b0e16934de3e9187457a379260a203fb488758bdf8d79f47c7a0f5dd74  roku-test-automation-3.0.0-alpha.5.tar.gz
cb5f4c380243f82d1a3e85301cac074d46e525968d0235c663df41e447a9f04f  vscode-brightscript-language-3.0.1.tar.gz
```

## Actualización aplicable al Sprint Goal (27 de diciembre)

La decisión sobre 0004 de la sección histórica no cambia la referencia
física vigente: 0006. Se recuperaron doce archivos de
[Library/Roku/References](https://chatgpt.com/library/d/6b1fa7965b1c81919d0b55d3b555a2f3)
y se registraron sus SHA-256 en la evidencia
`coord-roku-reference-navigation/library-reference-sha256.txt`. Son
referencias de ingeniería, no entradas de construcción.

| Referencia | Patrón observado y aplicación |
| --- | --- |
| dev-doc-v2.0 | El contrato de `ifDeviceInfo.CanDecodeVideo` devuelve un veredicto y puede ofrecer un formato alternativo. Una sugerencia de AVC no convierte en positivo el rechazo de HEVC. El nuevo arnés comprueba aceptación, rechazo y desconocido por separado con dobles. |
| Hello World | `source/source/Main.brs:3,11–17` separa crear la pantalla, asignar el puerto y mostrarla. El ejemplo de instalación no se ejecutó ni se adopta como dependencia. |
| Multi Live Channel | `components/HomeScene.brs:26–36,55–59,83` separa la tarea de catálogo y el foco de lista/reproductor; asigna el contenido al nodo Video. El control de navegación del canal comprueba volver a pedir la categoría seleccionada, no mostrar filas de otra. No se adopta publicidad. |
| Playlet | `playlet-lib/src/components/VideoPlayer/VideoPlayer.bs:177–204,314–333` distingue el trabajo vigente y los eventos del reproductor anterior. No resuelve por sí solo eventos sin identidad del canal. |
| Maestro | `src/source/tests/BaseTestSuite.spec.bs:12–28,42` prepara nodos y ámbito de prueba independientemente. Patrón para dobles pequeños; no se adopta Rooibos alfa. |
| Datadog Roku SDK | `test/source/tests/core/Test__WriterTask.bs:13–24,29–40` comprueba efectos y casos sin cambios. No se implementó telemetría externa ni se instaló el SDK. |
| VideoPlayer de Roku | `components/SpringBoard.brs:54–70` asigna formato y contenido antes de ordenar reproducción; el observador de estado se registra aparte. Ordenar play no acredita primer cuadro. |
| Emby | `source/VideoMetadata.brs:129–131` y `source/capabilities.brs` distinguen DirectPlay de rutas con procesamiento. No se importan perfiles ni políticas de servidor. |
| SGDEX | ContentManager controla la carga y su cancelación; ViewManager restaura el foco. Se conserva como referencia, no como dependencia. |
| Dolby Audio Sample | El README describe muestras por protocolo. Se inventariaron sin reproducirlas; para audio se mantienen fixtures sintéticos separados. |

Los archivos de SDK Development Guide y Unit Testing Framework sólo
se inventariaron en esta tanda. [Roku anuncia](https://developer.roku.com/dev/docs/deprecated-apis)
fin de soporte de Automated App Testing, SGDEX y Unit Testing Framework
el **31 de enero de 2027**. WebDriver no es un cimiento del sprint y
este cambio no retira las pruebas BrightScript ni el seguimiento por ECP.

### Separación de evidencias

- **Local:** ejecutar BrightScript productivo con dobles para el resultado
  real del SDK, política de variantes y propiedad de eventos. HTTP de
  loopback confirma transferencia; la decodificación en la computadora
  de pruebas no acredita la reproducción en Roku.
- **Roku físico (pendiente de autorización):** comprobar veredicto de
  `CanDecodeVideo` por dispositivo y formato, cuadro y audio reproducidos,
  estado, posición, error de Video, recuperación, foco, acceso al catálogo
  y autonomía con computadora apagada. Las herramientas externas sólo
  instalan, inician, observan o recolectan; no sustituyen estos casos.
- **HLS mixto:** el flujo actual delega el máster original a Video; sólo
  selecciona variantes de fuentes VOD que la aplicación conoce. El
  selector de los parches 0003 es histórico y no se cuenta como activo.
  Para elegir una variante HLS en el canal hay que conocer la URL efectiva
  del manifiesto y preservar grupos de audio y subtítulos; la sonda actual
  sólo devuelve el cuerpo. Sin esa evidencia, no derivar una URL relativa
  contra un origen supuesto. No habilitar transcodificación para dar por
  resuelta la ausencia de soporte HEVC.

### Controles concretos de ciclo de vida

- **Emby, copia archivada:** `source/capabilities.brs:35–46,51–75`
  comprueba el modelo `4400` y amplía variables para HEVC y VP9, pero
  los perfiles MP4 y MKV de esos bloques escriben el códec fijo en vez
  de usar las variables. No generalizar esto a versiones posteriores,
  ni usar ese modelo como regla de compatibilidad de XuperTV.
- **Rooibos 6.0.0-alpha.59:** en el `package.json` archivado, las
  dependencias de BrighterScript y Roku Deploy son versiones alfa.
  `NodeSuiteCleanup.spec.bs` separa dos comprobaciones de liberación de
  nodos; `SuiteTimeouts.spec.bs` asigna límites al caso y a la suite.
  Tomamos esos criterios para pruebas dirigidas sobre dueños retirados
  y tiempo acotado. No se cambió la cadena de herramientas de XPR.
- **Unit Testing Framework:** `samples/RSGTestsExample/source/main.brs:27–28`
  combina modo desarrollador con `RunTests=true`. Es un patrón para una
  futura entrada de pruebas separada si se autoriza; no se añade un
  interruptor de pruebas al canal productivo ni se incorpora el framework.
- **VideoPlayer:** el ejemplo de SpringBoard separa duración, posición y
  orden de reproducción del nodo. Se comprobó que reanudar una fuente VOD
  más corta no pide un salto fuera de rango y que no repite el salto.
  Con SRT inventado, se comprobó el subtítulo antes y después de buscar
  dentro del video; no se reutilizaron los subtítulos de la muestra.
- **Network Benchmark:** `src/source/commands/NetworkBenchmarkCommand.brs:26–35,64–66`
  registra inicio y final por solicitud. Separar éxito y latencia de
  cada servicio, no inferir Portal o CDN a partir de una señal genérica
  de enlace. No se ejecutó tráfico de la muestra.
- **SDK Development Guide y SGDEX:** RowList, Video y restauración de
  foco son patrones, no dependencias. La navegación de Vivo vuelve a
  las categorías cuando los canales previos ya no son vigentes.
  `brs-testbed-master.zip` se recuperó e inventarió sin ejecutar código.

Los resultados de esta tanda ejercen rutinas productivas, con dobles
para nodos y transporte. Aún no demuestran el orden real de callbacks
ni la liberación de nodos en el dispositivo. Ningún ejemplo de pruebas
se instaló ni sustituye 0006.

### Contrato de capacidad y ruta: contraste con Emby

En la copia archivada, `source/appMain.brs:44,72,93,102` lee versión y
modelo; `source/capabilities.brs:35–46,51–75` usa el modelo en perfiles
que luego emiten un valor fijo. `source/VideoMetadata.brs:129–141` distingue
DirectPlay, DirectStream y Transcode por datos del servidor; `source/VideoPlayer.brs:211–217`
consume esa decisión. El principio aprovechable es distinguir las
decisiones, no copiar el modelo ni hacer depender Roku de un servidor.

En XuperTV, el veredicto del
[SDK de Roku](https://developer.roku.com/dev/docs/ifdeviceinfo)
vale para los parámetros pedidos; una resolución alternativa no
constituye aceptación de la resolución original. La preferencia UHD
de VOD se limita al perfil HEVC probado y no favorece AVC UHD por
similitud de dispositivo. La puntuación de reproducción directa no
consulta Bridge. Una lista de metadatos que mezcla familias queda sin
códec único; el agotamiento de orígenes se conserva como fallo directo,
sin activar el complemento. Un fallo clasificado de formato todavía
permite la opción explícitamente configurada. Las pruebas de estos
flujos usan dobles, no contenidos del CDN, ni reproducción en el
dispositivo, ni el selector interno de un máster HLS mixto.

### Ciclo de vida del reproductor: contraste con SGDEX

En el archivo `extensions/SGDEX/Views/VideoView/VideoView.brs`,
`CreateVideoNode` (:102–124) registra observadores de estado, duración
y posición. `ClearVideoNode` (:126–141) los quita antes de detener,
limpiar contenido y retirar el nodo. La precarga (:144–151) se
condiciona al estado; los marcadores (:569–581) tienen un manejador
opcional. SGDEX no recrea el nodo en todos los cambios de contenido.

El contrato local de XuperTV revoca la propiedad de la tarea o
temporizador antes de quitar observadores y enviar STOP. Se comprobó
al sustituir un proxy Vivo, al detener la reproducción, al apagar
subtítulos y al volver de un episodio a la ficha de serie. En estos
ensayos se provocó la entrega del callback del dueño retirado con
dobles; eso prueba el efecto de la guarda, no el orden temporal
de ejecución de SceneGraph en el dispositivo.

El nodo `Video` de XuperTV sigue montado y se reutiliza. Un emisor
distinto permite descartar avisos por identidad; cuando dos intentos
comparten un nodo, un valor igual no identifica al productor. Las
guardas actuales de fase, contenido y valor no prueban ese origen.
Queda comparar explícitamente ambos casos y verificar en hardware
el costo y comportamiento de renovar el nodo cuando se necesite.
No se añadió precarga, dependencia de SGDEX ni una nueva ruta de
persistencia de marcadores.

### Segunda tanda: comprobar el emisor del estado Video

El callback productivo de `state` ahora exige que el emisor sea el
`Video` activo, antes de aplicar búsqueda, publicar estado o iniciar
recuperación. La regresión captura dos nodos distintos con el mismo
dato y no permite que el anterior consuma el seek ni publique error.
También se desconectan temporizador VOD y sonda de duración al retirarlos;
si una guía cerrada deja filas anteriores visibles en memoria, su lista
no puede disparar una sintonización mientras el catálogo no esté listo.

Queda la transición de dos intentos con el **mismo nodo**. Roku
[documenta el contexto de observación](https://developer.roku.com/dev/docs/rosgnodeevent):
`GetInfo()` devuelve los valores de campos solicitados al cambiar el
campo observado. Podría ayudar con avisos que quedaron en cola antes
de instalar la fuente nueva, pero no demuestra quién produjo un cambio
si el decodificador anterior todavía escribe en el Video reutilizado.
No se usa un contador leído al entregar el evento como prueba de origen.

Para contrastar con SGDEX, el siguiente control de renovación del nodo
debe recrearlo sólo en una transición delimitada, por ejemplo al
reintentar VOD directo después de un fallo terminal. Mantener el
contenedor recortado, geometría y overlays; reconstruir los cinco
observadores y agente HTTP, no copiar duración, posición, formatos ni
pistas leídas del anterior. Exigir un solo `play`, rechazo de avisos
idénticos del anterior y aceptación del emisor nuevo. La precarga y los
marcadores se prueban por separado; no cambiar red, audio o subtítulos
por implicación. Liberación real y costo de cambio siguen pendientes de
cualificación física. No se habilitó una recreación general del nodo.

### Renovación acotada del nodo tras estado terminal

Al iniciar VOD directo tras error o fin, con padre válido y sin Bridge,
proxy TS, subtítulos, pista manual ni salto pendiente, el reproductor
intenta reemplazar el nodo en su mismo índice. Usa el
[`ReplaceChild` de SceneGraph](https://developer.roku.com/dev/docs/ifsgnodechildren):
primero invalida al dueño anterior y separa sus observadores. Si el
montaje falla, restaura el dueño y las cinco suscripciones, sin añadir
un segundo Video. Si pasa, conserva la geometría, detiene y limpia
el nodo anterior y registra únicamente al nuevo. PlayUrl sigue
preparando una sola fuente y emite una orden `play`.

Calidad reprodujo por separado la falla de la versión que ignoraba
`RemoveChild=false`, y verificó que ya no se repite con el reemplazo
comprobado. La prueba integrada llama a PlayUrl y OnVideoState: dos
emisores con `playing` igual no tienen el mismo efecto. Con rechazo del
reemplazo se reutiliza el nodo; la distinción por identidad no cubre
ese flujo. Las pruebas usan dobles. No acreditan liberación de decoder,
orden temporal de SceneGraph ni renderizado en el Roku.

### Próximos encargos acotados y evidencia exigida

Los siguientes casos se proponen para verificación independiente; no son
resultados ni autorizan una ejecución nativa.

- **Video (Roku Engineering, verificación de Quality).** En SGDEX,
  `extensions/SGDEX/Views/VideoView/VideoView.brs:102–141` crea el nodo
  y retira observadores antes de detenerlo y separarlo; en :240–255 lo
  recrea para algunas transiciones, no para todas. Para XuperTV se
  propone renovar sólo al reintentar VOD directo tras error con el
  mismo título y contexto de serie, manteniendo las guardas existentes.
  Comparar reintento elegible, fin normal y título nuevo; estos dos
  últimos deben reutilizar. Comprobar un solo `play`, que A no altere B
  con valores iguales y que los avisos legítimos de B sí se apliquen.
  Si falla el reemplazo o se reutiliza el mismo nodo, no se demuestra
  la procedencia de dos valores escalares iguales.
- **Audio (Roku Engineering, verificación de Quality).** El ejemplo
  Dolby `components/HomeScene.brs:56–64,85–86` consulta la capacidad
  E-AC-3, advierte y separa esa decisión de la orden de reproducción.
  Probar sólo que la lista de pistas anterior no cambie selección ni
  interfaz antes de instalar la nueva fuente VOD y que la lista vigente
  sí se procese después. No incorporar `CanDecodeAudio` sin evidencia
  fiable de su alcance; capacidad declarada no equivale a audibilidad.
- **Red (Roku Engineering, verificación de Quality).** Network Benchmark
  `src/source/commands/NetworkBenchmarkCommand.brs:5,17–19,39–60,67–77`
  separa resultados de red y servicio por solicitud y retira sus
  escuchas. Verificar que un aviso ajeno en el puerto dedicado no
  complete la transferencia activa y que el intento incompleto se
  cancele al salir. Un evento del puerto no demuestra acceso a
  Internet ni recuperación de Portal o del origen multimedia.

Se emplean fuentes verificadas de Library como referencias, sin copiar
código o dependencias. Las comprobaciones nativas de estos casos
siguen `NOT_RUN`; los dobles no acreditan orden de SceneGraph, audio
audible, liberación del decoder ni conectividad del dispositivo.

#### Resultado local de la ronda

La renovación quedó limitada a un error del mismo título y serie
cuando vuelve a entrar una ruta directa elegible. El fin normal y el
título distinto no recrean Video. La prueba de montaje conservó X/Y,
ancho, alto y el orden entre hermanos; comprobó también que el doble
retira suscripciones y que un reemplazo rechazado restaura las cinco.
La prueba de flujo conduce un error del nodo vigente a la URL directa
alterna y observa un solo `play`, un watchdog y el rechazo del error
tardío del nodo retirado. No cubre el retorno tras un STOP de la UI ni
autoriza extender la renovación al fallback diferido si ya no hay error.

Audio protege también las llamadas directas a la autoelección previa a
la instalación. El SDK y el ejemplo Dolby orientan una futura consulta
de un códec verificado; las etiquetas de las pistas actuales no son ese
dato. No se usaron medios del ejemplo. Red conserva el timeout de 6 s
y cancela el sondeo incompleto ante un aviso ajeno en su puerto privado.
Es limpieza defensiva probada con dobles, no evidencia de una fuga o de
recuperación real de red.

### Estado encolado al reutilizar Video

Desde Roku OS 9.3, [ifSGNodeField](https://developer.roku.com/dev/docs/ifsgnodefield)
permite pedir contexto al registrar un observador. El aviso de `state`
captura la marca de instalación del nodo cuando cambia el campo. Si
ambos registros se confirman, un aviso ya encolado con la marca anterior
no modifica el intento nuevo aunque coincidan emisor y valor. Si no se
puede registrar el contexto, sigue activa la observación convencional.

La marca no identifica al decodificador que escribió el estado. Si el
productor anterior modifica el mismo nodo después de instalar el nuevo
contenido, el aviso puede traer la marca nueva. La prueba dirigida
conserva ese caso como indistinguible; no lo contabiliza como problema
resuelto. No se extendió el filtro a posición, formato ni pistas.
Entrega de avisos, memoria y continuidad del hardware siguen `NOT_RUN`.
