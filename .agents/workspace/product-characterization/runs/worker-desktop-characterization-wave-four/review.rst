XPR-W02 — CHARACTERIZATION-0004
================================

:Control: XPR-COORD-W02-CHARACTERIZATION-0004 v1.0.0
:Assignment: XPR-W02-A0001
:Ownership: D01–D05
:Referencia: coord-0035
:Disposición: LOCAL_ZIP_CORRECTED_WITH_OPEN_RESOURCE_FAILURE_AND_NATIVE_PENDING

Preflight y custodia
--------------------

Tres documentos del despacho, dos checksums correctos. Se recuperó
coord-0035 autocontenido de Library: 13,024,672 bytes, SHA-256
40f6909a955afdb3009a5293afefcd5117ee9c3c5161d05549fb636a9267c72d.
Restauración independiente con 16 checksums, seis referencias,
347 commits, 4,380 rutas, manifiesto de bytes y fsck estricto.
HEAD e73efb1dc4d87b8eb6061d74c65daca12dbc5cbd, árbol
23d456960d8e404feadd7544920105e7c0bbe595. Rama candidata independiente.
La adjudicación INTEGRATED_LOCAL_WITH_OPEN_FUNCTIONAL_FAILURES permanece
como antecedente, no como resultado nuevo.

Custodia privada original autocontenida, 11,831,129 bytes, SHA-256
6af228d0cd820f33a554ae56f2eb74e632779cdb2a7117447be9a230e22ef6ca.
inc-0025: 4106156fa0772f0589d29e1e4fb412376db5fdc7, árbol
f98ef93a9883c237b8d466cdea86f4e8156eb724; rama parcial:
e22360edf8e82e8a3baf9a22e8001a75ccc31a01, árbol
9fd46236a9fed7b2c23a3c7a9cd45be63b058417. Git fsck estricto PASS.
Se recuperaron 16/16 ZIP por tamaño y SHA-256 desde inc-0025,
ruta research/worker02/inc-0018/fixtures. No se cambia la genealogía
privada, no se crea inc-0026, no se alteran originales previos o EXE
y ZIP distribuidos. No se repite ILSpy.

SDK 8.0.428 y referencias net48 1.0.3 recuperados porque faltaban en
el entorno actual. SHA-256 coincidentes con recepción previa; Roslyn
4.11.0-3.25569.22, runtime Linux 8.0.34. Se recuperaron las autoridades
XPR-PROJECT-CODE-QUALITY-0001 y XPR-COORD-LOCAL-ENGINEERING-0001 v1.0.0.
Identidades en preflight-identities.sha256.

D04 — corrección productiva
---------------------------

RED sobre coord-0035, 22 PASS y 3 FAIL: trailing, concatenated y
truncated-eob. Se exigía InvalidDataException; los tres eran admitidos.
CRC y longitud expandida no demuestran fin del flujo. ZipArchive ni
la posición del stream subyacente acreditan un EOB válido y exacto:
el decodificador puede consumir anticipadamente datos o devolver una
salida aparentemente completa. Se usa un escaneo estructural por rango,
sin copiar el miembro comprimido ni generar salida, previo a ZipArchive.
Se revisó DeflateLogicalProbe de inc-0017 sin trasladarlo automáticamente.

DeflateBoundary comprueba BFINAL, tipo de bloque, alineación y LEN/NLEN,
árboles canónicos (sobresuscripción, incompletitud y repeticiones),
EOB en bloques Huffman, símbolos reservados, distancia respecto al
historial, expansión exigida y consumo hasta el último byte. Se admiten
bits restantes del último byte, sin exigir relleno cero. Un árbol de
distancia vacío sólo es utilizable si no se decodifica una distancia.
Los árboles fijos se construyen una vez, las tablas dinámicas son arrays
acotados reutilizados por miembro. El contador de bits avanza con hasta
15 bits por símbolo; cada bloque consume entrada, las repeticiones se
limitan a 318 longitudes y la expansión por el tamaño declarado.
Costo lineal respecto a la entrada con costo acotado por símbolo/árbol,
memoria auxiliar constante por miembro. El segundo decodificador sigue
verificando CRC, longitud y manifest. No cambian los límites Archive
8 MiB, Expanded 8 MiB, Entries 128, Member 2 MiB, Ratio 64, Manifest
64 KiB, ni nombres, SHA-256, versión, origen o ausencia de OTA.

GREEN: 16/16 históricos (13 PASS conservados y tres RED a PASS).
19 ZIP adicionales (siete válidos, doce inválidos): almacenados,
fijos, dinámicos, mixtos, vacíos, relleno no nulo, bit final, EOB,
LEN/NLEN, distancia, datos extra y tamaños. Todos pasan; seis controles
de límites parametrizados pasan. Prueba de 6,000,000 bloques fijos
vacíos, 7,500,000 bytes, ejecutada directamente sobre el escáner real,
también PASS. No es un paquete completo ni un límite temporal contractual.
Tiempo y RSS de compilación y ejecución portable combinadas constan
en portable/resource.json. Los RED originales siguen siendo hechos
históricos; ningún fixture ni expectativa original se modificó.

