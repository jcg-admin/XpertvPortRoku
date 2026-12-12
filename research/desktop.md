# Windows, actualización OTA y puente de medios

E03–E09, E11–E13. Lectura estática de 8656d3b. Las líneas se cuentan desde uno en la carpeta del canal. I corresponde a `installer/XuperTvInstaller.cs`, B a `installer/XuperTvBridge.cs`, P a `installer/publicar_ota.py` y R a `components/Tasks/BridgeTask.brs`. Se describe el código fuente. Falta comprobar la equivalencia de los EXE distribuidos con esta compilación. No se ejecutaron los programas ni se consultaron equipos o servidores.

## Construcción y distribución

P14–17,48–92. Python 3 requiere `cryptography` al importar el módulo. La ruta normal de `build_all` comprime manifest, components, source, images y rsc en la carpeta del canal, duplica el ZIP con otro nombre y llama al compilador de .NET Framework 64 de Windows. Genera dos aplicaciones WinForms. El puente requiere System.Web.Extensions para JSON y el instalador integra el ZIP como recurso. Cada fallo del compilador interrumpe el proceso. Si existe la carpeta de escritorio configurada, copia ahí los cuatro productos. La raíz de generación difiere del directorio superior donde Git conserva los binarios. No hay subida automática en esta función. Se excluyó la modalidad de inspección de datos privados de P88–90.

## Instalación y comunicaciones

| Ruta y referencia | Interacción y resultado |
|---|---|
| I1074–1081,76–83,369–434 | Main abre MainForm y recupera configuración local. GetPackageBytes prefiere un ZIP seleccionado existente, luego el recurso integrado y al final un ZIP contiguo al EXE. |
| I56–62,82,244,450–526 | Al mostrar la ventana o pulsar actualización se consulta por HTTPS el manifiesto remoto en GitHub (8 s). Si build_version es mayor se prueban dos ubicaciones ZIP en orden (25 s por solicitud). Se acepta tamaño superior a 100000 bytes y prefijo PK. La descarga queda en temporales y pasa a ser la selección. No se instala automáticamente. La consulta inicial omite los mensajes de error de la manual. |
| I528–700 | Búsqueda opcional mediante SSDP M-SEARCH UDP multicast 1900, recepción de 1.8 s y ventana nominal de 2.2 s. Sin resultados se intenta conexión TCP local en paralelo (350 ms). ECP HTTP 8060 GET /query/device-info obtiene XML en 2.5 s. También hay captura manual de IP. |
| I725–884,907–1072 | Se valida dispositivo y modo desarrollador. GET / HTTP 80 espera el desafío Digest en 401 (4 s). La prueba repite GET autenticado. Para instalar, POST multipart /plugin_install (45 s) transmite el ZIP. Se distingue 401, éxito, paquete idéntico u otra respuesta HTML. FinishInstallError restablece la interfaz. |
| I885–905 | POST vacío a /launch/dev mediante ECP HTTP 8060 (3 s). El registro acredita envío, no que el canal haya iniciado. |

Los tiempos son valores de código por operación, no mediciones. Los trabajos del instalador usan ThreadPool y BeginInvoke. Las redirecciones efectivas y la reutilización de conexiones de HttpWebRequest quedan pendientes de medición.

## Puente y recursos

B20–30,67–71,185–273,786–866. Al abrir la ventana se detectan IP y FFmpeg, se prueban codificadores QSV, NVENC y AMF con video sintético y se elige libx264 como alternativa. La espera por prueba es de 3.5 s. Se intenta limpiar el directorio temporal previo. Sin FFmpeg se interrumpe el arranque automático. El servidor HTTP escucha TCP 8787 en las interfaces IPv4 mientras está activo. La acción de firewall es manual (B763–785). El hilo de aceptación entrega cada cliente al ThreadPool. Se atiende una solicitud por conexión con tiempos de recepción y envío de 10 y 15 s, respectivamente, y cierre explícito (B274–332,740–750). La sesión de medios sobrevive a ese cierre. Es un relay de aplicación con transcodificación, sin evidencia de túnel genérico en estas rutas.

