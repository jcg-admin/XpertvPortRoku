Cualificación dirigida BUILD-0029-01
====================================

Referencia integrada coord-0029, padre local inc-0014. La recuperación
verifica 1776 archivos y 49 checksums; BLD07, 12 actividades y 826 registros
con autoridad independiente. Se conservan 406 registros Roku históricos.

R03/R05: primer inventario y confirmación
-----------------------------------------

T06 reproduce el recorrido de StreamAndPatch a las rutinas reales de
parsing y publicación; los reportes efectivos se entregan al consumidor
OnTsProxyTracks y al recorrido del menú. Con remaining.ts, una primera
PMT válida de una pista emite PID 263, no publica inventario y permite
confirmar una opción tsidx derivada de dos tokens de variante. El control
T07 usa los primeros 564 bytes de a.ts (video MPEG-2, PID 256, sin audio):
el mismo desacoplamiento ocurre. Se distingue el estado desconocido
(invalid) del observado vacío (arreglo vacío), una pista o varias.

RED 5/16, GREEN y REFACTOR 16/16. Se retira el retorno temprano que
impedía publicar la primera PMT de cero o una pista. No se modifica la
política de selección ni el contrato XML: el índice es cero para una
pista y -1 para cero. El consumidor existente recibe el reporte vigente;
las dos opciones de metadatos ya no se ofrecen cuando se conoce el
inventario de cero o una pista. OK no inicia otra selección en estos casos.
Las PMT de una pista y video sin audio permanecen idénticas, con CRC
válido. Repeticiones no agregan reportes; cero a múltiples y de múltiples
a cero actualizan inventario. En T10 el envío falla: el reporte representa
la PMT procesada, no una entrega por el socket. Se conserva la frontera
no atómica de SceneGraph, sin acreditar transporte o interfaz nativa.

Se preservan 14 casos históricos TS, PMT fragmentada y diez observaciones
A. Cinco de seis observaciones PMT previas son idénticas; P05 cambia solo
el reporte e índice de la primera PMT de una pista, no los bytes emitidos.
Las invocaciones directas A02--A05 y A09 no se reclasifican. No se infiere
identidad universal ni se agrega fallback.

R04: contradicciones visibles en una respuesta
------------------------------------------------

RED 10/13, GREEN y REFACTOR 13/13. ReadVodRange rechaza valores ETag
explícitamente distintos presentes en el mapa, considerando nombres sin
distinción de capitalización y valores exactos. H04, H12 (valores
intercambiados entre nombres) y H13 (mayúsculas del valor) discriminan.
H05 idéntico se admite; H11 colapsado solo conserva el último valor.
Ausencia, debilidad, límites de rango y cancelación conservan sus
resultados anteriores. Las 28 observaciones de duration.py coinciden
byte por byte; RunVodDur conserva [90,0,0] con sus dobles. No se afirma
detección de duplicados perdidos por roUrlTransfer, identidad fuerte,
continuidad PTS o duración de presentación. Se conservan los 93 s como
estimación de las muestras extremas.

Evidencia y frontera
---------------------

Se reutilizan brs 0.45.0 y bsc 0.73.9 privados. Bsc valida el canal sin
advertencias ni errores. Se comprobaron las huellas de los dos originales
.NET autorizados; no se instala el SDK ni se repite el selector mixto:
las rutinas de dicho consumidor no cambian en este incremento y coord-0029
ya lo ejecutó. Se conserva su resultado CoreCLR, no net48/Windows Forms.
No se repiten los cuatro RED callback, L01--L07 ni otras pruebas sin nueva
precondición. Se conserva X01 deshabilitada, X02 P0 restante, X03 abierta,
R01 y R02 anteriores, F01--F04, S01--S20, P01/P02, C02/C03 y C06.
No se construyen ZIP/PE, originales, OTA ni dispositivos físicos.

Se preservan los intentos interrumpidos del supervisor. REFACTOR ejecuta
los tres contextos StreamCase en procesos independientes; sus salidas
concatenadas son idénticas a GREEN y cada proceso tiene código cero y
stderr vacío. La capa de observación de la regresión PMT se adaptó a
listas JSON, conservando el log incompatible original. Los manifiestos
intermedios de los generadores se distinguen de effective-programs.json,
que identifica los programas efectivamente ejecutados. El verificador
verify_results.py contrasta todos los registros, bytes PSI y CRC.
No se acredita ejecución nativa, N4 integral, N5 o promoción canónica.
