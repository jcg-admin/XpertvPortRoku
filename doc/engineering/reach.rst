Despacho implícito y continuidad HLS
======================================

WS01, WS05, WS13 y WS16. Las pruebas usan objetos de Git de
d0209804e317fe05762c0e704623d83b21ffddd8 para conservar el denominador
de :doc:`/architecture/structure-detail`. Desde la raíz, con el SDK 8.0.428 en PATH y brs
0.45.0 en la ubicación de :doc:`/quality/experiments/windows-hls`, ejecutar::

   python3 .agents/tools/reach.py > /tmp/reach.tsv
   diff -u research/runs/reach.tsv /tmp/reach.tsv
   python3 -B .agents/tools/restart.py
   python3 .agents/tools/windows_hls.py

Rutinas sin llamador estático
-----------------------------

Se revisaron los 29 casos de la revisión indicada. La búsqueda incluye
identificadores completos en código, comentarios y cadenas. Se ignoró la
capitalización al contrastar BrightScript con sus archivos y el XML.
En Python y C# se usó sensibilidad a mayúsculas en su respectivo lenguaje.
Se excluyó el renglón de la declaración.

* 27 no tienen otra mención literal. Una referencia construida en ejecución
  podría escapar a esta búsqueda. No se eliminó ninguna rutina.
* Q aparece como etiqueta de diagnóstico de calidad en 5ac93.brs:621.
  El mensaje no invoca a Q. Además, ese identificador ya intervino en
  el conflicto BS1104.
* RokuDevice.ToString redefine un método virtual. El ensayo compila el
  modelo recuperado, lo convierte a object y confirma ambas salidas de
  Convert.ToString, con Dev ON y Dev OFF. XuperTvInstaller.cs:580–588
  agrega objetos al ComboBox. El uso en la interfaz es plausible pero
  no se observó Windows Forms. Las 17 menciones de ToString no prueban
  llamadas a esa implementación.

.. literalinclude:: ../../research/runs/reach.tsv
   :language: text

M-05 · Encabezado alterado por respuestas descartadas
------------------------------------------------------

En el mismo origen, una ventana con MEDIA-SEQUENCE 900 y segmentos
de cinco segundos recibe una lista con secuencia 0. Podría provenir de
una caché atrasada o de un productor reiniciado. IngestManifest rechazaba
los bloques antiguos, pero podía sustituir TARGETDURATION por dos segundos
y activar DISCONTINUITY-SEQUENCE. La ventana resultante conservaba bloques
de cinco segundos con un límite de dos. El efecto se reprodujo incluso
con un encabezado parcial sin segmentos. La anomalía contradice el límite
de duración de RFC 8216, sección 4.3.3.1.

La corrección en components/Tasks/68d2f.brs publica el encabezado y la
presencia del contador declarado sólo si avanzó el índice de aceptación
de segmentos de esa lectura. Cuatro de nueve observaciones fallaron en
la secuencia de referencia. Ahora pasan las nueve y las 31 ventanas
anteriores. Se sustituyó FetchManifest por respuestas sintéticas. Cada
observación comprueba tres lecturas, tamaño del historial y salida completa.

El retroceso por sí mismo no identifica una sesión nueva. La sección
6.2.2 exige que el contador no disminuya en una lista en vivo. Aceptar
cualquier retroceso expondría al reproductor a segmentos obsoletos. La
misma dirección con una tarea nueva sí inicia otro historial. En una
tarea que continúa, el cambio de generación del productor sin señal
inequívoca sigue pendiente. Si la numeración jamás alcanza la anterior,
la ventana podría quedar congelada. No se validaron tiempos físicos.

.. literalinclude:: ../../research/runs/restart.log
   :language: text

Revalidación en el canal construido
-------------------------------------

Desde la raíz con build/env.sh activo y los candidatos de 1d46b10 en
dist/experimental ejecutar::

   python3 -B .agents/tools/dispatch_history.py
   python3 -B .agents/tools/channel_contracts.py optimized
   python3 -B .agents/tools/channel_contracts.py diagnostic