| Roku → PC | Resultado y evidencia |
|---|---|
| GET /ping | R23–51 espera 2 s y valida JSON, IP y codificador de B292–304. |
| POST /session | R63–102 espera 18 s y valida estado y URL. B334–420 procesa JSON con fuentes y posición. Prueba hasta tres fuentes y hasta dos codificadores por fuente. Devuelve identificador y URL HLS o estado 400, 500 o 502 según la rama. |
| GET /hls/{sid}/{archivo} | B528–584 limita la lectura a la sesión vigente. Espera hasta 4 s por archivo. Reintenta ocho veces leer la lista a intervalos de 30 ms. Entrega M3U8 o MPEG-TS, 404 si falta o 503 para segmento ocupado. |
| POST /stop | R53–61 espera hasta 1.2 s. B306–312 destruye la sesión activa y devuelve JSON. El servidor sigue en escucha. |

B422–526. Cada intento detiene el anterior, inicia FFmpeg contra la fuente seleccionada y pide reconexión con demora máxima configurada en 2 s. Se genera HLS de tipo evento con duración objetivo de 2 s por segmento y lista completa. El primer segmento debe superar 2048 bytes y la lista debe incluir segmentos válidos según el filtro del código. Se verifica cada 120 ms durante hasta 14 s. La salida del proceso actualiza indicadores y cierra el registro. B478–497 escribe argumentos y errores en disco. Para observabilidad conviene conservar únicamente tiempos, estados y conteos sanitizados.

B238–256,586–632. Detener el servidor o cerrar el formulario también detiene la sesión. Bajo procLock se retiran las referencias compartidas, luego se intenta terminar el proceso, esperar 1 s y liberar su objeto. El borrado se programa 250 ms después y puede fallar silenciosamente. Queda pendiente medir uso de disco y procesos tras desconexión, cierre o solicitudes simultáneas. El bloqueo protege asignaciones concretas, sin abarcar toda la preparación.

## Hallazgos y pruebas propuestas

Cada reproducción es un recorrido estático de las líneas citadas. Las regresiones propuestas requieren dobles locales o medios sintéticos y están pendientes.

| ID, clasificación y confianza | Flujo, precondición y reproducción | Esperado, observado, evidencia y causa | Impacto, corrección y regresión |
|---|---|---|---|
| D-01 · versión inconsistente · alta | Compilar con P48–79 y comparar manifest L5 con I56,469. | Se espera comparar la versión realmente integrada. El paquete de esta fuente declara 49 y la constante fija indica 47. | Con remoto 49 se intentaría descargar el mismo build. Leer versión del ZIP integrado. Probar remoto menor, igual y mayor y contar descargas. |
| D-02 · diagnóstico incorrecto · alta | OTA manual con versión mayor. Seguir I469–516 suponiendo que ambas descargas fallan. | Se espera indicar fallo. Se omiten excepciones, zipBytes queda vacío y la rama de versión positiva informa que ya está al día. | El usuario desconoce que sigue usando su paquete anterior. Separar fallo de descarga del caso actualizado. Simular dos errores y exigir mensaje de fallo sin cambiar selección. |
| D-03 · limitación multimedia · alta para la fuente | Transcodificar entrada con dos audios. Revisar B451–455 frente al mensaje del commit 8656d3b. | Para seleccionar idioma se requieren pistas alternativas. La orden sólo mapea el primer audio opcional y lo convierte a AAC. | Se pierde la segunda opción en esta ruta. Verificar primero correspondencia con el binario. Definir selección explícita o pistas HLS alternativas y comprobar ambas con video sintético bilingüe. |
| D-04 · confirmación incorrecta · alta | Detener con host definido. Seguir R53–60 con AsyncPostFromString falso o sin respuesta. | Se espera distinguir falta de confirmación. El resultado siempre indica éxito porque se descarta la respuesta. | Puede ocultar una sesión activa. Diferenciar envío, expiración y acuse. Simular error de envío, silencio, 500 y 200 válido. |
| D-05 · desajuste temporal potencial · media | Iniciar con dos intentos lentos. Comparar R72–76 y B387–419,503–526. | Se espera terminar dentro del plazo del cliente. Dos esperas de 14 s pueden superar 18 s. AsyncCancel cancela la transferencia local, sin señal explícita de cancelación en ese bloque del servidor. | Podría continuar trabajo sin consumidor. Compartir plazo total y cancelar por sesión. Con reloj simulado retrasar el segundo éxito hasta 20 s y verificar procesos y temporales. No se comprobó fuga. |
