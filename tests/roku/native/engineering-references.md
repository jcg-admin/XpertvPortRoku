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