Para una copia regenerada usar --candidate con la carpeta del perfil.
El arnés coteja la huella del ZIP y del módulo de origen. Ejecuta en
brs el ensamblador extraído del candidato y sustituye la lectura HTTP.
Las 31 ventanas originales se complementaron con 15 casos. Diez
respuestas sucesivas de secuencia baja, con discontinuidad e intervalos
sin datos, conservan la ventana anterior. Al recibir el sucesor esperado
se reanuda la secuencia. Una tarea nueva acepta el contador bajo e
identifica el hueco marcado. El silencio posterior conserva la ventana.
Ambos perfiles comparten el mismo ZIP. Los resultados se reprodujeron
desde los paquetes regenerados por build/recover.sh.

.. literalinclude:: ../../research/runs/exec03/channel.log
   :language: text

Un reinicio en la misma URL que emita esas diez respuestas y un origen
atrasado producen observaciones indistinguibles durante ese intervalo.
Un umbral de diez lecturas rebobinaría también el origen atrasado.
No se agregó esa heurística. Falta una señal independiente de cambio
de sesión o medir una política de recuperación con reloj controlado.

La tabla dispatch.tsv en research/runs/exec03 registra cada rutina.
El recorrido de 49 revisiones hasta 1d46b10 busca el nombre en blobs
distintos de las mismas familias de archivos. Se descuenta una aparición
en el archivo que declara la rutina. El conjunto de 29 coincide con el
anterior. Sólo Q y ToString presentan menciones adicionales. El ensayo
del modelo actualizado confirmó despacho virtual en los dos estados.
Se difiere la retirada de las otras 28. Las categorías de entrada son
hipótesis que no excluyen construcción dinámica de nombres.

BLD01/BLD04 · Identidad del canal empaquetado
---------------------------------------------

XPR-W01-BUILD-0014-01, inc-0009. Los dos ZIP históricos se reproducen
byte a byte desde blobs Git y metadatos recuperados de cada original,
con DEFLATE nivel 6; se realizaron dos empaquetados por original. La
identidad de los bytes no demuestra el ambiente histórico exacto.
El candidato experimental 2.0.50 se empaquetó dos veces por revisión
local e integrada: 76 entradas, CRC, XML, rutas y recursos comprobados.
Los alias experimentales son copias de Channel.zip; no se confunden
con las dos identidades históricas. La comparación con cada original
queda registrada en el informe de BLD01/04. No se ejecutaron bsc ni brs.
La identidad del módulo dentro del ZIP debe comprobarse antes de atribuir
las pruebas de continuidad HLS al canal construido. R01--R05 siguen
abiertas; no se acredita N4/N5 integral ni ejecución en Roku OS.

Las revisiones con coincidencia completa se registran por separado:
69e04d3 para v3; 60dde2a, 8656d3b y 6bcb550 para Manguangua.

Consultar :doc:`/engineering/build` y el expediente de evidencia
``research/worker01/inc-0009/package-results.json``. Las modificaciones
propuestas a las autoridades compartidas se entregan con preimagen
para Coordinación; no se alteran las fuentes de empaquetado.

BLD01/BLD04 · Reconstrucción autónoma (inc-0010)
------------------------------------------------

XPR-W01-BUILD-0015-01. Dos perfiles declarativos versionados preservan
72 entradas de cada ZIP, revisiones, blobs, orden y metadatos. El
constructor utiliza exclusivamente Git y el perfil; no consulta los
originales ni sus hashes globales para construir. Dos construcciones
por artefacto, en clones Git independientes sin checkout, coinciden
byte a byte con ART-003 y ART-004 mediante aceptación posterior.
Python 3.13.5 y zlib 1.3.1 son el ambiente comprobado, no el histórico
identificado. El contrato candidato y el informe están en
``research/worker01/inc-0010/integration-contract.json`` y
``research/worker01/inc-0010/autonomous-results.json``.