D02 — respuesta y propietario
-----------------------------

El caso AS-IS anterior observaba éxito de A tras sustitución por B durante
Label. Se corrige y se renombra la prueba para exigir supresión, con
cambio de expectativa autorizado. HandleSession revalida running, época,
SID y plazo después de Log/Label y serialización, al escribir encabezado
y cuerpo. Reloj inyectable para respuesta (no altera plazo de lanzamiento).
El retorno falso sólo solicita retiro correlacionado con owner y SID;
KillActiveStream no modifica un propietario distinto. HandleHlsFile
captura época, SID y ruta, revalida después de lectura y al escribir.

SendBytes revalida tras el encabezado; si se revoca, omite el cuerpo
y cierra la conexión incompleta. No sostiene procLock durante I/O.
Ocho pruebas portables de predicado y escritor reales PASS, incluida
revocación controlada durante Write del encabezado. No elimina carrera
entre último predicado y escritura en curso ni recupera bytes aceptados.
La garantía extremo a extremo exige correlación y rechazo de mensajes
incompletos por W01 y prueba concurrente nativa. No cambia el protocolo.
Pruebas HandleSession, KillActiveStream y HandleHlsFile compiladas,
no ejecutadas: sustitución A/B, STOP A, cancelación durante presentación,
plazo vencido, misma ruta/SID con época cambiada, retiro y HLS. No se
ejecutó FFmpeg. No se acredita liberación ante excepción de transporte.

D05 — retiro y reutilización
-----------------------------

Nueve casos previos de selección/publicación/consumo/retiro PASS.
Dos nuevas secuencias PASS: SelectEmbedded (consumidor de RetireDownload
en FormClosed) reintenta pendientes y retira el seleccionado; al fallar
el retiro, una instancia nueva no conoce las rutas pendientes. No se
interpreta este PASS como recuperación duradera.

Nueva contraprueba FAIL: publicar archivo A en carpeta temporal aislada,
retener retiro por IOException, eliminar A y crear B en la misma ruta,
liberar el impedimento y reintentar. B se elimina. La expectativa de
preservar B falla realmente. No se cambia PackageSelection para ocultar
la brecha. Una comparación de contenido/ruta no acredita identidad y
deja ventana entre comprobación y File.Delete.
Propuesta pendiente: custodia exclusiva de archivos temporales,
identidad por handle de archivo y volumen en Windows, retiro ligado
al handle sin reabrir por nombre y registro duradero mínimo de retiros
con identidad, revalidación y reintentos tras reinicio. Probar archivo
sustituido, mismo contenido y nueva identidad, enlace/reparse point,
cierre, reinicio y bloqueo nativo. No asumir semántica NTFS en Linux.
Pendiente también limpieza/detención nativa de Bridge.

D01 y D03
----------

D01 conserva FAIL/NOT_RUN, los 16 fixtures originales, continuidad
y nueve ensayos del arnés PASS portable. D03 conserva expectativas,
divergencia h264_amf/libx264 y D03-F01-SPIKE reservado. No se ejecuta
encoder ni se acredita encoder efectivo. BLD07, G02, X02 y referencia
institucional no se modifican; no OTA, push o operación externa.

Compilación y ejecución
-----------------------

Dos compilaciones completas C# 5/net48 sin advertencias ni errores,
iguales binariamente: DesktopCharacterization.exe, 153,088 bytes,
SHA-256 44d0210d613e258e02276d6adf8fc64073d887bdc917aa4bc868bd284b72872c.
113 casos compilados, 113 NOT_RUN nativos, cero PASS/FAIL nativos.
Portable final: 71 ejecutados, 70 PASS, 1 FAIL (reutilización D05),
42 NOT_RUN respecto de suite completa. Retorno 1. 35 ZIP por identidad,
seis límites y un caso de costo PASS. La ejecución portable extrae
literalmente declaraciones independientes del Installer y predicados
y escritor de Bridge; no ejecuta formulario ni sustituye por modelo
Python. Dobles MemoryStream y archivos sintéticos. No se reclama
equivalencia Windows/net48. El JSON contiene disposiciones individuales;
RED y GREEN separados. Revisión semántica por el agente, no revisión humana.

Pendientes para Coordinación
----------------------------

Calificar D04 Windows/net48 con 35 ZIP y límites; revisar costo de
entradas límite nativo. Calificar D02 con secuencias completas y
transporte lento, correlación del consumidor W01 y retiro de procesos.
Adjudicar propuesta D05 de identidad y recuperación; falla abierta.
D01-09, D02-09, D03-09 y decisiones D04/D05 no se cierran automáticamente.
No se promueve el candidato ni se reconoce un nuevo checkpoint privado.
