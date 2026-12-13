XPR-W01-NATIVE-0011-01 — Cualificación independiente
=================================================

Autoridades: XPR-X02-NATIVE-0011-01 y XPR-W01-NATIVE-0011-01, v1.0.0.
Padre local e48984e7649e08b6c54ef9e2029e387c1f53f374. Referencia integrada
43ee0c134b077022a2fd040e75dabf980eca6a04 (coord-0011). Se comprobaron siete
blobs de fuentes productivas y cuatro archivos declarativos npm iguales en
ambas referencias. No se modifican fuentes productivas ni scripts compartidos.

X02: descubrimiento y adquisición delimitada
-------------------------------------------

Node 22.16.0 y npm 10.9.2 están disponibles bajo /opt/nvm; no acreditan
el perfil Node 24/npm 11. No se encontraron brs ni bsc en las rutas
examinadas. El cache del consumidor /home/oai/.npm no enumeró paquetes.
Las consultas DNS oficiales a registry.npmjs.org y nodejs.org retornaron 2.
El ambiente declara NETWORK=caas_packages_only. No se elude DNS, no se
cambia el registro, no se usan caches de otros usuarios, no se instala con
un anfitrión distinto al perfil y no se repite npm ci sin cambiar condiciones.
Los cuatro archivos declarativos permanecen idénticos; el lock de brs fija
0.45.0 y 187 entradas no raíz; bsc fija 0.73.9 y 104 entradas no raíz. Estas
cifras cuentan entradas de lock, no distribuciones únicas ni instaladas.
Se documentan rutas, hashes de ejecutables, versiones, plataforma y
resultados en native-discovery.json. No se adquirieron ni instalaron
originales nuevos. La ausencia de runtime no es RED funcional.

Para W03: separar el descubrimiento, recepción, staging, restauración y
smoke test de cada consumidor. Reutilizar locks sin exigir el SDK ni bsc
para probar brs; no detener bsc por el fallo de brs. Confirmar previamente
perfil anfitrión, acceso permitido, licencias y autorización externa.
La vía npm ci en copia privada con cache propia, --ignore-scripts,
--no-audit y --no-fund sigue condicionada a dichos controles. No se crea
un segundo aprovisionador ni se modifica build/node-tools.sh.

R01: identidad de productor y HLS
---------------------------------

Dos invocaciones separadas de FFmpeg 7.1.5 generaron HLS finito a partir
exactamente del mismo video propio, con el mismo contador de inicio.
Los cinco archivos por invocación (manifiesto y cuatro segmentos) son
idénticos byte por byte. El manifiesto final contiene media-sequence 92,
una ventana de dos segmentos y ENDLIST. Es una observación real de los
bytes emitidos por dos procesos distintos, no una reproducción de un
reinicio live ni una ejecución de ManifestProxy. Por tanto, igualdad de
manifiesto, secuencias o bytes no acredita continuidad de instancia.
Se preserva el requisito previo de identidad verificable de productor.

R02: cancelación y X01
----------------------

Se preservan guarda R02, F01-F04, S01-S20, P01/P02 y las autoridades
vigentes. No existe brs cualificado. No se ejecutan los nueve casos
(incluidos cuatro candidatos RED), ni CurPos, ni L01-L07 sin las
precondiciones. No se crea otro modelo, se cambia el binding ni se
habilita X01. La actividad de X02 fue independiente de R01, R03 y R04.

R03 y R05: PMT real distribuida en dos paquetes
------------------------------------------------

FFmpeg generó MPEG-TS propio con veinte pistas AAC etiquetadas. FFprobe
reconoció las veinte, incluidos dos PID diferentes con idioma spa (257 y
263). Se reconstruyó la primera PMT a partir de los paquetes de offsets
376 y 564; tamaño de sección 236 bytes, CRC MPEG-2 válido. La función
PatchPmtPacket, Tasks/TsAudioProxy.brs, línea 654, retorna si secEnd excede
pktOff + 188. En esta preimagen el tamaño de la PMT no puede caber en un
paquete TS de 188 bytes. Se establece un caso discriminante nuevo para
cualificar explícitamente la disposición de secciones fragmentadas (no
parche parcial ni corrupción de PSI). No se afirma que el retorno sea un
defecto: puede constituir un comportamiento de paso sin modificación.
Los dos PID spa forman un fixture de identidad de pista, no una prueba de
selección efectiva, sincronía o conservación manual en SceneGraph.
R03 requiere aún transporte y ciclo de recursos del proxy real; R05
requiere callbacks reales, identidad de pista y contenido. No se declara
una política de desempate a partir de etiquetas duplicadas.

R04: identidad de representación no acredita continuidad PTS
-----------------------------------------------------------

Se persistieron dos tramos propios de cuatro segundos de cuadros de
video a 25 fps, con el segundo remultiplexado con un desplazamiento de
90 s y señal initial_discontinuity. Su concatenación gap.ts es una sola
representación de 1,496,480 bytes. Dos peticiones HTTP locales efectivas
obtuvieron 206, mismo ETag fuerte, Content-Range y cuerpos exactos:
0-65535 y 1365408-1496479. FFprobe reconoció 200 cuadros decodificados,
200 paquetes con PTS, dos tramos de cuatro segundos de cuadros codificados
y un salto entre los paquetes de índice 99 y 100 de 7,740,000 ticks.
El indicador de discontinuidad de PID 256 está en el offset 748804,
fuera de ambas muestras. PTS inicial 3600 y final 8456400: su diferencia
entera en segundos es 93. Ocho segundos de cuadros codificados no son
una medición de duración de presentación ni prueban cómo reproduce Roku
la discontinuidad. El experimento demuestra que identidad fuerte y
muestras extremas no establecen continuidad; no autoriza duración exacta.
RunVodDur, ExtractPtsFromTs y VodPtsSeconds no se ejecutaron: los valores
observados proceden de FFprobe y la inspección de TS. Siguiente prueba:
reutilizar las muestras exactas con las rutinas reales, verificar el
resultado sin stub de PTS y clasificar el caso con el mismo runtime.
No modificar VodDurTask sin RED discriminante y disposición aprobada.

Persistencia y límites
----------------------

Los 14 archivos originales, incluyendo ambas emisiones HLS, se persistieron
antes de verificar. originals/originals.json enumera sus SHA-256. La prueba
media_characterize.py verifica esos originales, HTTP local, cuadros, PTS,
CRC y equivalencia HLS. media-results.json contiene sus observaciones;
source-identities.json vincula los siete blobs locales/integrados.
El generador tiene una opción explícita --generate y el verificador no
sobrescribe el directorio original. Para reproducción, elegir directorios
nuevos de originales y trabajo; comparar manifiesto y resultados exactos.
No se ejecutó el simulador BrightScript ni el runtime nativo SceneGraph.
Los casos son evidencia de medios y transporte independiente, no GREEN
productivo. R01-R05, X01-X03 y QG07 siguen abiertos. No se declara N5,
aceptación final, OTA, publicación remota ni promoción canónica.