El empaquetado experimental Channel.zip permanece independiente de
los perfiles históricos; el Installer debe consumir su identidad
exacta. Doce contratos nuevos y cuatro rechazos de integración se
verificaron, junto con siete contratos históricos. Se mantienen las
fronteras de cualificación del canal: cinco fuentes y siete medios
reconciliados, dos programas de PMT distribuida y PTS preparados
sin ejecución del runtime. R01--R05, X02 y X03 permanecen abiertos;
X01 deshabilitada. No se acredita N4 integral ni N5.

BLD04 · Admisión independiente (inc-0011)
-----------------------------------------

XPR-W01-BUILD-0017-01. La identidad del perfil y la revisión Git se
fijan fuera de historical_builder.py según la adjudicación coord-0017.
El constructor se reutiliza en staging privado; la admisión comprueba
el tamaño y SHA-256 efectivos del archivo antes de publicar sin
sobrescritura. El cambio de fecha DOS demuestra que la validez ZIP no
es identidad histórica. 13 contratos nuevos, 19 regresiones, dos
admisiones reales y cuatro controles negativos verificados. El target
independiente se propone a Coordinación y W03, sin activar rutas
compartidas ni exigir .NET. Véase
``research/worker01/inc-0011/admission-results.json``.

Channel.zip experimental para la revisión 74992ee0 y el perfil 2.0.50:
76 entradas, 1498949 bytes, SHA-256
``a0077b9afb53f7e1aa6c2114a7521cc97de035bca0779d548c36cfa314611d39``.
Identidad medida, pendiente de autorización; no PE compilado.
XPR-BLD-RESOURCE-0001 exige verificar el recurso CLR de la revisión y
perfil efectivos, no reutilizar el hash de otro build.

R05: FFmpeg y FFprobe confirman que las pistas spa de PID 257 y 263
pueden invertir su ordinal mediante remultiplexado. Es una observación
multimedia, no ejecución de selección nativa ni de ApplyAudioChoice.
Los dos derivados se preservan. Los programas PMT/PTS, callback, CurPos
y L01--L07 siguen pendientes de sus precondiciones. R01--R05 y X02/X03
abiertas, X01 deshabilitada. No N4 integral ni N5.

R05 · Identidad de pista y cambio de inventario (inc-0012)
----------------------------------------------------------

XPR-W01-BUILD-0020-01. Se conservan forward.ts y reverse.ts de inc-0011;
el derivado remaining.ts contiene únicamente PID 263, spa. La inspección
independiente de PSI comprueba tres PMT completas con CRC válido, PID
4096 y versión 0, con inventarios 257/263, 263/257 y 263 respectivamente.
La igualdad de versión PMT, ordinal o idioma no acredita identidad de
pista entre representaciones. Los medios separados no demuestran una
transición en Roku ni identidad acústica.

GetAudioChoices conserva Track/TrackName/Id en la opción nativa; para
TS, el reporte de TsAudioProxy contiene PID, idx e idioma, pero la opción
entregada a ApplyAudioChoice conserva ordinal, etiqueta y active, sin PID
ni contexto de generación. OnTsProxyTracks controla nodo y generación.
OnAvailableAudioTracks consulta el Video vigente, no correlaciona el
contenido del evento. HandleMenuKey reconstruye la lista antes de aplicar;
no se presume que una opción obsoleta sea alcanzable desde la interfaz.
PatchPmtPacket publica el inventario solo al primer reporte de múltiples
pistas; observar la concordancia con la PMT emitida tras un cambio de lista.
Se prepararon 15 casos con 23 rutinas reales (ocho controles, seis candidatos,
una observación pendiente de adjudicación), no ejecutados. Véase
``.agents/workspace/audio-equivalence/runs/audio-observation-inc-0012/qualification.rst`` y
``.agents/workspace/audio-equivalence/runs/audio-observation-inc-0012/audio-contracts.json``. No se adopta fallback
ni se presume que SceneGraph exponga PID. R01--R05 abiertas; X02 P0 y X03
abiertas, X01 deshabilitada. Los programas PMT/PTS anteriores se conservan.

