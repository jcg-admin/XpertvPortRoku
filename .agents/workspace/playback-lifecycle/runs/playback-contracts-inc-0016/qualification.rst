Cualificación de seek, campos Task e identidad de pista (inc-0016)
==================================================================

Instrucción XPR-W01-BUILD-0031-01, versión 1.0.1. Padre local
c6dd83cfda8fc5003c63d71f910fa448dbb8cd66; revisión activa coord-0031.
Se materializaron y ejecutaron los 14 contratos sobre rutinas reales con
dobles delimitados. Se admitieron 58 registros: ocho contratos conformes
en su alcance y seis caracterizaciones. No se acreditó otro RED del
producto; no se modificó código de producción ni se impuso fallback.

SK01--SK05: captura >3, consumo único por Video o Bridge y resets
observados; STOP y cambio de contenido invalidan seek previo. El mismo
Video, sin identidad del intento, admite playing tardío inyectado y
puede modificar estado o consumir una nueva intención de 19. El fallback
conserva 12 hasta playing; timer duplicado inicia una vez; error Bridge
no restaura intención. Adjudicar procedencia del evento y restauración
tras error, sin inferir que el orden sintético ocurre en Roku.

AT01--AT05: los callbacks retirados no mutan sucesor. El JSON antiguo
se rechaza al diferir del actual; la doble lectura detecta el cambio
inyectado. Una mezcla de índice 0 nuevo y JSON anterior de dos pistas
se admite si ambas lecturas del JSON son iguales: PID 257 aparente
frente a 263 del siguiente inventario. -1 con lista no vacía se admite.
Dos ready vigentes invocados producen dos PlayUrl; error y stop retiran
propietario, fallback una vez. En AT05 se consumen 564 bytes y el doble
acepta 188 antes de -1; la PMT procesada del tercer paquete no fue
aceptada. Se concilia reporte [263] con el consumidor; el error vigente
retira el inventario. No se afirma entrega nativa ni atomicidad.

AS01--AS04: con objetivo ordinal 1, PMT reordenada prepara PID
263/257/257/263; al desaparecer la activa se observan 257/263/ninguno/263
con índices 1/0/-1/1. CRC válidos. Al sustituir productor se incrementa
serial, se descarta inventario y persiste objetivo manual 1; no es
identidad universal. Menú exige nuevo OK incluso con lista idéntica y
serial distinto. A02--A05 directos y A09 no se reclasifican.

A04: controles de admisión de evidencia RED 9/11, GREEN y REFACTOR
11/11. Se reforzó el inventario obligatorio de fuentes y la comprobación
de prefijos de fixtures. No se alteró el intérprete ni las fuentes reales.
Se conserva la primera invocación fallida por --root relativo y las
observaciones preliminares. Las pruebas usan brs 0.45.0 restaurado offline
porque node_modules privado no persistió. Sin nuevas adquisiciones,
ZIP, PE, OTA, HTTP nativo o SceneGraph integral. BLD07 12/988 sólo bajo
la autoridad vigente. X01 deshabilitada; X02 P0 y X03 abiertas.

Reproducción desde Git: ejecutar prepare.py con repositorio y directorio
nuevo, execute.py con brs privado y rutas absolutas, evaluate.py con
repositorio, programas, logs y JSON de salida; test_evidence.py valida
la admisión. Los archivos programs/manifest.json y qualification-results.json
conservan las identidades, oráculos y límites por contrato. backlog.json
preserva estado, dependencia, evidencia y siguiente operación.
