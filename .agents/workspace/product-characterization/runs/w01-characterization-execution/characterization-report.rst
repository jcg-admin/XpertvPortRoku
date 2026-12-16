Caracterización dirigida de Roku Engineering
=============================================

:Control: XPR-COORD-W01-CHARACTERIZATION-0001-EXECUTION-0001 v1.0.0
:Assignment: XPR-W01-A0001
:Referencia: coord-0035 / e73efb1dc4d87b8eb6061d74c65daca12dbc5cbd
:Padre privado: worker-01-inc-0026 / 2a4656c9a9a21fd1edae55604398c134247327e0
:Estado: awaiting_review; evidencia local diagnóstica reproducible

Custodia y preflight
-------------------

Se recuperaron 12 archivos BRS y 240 aserciones de la ejecución previa
(239 PASS, un FAIL) basada en coord-0033, f8b3c90a35957b892f70711ec002574de5b1b935.
Se publicó primero esa custodia, sin sustituir la genealogía privada:
https://chatgpt.com/library/d/6b22e732e1f8819180f16b62135bb32f.
Se recuperaron los seis originales publicados y se compararon los bytes.

El despacho y sus dos checksums se verificaron a partir de los originales
recuperados por Coordinación. El archivo coord-0035 tenía SHA-256
40f6909a955afdb3009a5293afefcd5117ee9c3c5161d05549fb636a9267c72d.
Se ejecutó restore.sh en una ubicación ausente con verificación de 347 commits,
4,380 rutas, referencias, manifiesto, SHA-256, fsck estricto y ausencia de
remoto. La fuente Roku pertinente coincide con la del padre previo.
No se realizó merge con la genealogía privada ni se creó inc-0027.

Perfil y método
----------------

Se reutilizaron las distribuciones brs 0.45.0 y BrighterScript 0.73.9
y los 248 originales npm (SHA-512 contrastados contra el recibo).
Node disponible v24.24.0 y npm 11.21.3 no corresponden al perfil contractual
22.16.0 / 10.9.2; los intentos previos de restauración del perfil fueron
rechazados por incompatibilidad, y no se localizaron los ejecutables
originales en el entorno ni en Roku/Utils. No se adquirieron otras versiones.
Se conserva el expediente de los intentos, hashes y versiones efectivas.
Los resultados son diagnósticos sobre código productivo, no equivalencia
del perfil contractual ni cualificación nativa.

Se ejecutaron directamente scripts identificados por los XML reales.
VideoPlayer usa el intérprete SceneGraph con inicialización parcial de la
vista y eventos sintéticos; BridgeTask usa dobles de transferencia, puerto
y evento que no realizan red. CodecProbeTask usa muestras sintéticas y
capacidades inyectadas. TsAudioProxy opera sobre bytes de PMT en memoria.
ManifestProxy ingiere manifiestos sintéticos. No se inició hardware ni
servicios reales. La cobertura instrumentada identifica funciones y líneas
ejecutadas por suite, no por aserción. Los avisos de Task no soportado en brs
se conservan íntegros. Se validó el canal con bsc sin paquete ni despliegue.

Resultados
----------

RED: 236 PASS y 11 FAIL de 247 aserciones. GREEN y reproducción instrumentada
final: 247 PASS, cero FAIL. Los casos son aserciones, no 247 pruebas
independientes de extremo a extremo. Los 31 originales se conservaron
exactamente (19 TsAudioProxy, 12 ManifestProxy). La comparación de expectativas
RED/final es idéntica; las caracterizaciones previas que describían un defecto
se preservaron en la rama recuperada y las expectativas nuevas se fijaron
antes de modificar producción. El código de salida de brs no es suficiente:
el arnés contabiliza y coteja cada etiqueta y FAILURES.

* R01: ManifestProxy 12 + 23 y VideoPlayer 31. Retroceso de secuencia,
  solapamiento, URI duplicada, discontinuidad, ventana deslizante, fallback
  y cancelación. Dos aserciones RED: evento jugando posterior a STOP.
  OnVideoState descarta avisos de VOD cancelado.
* R02: BridgeTask 32 y VideoPlayer 46. SID, host, generación, identidad
  del Task, sustitución, STOP dirigido, evento tardío y respuesta duplicada.
  Siete RED: doble reproducción, sustitución del SID y STOP dirigido al SID
  equivocado, además de éxito recibido después de falla local. Se consume
  el propietario local al admitir la primera respuesta terminal, sin
  perder SID/host ni alterar protocolo Desktop. Los callbacks rechazados
  por generación no consumen la solicitud vigente.
* R05: TsAudioProxy 19 + 22 + 7, CodecProbeTask 16 y VideoPlayer 39.
  Dos RED: American English tenía penalización cero y desplazaba PID 263
  por 257. Se alineó el criterio geográfico con AudioTokenPenalty existente;
  se conserva elección explícita y Latin American Spanish.
* BrighterScript: exit 0, canal analizado y validado sin empaquetar.
  No se acredita reproducción física, transporte real o capacidades reales.

Obligaciones y límites
----------------------

No se declara que un evento de VideoPlayer del mismo nodo con una selección
posterior tenga identidad suficiente: los eventos sintéticos ajenos
durante reproducción activa aún muestran que se consume seek y se publica
liveGen. Se conserva esta observación de caracterización, sin modificar la
interfaz stateGeneration ni su consumidor. Se registró ready repetido del
TS proxy que reinicia reproducción en el doble; falta adjudicar si ready es
un evento terminal por propietario o admite recuperación y confirmar orden
nativo. Un éxito Bridge sin SID sigue aceptando URL conforme a la conducta
existente, y no se emite STOP sin SID; validar contrato conjunto antes de
cambiar esa conducta. La corrección de R02 no elimina una sesión remota
posiblemente creada fuera de la identidad local. Solicitar prueba de orden
de callbacks y correlación con Desktop, en autorización posterior.

No se tocaron R03/R04, X02, políticas, esquema, manifiestos globales,
producción Desktop ni documentos compartidos. La propuesta documental
por destino y preimagen está en documentation_impact.json. Los 57 casos
históricos MODEL_ORACLE_ONLY permanecen intactos; no se reinterpretan
como cualificación de código real. No hay push, OTA, admisión BLD07,
promoción institucional, cierre funcional ni revisión humana.

Evidencia y recuperación
-----------------------

case_results.json registra por aserción esperado, observado, fuente, revisión,
SHA-256, línea de prueba, XML, bitácora, runtime y límites. Las aserciones
históricas reportan igualdad, no impresión cruda del valor; los nuevos
casos registran valores en JSON. La rama conserva el commit RED con
fuentes originales y el candidato corregido, así como las bitácoras.
El conjunto de cambios y el bundle se entregan para adjudicación independiente.