Coordinación coord-0020 admitió el target histórico independiente. El
Channel.zip experimental de 1498949 bytes y SHA-256
``a0077b9afb53f7e1aa6c2114a7521cc97de035bca0779d548c36cfa314611d39``
se autorizó únicamente para 74992ee0, perfiles Installer optimized y
diagnostic. No se atribuye a la revisión integrada nueva ni se verifica
un nuevo PE. BLD07 abierta; no se repitieron construcciones históricas.

Cualificación efectiva BUILD-0024-01 (inc-0013)
-----------------------------------------------

Coord-0024: Node 22.16.0/npm 10.9.2; 248 originales verificados,
brs 0.45.0 (187 instancias) y bsc 0.73.9 (103) restaurados sin scripts
ni modificación de locks. Bsc valida el canal integrado y candidato
local sin empaquetar o desplegar. BLD07 verificada en la referencia
integrada (12 actividades, 383 registros), no autoautorizada localmente.

R01: 31 ventanas HLS, nueve de reinicio, 14 ventanas lógicas y 15
callbacks actuales de recuperación satisfacen sus contratos; la identidad
real del productor sigue abierta. R02: cinco controles y cuatro
mismatches del callback candidato X01; guarda de stop sin SID comprobada.
CurPos: seis observaciones estructuradas, siete incompatibilidades de
retorno Float/Double en brs (exit 0 no prueba éxito); CP10 retorna -1
fuera del subconjunto startSec. L01--L07 sin precondiciones de renew,
reloj/correlación nativos y X03. No se habilita X01.

R03/R05: FormatJson anidado reproduce cuatro registros inválidos.
La corrección de observación en copia aislada conserva las rutinas,
estímulos y cinco registros PMT; 14 contratos GREEN. Los 15 casos se
observan: ocho controles pasan, seis discrepancias de frontera y A09
como observación. P02/P03 emiten PID 263 conservando reporte anterior
257/263. A02--A05 muestran elecciones obsoletas aceptadas en invocación
directa, no alcanzabilidad UI. A09 usa el inventario sucesor, A10
preserva manual. Sin fallback ni inferencia de PID nativo.

R03: fragmented-pmt sin modificación ni reporte parcial; 14 casos
del proxy TS existentes pasan. R04: unsampled-pts calcula 93 s,
no duración de presentación. Se corrige únicamente el rechazo de
ETag explícitos contradictorios, con RED [90,90,0], GREEN y REFACTOR
[90,0,0] y 28 observaciones de duración conservadas. No se acredita
HTTP/SceneGraph nativo ni se impone una política para validadores ausentes.
Player_integration pasa diez controles; selector compuesto requiere SDK
.NET. Véase ``.agents/workspace/audio-equivalence/runs/audio-observation-inc-0013/qualification.rst`` y
``observations/qualification-results.json`` del mismo directorio.
X01 deshabilitada, X02 P0 por los demás lotes y AP, X03 abierta;
no N4 integral, N5 ni promoción canónica.

Adjudicación de Coordinación 0026
---------------------------------

Los 15 casos de audio se reprodujeron con observación estructurada.
A02--A05 son discrepancias de frontera: HandleMenuKey reconstruye el
inventario; debe comprobarse la intención de selección ante reordenamiento
entre renderizado y confirmación. P02/P03 requieren comprobar transición
real de PMT y generación, sin usar ordinal, PID o versión como identidad
universal. A09 permanece observación. X01 sigue deshabilitada.

Cualificación funcional BUILD-0026-01 (inc-0014)
------------------------------------------------

R03/R05: las rutinas reales con dobles delimitados discriminan la
transición del inventario PMT en una tarea y el cambio de significado
del cursor antes de OK. RED 3/14, GREEN y REFACTOR 14/14. El reporte
actualizado se consume en el reproductor; la confirmación de audio
requiere una nueva acción si cambian las opciones o el contexto.
No se modifica la política de selección del proxy. Se conservan los
controles históricos, la PMT fragmentada y la validación bsc.
R04: 11 observaciones con dobles de cabecera, rango y cancelación;
contradicción de cabeceras en el mismo mapa pendiente de adjudicación.
R02: cinco observaciones startSec, ninguna negativa; búsqueda previa
positiva puede conservarse. No se acredita HTTP ni SceneGraph nativo.
Véase ``.agents/workspace/playback-lifecycle/runs/playback-contracts-inc-0014/qualification.rst`` y
``qualification-results.json`` del mismo directorio. X01 deshabilitada,
X02 P0 restante, X03 abierta; no N4 integral, N5 ni promoción canónica.

