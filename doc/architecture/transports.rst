Transporte y vida útil de recursos
==================================

WS03, WS04, WS14 y WS15. Reproducir desde la raíz con
``python3 .agents/tools/transports.py > /tmp/transports.tsv`` y comparar con
``research/runs/transports.tsv``. El índice registra una operación por
renglón con su archivo, función y línea de origen. Las esperas son
milisegundos, las duraciones de Timer son segundos. SetMinimumTransferRate
combina tasa y tiempo. El análisis léxico no resuelve alias, llamadas
reflejadas, código nativo, actividad remota ni rutas alcanzables.
Los controles incluyen temporizadores y video. Un bloque using acota la
vida de un objeto, no demuestra por sí mismo el cierre de una conexión TCP.

Contratos observados en el código
---------------------------------

* C01 · Datos y OTA. XuperTask en 9c751.brs crea una transferencia y
  un puerto de mensajes por intento. Con seis destinos, el presupuesto
  de espera es de hasta 66 s, frente a 20 s con uno. ProbeOp en
  CodecProbeTask.brs puede esperar cuatro veces 6.5 s. FetchOtaText
  cancela al vencer el plazo del llamador. Son presupuestos individuales.
  La renovación de sesión puede iniciar otro ciclo. Véase :doc:`/architecture/network`.
* C02 · Sondeo. TryHead en 7be14.brs usa GET con rango y acepta cualquier
  2xx. ProbeSupportsRange exige 206. La primera prueba evalúa accesibilidad,
  la segunda exige respuesta parcial. No son intercambiables. Si se agotan
  los candidatos, la primera tarea devuelve la primera URL como alternativa.
  FetchByteRange intenta eliminar el archivo al expirar, recibir un evento
  inesperado, detectar un código distinto de 206 o terminar la lectura.
* C03 · Proxy. RunProxy en 68d2f.brs espera 250 ms por iteración. ServeOne
  cierra cada cliente al terminar, incluso si no recibió datos. La espera
  del socket se separa de FetchManifest, cuya tasa mínima no establece
  un plazo total. El bucle de escucha depende de la parada de la tarea.
  No se encontró cierre explícito del listener en el bucle. No se ha
  demostrado fuga durante una descarga. Véase :doc:`/quality/experiments/windows-hls`.
* C04 · Subtítulos. RunSrt en 8f036.brs puede realizar una segunda lectura
  síncrona si falla la primera. Retirar el observador, detener la tarea y
  liberar el temporal son acciones diferentes. Véase :doc:`/requirements/subtitle-contracts`.
* C05 · Puente. RunBridgeTask espera 2 s para disponibilidad, 18 s para
  sesión y 1.2 s para detener. La cancelación local no confirma que haya
  terminado FFmpeg. StartServer mantiene una escucha y AcceptLoop delega
  clientes a ThreadPool. HandleClient aplica 10 s a recepción y 15 s a
  envío con ámbitos using para cliente y flujo. StopServer y ShutdownAll
  detienen la escucha y llaman a KillActiveStream. Bajo procLock se
  desvinculan proceso y directorio. Después se solicita terminación, se
  espera hasta 1 s, se libera el objeto y se agenda la eliminación del
  directorio tras 250 ms. El código absorbe errores. No acredita que se
  haya borrado el directorio ni que terminaran los trabajos en curso.
* C06 · Instalador. DiscoverRokus delimita con using los clientes UDP y
  TCP. CheckGitHubUpdate, QueryDeviceInfo, BtnLaunch_Click y la instalación
  también delimitan las respuestas normales. Las esperas de obtención
  de respuesta no equivalen a límites globales de instalación.
  Véanse :doc:`/architecture/desktop` y :doc:`/quality/desktop-check`.

Hallazgos y comprobación pendiente
----------------------------------

* R-01 · En la base 69f16db, ProbeHlsManifest espera 4 s y retorna
  sin solicitar AsyncCancel cuando expira, a diferencia de la ruta de
  rango. El código actual ya solicita AsyncCancel al vencer la espera.
  Con un doble que no entregue evento, exigir una cancelación
  por espera vencida y ninguna para un resultado normal. Sólo un equipo
  permite verificar si el sistema mantiene una transferencia después
  del retorno de la función.
* R-02 · En la misma base, GetDigestChallenge y TestDigestAuth leen
  WebException.Response sin un ámbito de liberación explícito. El primero
  usa el desafío 401 en el flujo normal. Se comprobó el cierre en los
  métodos corregidos con respuestas simuladas. El formulario completo
  no se ejecutó. No se infiere agotamiento real de recursos.
