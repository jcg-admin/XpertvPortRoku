Cualificación efectiva Roku, BUILD-0024-01
========================================

Frontera de ejecución
---------------------

Padre W01 917b42caf6edb7692de80f31612ff97ad5b7ae4d; referencia integrada
213b230ac5b2ddea6bdc5532ee2cec5a4bbc3a03. Se recuperaron 1237 archivos,
28 miembros, 27 checksums y 26 registros diferenciales; informe idéntico.
BLD07, autoridad XPR-COORD-0024-BLD07, 12 actividades y 383 registros;
no se modifica la política de evolución. Las autorizaciones de ART-003,
ART-004 y Channel.zip conservan sus revisiones y alcances anteriores.

X02: 248 originales (214 + 34), 176 brs y 100 bsc, 28 compartidos.
Se verificaron SHA-512, SHA-256, nombre, versión, tamaño, inventario y
locks. Node 22.16.0/npm 10.9.2, caché privada, instalación offline sin
scripts; 187 y 103 instancias verificadas, ambas CLI y npm ls con éxito.
No se recupera fsevents de Darwin. No se modifica el aprovisionador
compartido. Avisos de paquetes deprecados; no auditoría online de
vulnerabilidades ni disposición legal nueva. No se versionan tarballs,
node_modules ni caché. BSC 0.73.9 validó la fuente integrada y el candidato
local (sin empaquetado, copia a staging ni despliegue), código 0 sin
advertencias o errores del compilador. Véanse intake.json, installation.json
y logs/ para identidades, comandos y resultados.

Observación R03/R05
-------------------

La sonda FormatJson 0.45.0 reproduce los bytes de Coordinación: la cadena
JSON interior carece de escape de comillas; cuatro registros PMT inválidos.
Ambos programas originales concluyen con 0; el evaluador original devuelve
2. No es RED del selector. Se preservan sus bytes. TDD de observación:
14 pruebas, RED seis fallas y un error; GREEN 14/14. El patch
``audio-observation.patch`` se aplica en copia aislada de inc-0012; no se
reemplazan las huellas históricas. ObserveParser registra ParseJson de la
cadena como lista (vacía sólo cuando la cadena original es vacía). El
validador exige campos, tipos, cardinalidad, unicidad y CRC, rechazando
JSON malformado, duplicado, truncado o ausente. El programa de elección
queda intacto. Se comprobó igualdad exacta del prefijo/sufijo de código,
y las cinco observaciones PMT reproducen los bytes originales al codificar
con la representación defectuosa anterior. No se descartó ningún registro.

Ocho controles pasan: A01, A06, A07, A08, A10, P01, P04, P05. Seis
candidatos presentan discrepancias discriminantes en las fronteras
aisladas: A02 ID ausente aceptado y opción distinta marcada; A03 ID
reutilizado tras cambio de generación; A04/A05 reinicio por ordinal
obsoleto (nuevo inventario o desaparición); P02/P03 PMT emitida con PID
263, reporte anterior [257,263] y selected 0. En A09 el Video sucesor
selecciona ID presente en inventario vigente; A10 protege selección manual.
A09 continúa como observación, no defecto automático. No se presupone
alcanzabilidad UI de una opción obsoleta, persistencia PID entre productores,
ni fallback. No se cambia código R03/R05 sin adjudicar transición real y
alcanzabilidad. Véase observations/qualification-results.json.

R01 y R02
---------

Windows HLS: 31 ventanas, restart: nueve actuales, epochs: 14 ventanas
lógicas y 15 callbacks actuales, todos según los oráculos existentes.
Se reprodujeron los controles históricos esperados de restart/epochs.
La secuencia baja de un productor reiniciado sigue indistinguible de
respuesta atrasada sin identidad de instancia; no se agrega umbral.

Callback X01: nueve casos, cinco controles y cuatro discrepancias
(wrong-request, wrong-epoch, wrong-version, missing-sid) en arnés con
shim legacy ok. No habilita X01 ni modifica binding; faltan autenticación,
transporte protegido, codec y correlación de transporte. Guarda R02:
baseline invoca stop sin SID, candidato preservado no lo hace; stop con
SID conocido se conserva. L01--L07 no ejecutados: no hay camino renew
cualificado ni correlación/reloj nativos ni X03. C02/C03 conservadas, C06
condicionada.

CurPos: los 13 programas se invocaron. CP01--05 y CP10 emiten valores;
se corrigió únicamente observación anidada en copias y se verificó su
equivalencia. CP10 retorna -1, no admisible en el subconjunto léxico
startSec; esto no demuestra envío productivo. CP06--09 (Float) y CP11--13
(Double, incluido literal máximo) registran incompatibilidad de retorno
Integer, aun con exit 0. No se afirma redondeo, saturación ni tipo nativo
SceneGraph. No se repiten los siete casos incompatibles.

R03 y R04
---------

fragmented-pmt: 0 modificaciones, PID 4096, sin reporte parcial, salida 0.
unsampled-pts: PID 256, PTS 3600 y 8456400, resultado 93 s, código 0;
no es duración de presentación. El arnés ts_proxy existente pasa 14
casos con bytes y CRC observados, no listener/Connect/STOP nativos.

R04: RunVodDur/ VOD_MOCK real de inc-0003: RED [90,90,0] frente a
[90,0,0]. Se incorpora una corrección acotada dentro de Ownership en
VodDurTask.brs: ReadVodRange conserva ETag (nombre de cabecera sin distinción
de mayúsculas), RunVodDur rechaza valores no vacíos contradictorios.
GREEN y REFACTOR [90,0,0] mediante el mismo arnés; las 28 observaciones de
research/duration.py son idénticas antes, después y tras refactor; bsc
sin diagnósticos. Los dobles sustituyen FetchVodRange y ExtractPtsFromTs,
por lo que no se acredita adquisición de ETag vía roUrlTransfer ni
cancelación física, If-Range, validación de ETag fuerte o comportamiento
sin validador. La compatibilidad histórica con validador ausente se
preserva; no se impone nueva política de fallback ni se afirma continuidad
PTS. El siguiente control deberá probar cabeceras nativas, ausencia,
validadores débiles y continuidad de las muestras.

R05: player_integration pasa diez controles; selector.py mixto llega al
probe de .NET de groups.py y falla por SDK ausente (traza conservada; no
se capturó código de salida del supervisor). No se repite bajo iguales
condiciones ni se inventa un mapa C#. Se conserva la corrección de
observación del selector aislado y los resultados reales.

Documentación y publicación
---------------------------

Se actualizan reach.rst y duration.rst dentro de Ownership. Las rutas
compartidas requieren recepción, conciliación y adjudicación independiente;
no se modifica workspace-evolution.json ni el manifiesto activo. Se
preservan logs originales y versiones del candidato en Git. No se ejecutan
originales, OTA, dispositivos físicos, PE ni otra construcción histórica.
Sphinx/PlantUML no acreditados en este lote. X01 deshabilitada, X02 abierta
P0 para otros lotes/AP, X03 abierta. No N4 integral, N5 ni promoción canónica.