Adjudicación de Coordinación 0029
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Se reproducen RED 3/14 y REFACTOR 14/14, las observaciones del
consumidor de inventario, once cabeceras y cinco valores startSec.
Se aceptan provisionalmente ambas correcciones dentro del alcance de
los dobles delimitados; bsc valida sin diagnósticos. La primera PMT
con una pista (PID 263) no publica inventario: T06 queda como
frontera de alcance junto con F01 (opciones de metadatos sin inventario).
H04 requiere rechazo de valores ETag explícitamente contradictorios
en la misma respuesta, sin inferir detección de claves colapsadas H11.
El selector mixto existente pasó con Roslyn/CoreCLR, FFmpeg y brs:
referencia histórica con tres diferencias; versión actual sin ellas.
No se acredita Roku nativo, HTTP nativo, Windows Forms ni N4/N5.
Consultar ``.agents/workspace/playback-lifecycle/runs/coord-0029/disposition.json``.

Cualificación BUILD-0029-01 (inc-0015)
--------------------------------------

T06/T07: publicación inicial de inventarios de cero o una pista;
recorrido de transporte y confirmación, RED 5/16 y GREEN/REFACTOR 16/16.
H04: rechazo de contradicción ETag visible dentro de una respuesta,
RED 10/13 y GREEN/REFACTOR 13/13. Se preservan regresiones y BLD07
12/826 de coord-0029. Sin cambio de binding, X01 deshabilitada,
X02 restante P0, X03 abierta. Sin N4 integral/N5. Véase
``.agents/workspace/playback-lifecycle/runs/playback-contracts-inc-0015/qualification.rst``.


Continuidad local no bloqueante (inc-0016)
------------------------------------------

Se ejecutaron SK01--SK05, AT01--AT05 y AS01--AS04 sobre inc-0015,
con 58 observaciones, ocho contratos conformes en su alcance y seis
caracterizaciones. La activación de BLD07 no suspendió ingeniería local.
No se modificó producción. La matriz, los oráculos y el backlog están en
``.agents/workspace/playback-lifecycle/runs/playback-contracts-inc-0016/qualification-results.json`` y
``backlog.json``. A04 verifica identidad de fuentes, programas, fixtures,
CRC y registros completos: 11 contratos de evidencia satisfactorios.
Se preservan las fronteras nativas y las adjudicaciones anteriores.


Frontera AS-IS de transporte TS — conciliación AS-IS
----------------------------------------------------

Conciliación documental candidata. Fuente Roku de la rama privada cotejada por identidad con el baseline AS-IS. Las observaciones históricas se recuperaron por revisión y hash; no se reejecutaron.

ServeClient (TsAudioProxy.brs) alinea Range al paquete de 188 bytes y valida
inicio de 206; ReadUpstreamHeaders rechaza transfer-encoding. La ruta se
limita a HTTP y las redirecciones reconocidas deben permanecer en http://;
el reenvío de cabeceras de origen está condicionado a hostHeader coincidente
y excluye Host, Range y Connection. No se generaliza a HTTPS, negociación
TLS ni integridad HTTP completa.

El procesamiento de PMT valida estructura y CRC en su alcance de paquetes
completos. P1/P2 registran 188/1128 bytes consumidos y 0/564 aceptados por
el doble; P4, 564 consumidos y 188/188/564 aceptados. El inventario puede
ser visible antes de la aceptación. La entrega física, continuidad y
causalidad del error no se acreditan.

Referencia de recepción: ``XPR-TSK-ASIS-R03-02``, incremento ``61fa6c325b11be443ef65905b2a55344b189a554``. El registro ``.agents/workspace/agent-engineering/runs/coord-as-is-receipt/receipt.json`` identifica la propuesta, su preimagen, evidencia y límites. No constituye cierre funcional ni nativo.