* WS15 · Siete sitios crean roUrlTransfer. Seis configuran explícitamente
  certificados y el restante corresponde al puente, cuyo esquema por
  defecto es HTTP. La configuración estática no verifica negociación TLS,
  confianza efectiva, redirecciones ni alcance de escucha. Conservar
  validación de certificados y limitar el puente a una red de confianza.
  Instrumentar sólo conteos, estados y tiempos. No hay evidencia de un
  túnel genérico en estos contratos de aplicación.

Seguimiento de las correcciones
----------------------------------

R-01 pasó las trece pruebas de :doc:`/quality/experiments/probe`. R-02 y D-02 pasaron los doce
controles de :doc:`/architecture/installer`. C05 se amplió con D-05 en :doc:`/architecture/deadline`.
La orden python3 .agents/tools/transports.py --check compara el índice versionado
con la fuente actual y reporta la cantidad de sitios y funciones.

C05 · Prueba de conexiones TCP locales
--------------------------------------

Ejecutar **python3 .agents/tools/loopback.py** con FFmpeg y el SDK 8.0.428.
Roslyn compila HandleClient, ReadHttpRequest, HandleHlsFile, las lecturas
compartidas y la escritura de respuestas originales. Se enlaza un puerto
efímero de la interfaz local. Los clientes verifican estado, tipo, longitud,
cabecera de cierre y fin efectivo de lectura. La lista HLS y el segmento
MPEG-TS con audio sintético deben coincidir byte por byte con los archivos.

Cada solicitud empleó una conexión distinta. Tras detener la sesión, el
segmento dejó de estar disponible y la escucha siguió respondiendo. Se
usaron dobles para crear y borrar el estado de sesión, serializar JSON y
actualizar la interfaz. Esta prueba no mide cuándo termina FFmpeg. La
liberación de procesos se estudia por separado en :doc:`/architecture/deadline`.
No se contactó a dispositivos ni servidores de terceros.

.. literalinclude:: ../../research/runs/loopback.log


Señales y límites del ensamblador HLS — conciliación AS-IS
----------------------------------------------------------

Conciliación documental candidata. Fuente Roku de la rama privada cotejada por identidad con el baseline AS-IS. Las observaciones históricas se recuperaron por revisión y hash; no se reejecutaron.

En el baseline AS-IS, RunProxy, AccumulateAndBuild e IngestManifest
(components/Tasks/68d2f.brs) separan lectura, admisión y servicio. Hasta
tres lecturas por candidato, 24 bloques retenidos y una ventana de seis son
límites de acumulación, no un plazo de recuperación. Una lectura vacía o una
lista que no admite segmentos no identifica por sí sola un reinicio.

AddSeg rechaza retrocesos del contador en el mismo origen. Un cambio de
origen permite reinicializar los contadores; salto, marca o transición
retirada pueden producir una discontinuidad local. No se acredita
reconstrucción de segmentos ausentes. StartLive y OnProxyReady/OnProxyError
(5ac93.brs) verifican propietario local y generación, no la instancia del
origen. La evidencia histórica es sintética, no reproducción física.

Referencia de recepción: ``XPR-TSK-ASIS-R01-01``, incremento ``61fa6c325b11be443ef65905b2a55344b189a554``. El registro ``.agents/workspace/agent-engineering/runs/coord-as-is-receipt/receipt.json`` identifica la propuesta, su preimagen, evidencia y límites. No constituye cierre funcional ni nativo.


Nota de cualificación XPR-TSK-ASIS-Q03-01
-----------------------------------------

El catálogo de transportes pasó en inc-0019 (428 operaciones) y falló en coord-0031. Se mantiene la discrepancia histórica; el resultado no prueba transporte nativo.

Referencia: ``XPR-TSK-ASIS-Q03-01``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.

Cualificación residual XPR-TSK-ASIS-Q03-03
------------------------------------------

En coord-0031 la captura y la observación tienen 428 operaciones cada una, pero 75 filas nuevas y 75 retiradas afectan components/5ac93.brs y components/Tasks/VodDurTask.brs. La comparación de contenido rechaza la discrepancia pese a conservar el total. La rama privada coincide con su propia captura; no se regeneró el catálogo.

Evidencia candidata: ``.agents/workspace/workspace-integrity/runs/w03-as-is-0002/XPR-TSK-ASIS-Q03-03/evidence.json``. Adjudicación pendiente.


Cualificación discriminante XPR-TSK-ASIS-Q03-04
-----------------------------------------------

Baseline AS-IS y candidato: 428 filas registradas y 426 observadas, +171/-173. Hay 129 pares compatibles con desplazamiento, 12 altas y nueve bajas de firma no emparejada, y 30 altas y 35 bajas ambiguas. 128 pares tienen correspondencia de línea fuente de origen. No regenerar el catálogo sin adjudicación.

Evidencia candidata: ``.agents/workspace/workspace-integrity/runs/w03-as-is-0003/XPR-TSK-ASIS-Q03-04/evidence.json``. Adjudicación pendiente.
