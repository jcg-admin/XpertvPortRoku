Reconstrucción autónoma de los ZIP históricos
============================================

XPR-W01-BUILD-0015-01, versión 1.0.0. Padre inc-0009; referencia
integrada xpr-integrated-0013 (coord-0015). No se alteran originales,
fuentes productivas, contratos ni scripts de otros responsables.

BLD01: perfiles declarativos y aceptación externa
--------------------------------------------------

Se derivaron dos perfiles versionados de package-results.json de
inc-0009, sin abrir los ZIP para extraer nuevamente sus metadatos.
Cada perfil conserva 72 miembros en orden, revisión y blob por miembro,
SHA-256 y tamaño sin comprimir, fecha DOS, versiones, sistema creador,
flags, atributos, extras local y central, comentarios y compresión.
El nivel DEFLATE 6 es una selección comprobada, no la identificación
histórica del empaquetador. No contiene bytes de miembros ni flujos
comprimidos. El SHA-256 original del ZIP se conserva exclusivamente en
acceptance-oracle.json, separado de la entrada del constructor.

historical_builder.py recibe repositorio Git, perfil y destino nuevo.
Verifica tipo y modo del blob, identidad de ruta, revisión, SHA-256,
tamaño, inventario y manifest; reutiliza validate_zip de inc-0009.
Se restringe el alcance a los perfiles observados: nombres ASCII,
72 miembros, flags 0, extras vacíos, versión ZIP 20 y sin ZIP64.
Otros flags/extras se rechazan, no se descartan silenciosamente. Los
límites candidatos de 128 entradas, 2 MiB por miembro, 8 MiB total,
8 MiB de contenedor y relación de expansión 64 se eligieron para
acotar estas referencias (máximo miembro 776453 bytes, suma máxima
2171866 bytes, relación máxima observada menor de 7); no constituyen
límites universales Roku. El destino se publica sin sobrescribir sólo
tras comprobar el candidato. La interfaz está en integration-contract.json.

Dos clones Git independientes sin checkout, dos invocaciones por
artefacto en destinos separados. El constructor no recibe rutas de
originales ni del oráculo; sólo consulta blobs de fuentes fijadas.
Después de las cuatro construcciones se compararon los bytes completos
con los originales independientes de la revisión integrada:

* ART-003: 1473212 bytes, SHA-256
  7ff301318e4ae7b437b9c0012272c836c769d7677dcfc6c4b0f1b09451c9aa94.
* ART-004: 1480538 bytes, SHA-256
  6138e6d4908b95d4e532ab0a80845a31519e9118dffe7e4f7a714a7d82e0fa64.

Las cuatro comparaciones resultan idénticas. Los perfiles regenerados
son idénticos. Ambiente: Python 3.13.5, zlib 1.3.1. No se identifica
la herramienta histórica exacta ni se acredita N4 integral.

RED: diez fallas en doce pruebas nuevas. GREEN: doce pruebas pasan.
Cuatro controles de integración rechazan blob, SHA-256, tamaño y
sobrescritura inválidos; siete contratos históricos se reproducen.
No se publican ZIP nuevos en Git; pueden reconstruirse con los perfiles.

BLD04: frontera del build
-------------------------

Los perfiles históricos tienen identidades distintas. El target
experimental Channel.zip mantiene build/profile.json y la ruta de
staging/validación existente; no se cambia su identidad ni se repite
inc-0009. W03 debe adjudicar el target independiente y el verificador;
W02 debe verificar los bytes y SHA-256 del recurso CLR lógico
XuperTV-v3-fixed.zip contra el Channel.zip exacto de su perfil y revisión.
No se usa la identidad de ART-003 ni ART-004 como sustituto del recurso
experimental. El empaquetado no requiere SDK .NET.

R01--R05 y frontera funcional
-------------------------------

Se comprobaron cinco preimágenes productivas y siete medios de
inc-0007/0008 idénticos entre padre local e integrada. Se prepararon
fragmented-pmt.brs (ScanAndPatchChunk, PatchPmtPacket y dependencias)
y unsampled-pts.brs (ExtractPtsFromTs, VodVideoPts, VodPtsSeconds).
Se incorporan bytes de las muestras sintéticas existentes, no modelos
Python de esas rutinas. R03: observar que la PMT distribuida no se
parchee parcialmente y conservar el informe de pistas. R04: observar
el extractor real sobre 65536 y 131072 bytes; no se presupone salida
93 ni se interpreta duración de presentación. R01 conserva ventanas
A92/B90/B92 y entrega tardía; R05 conserva PID distintos con spa.
No se acredita transporte productivo ni selección SceneGraph. Los
programas regenerables no se ejecutaron; brs/bsc no están disponibles.
Se preservan nueve callbacks, cuatro candidatos RED incluidos, trece
CurPos y L01--L07. No se repiten adquisiciones bajo las condiciones
anteriores. X01 deshabilitada, X02/X03 abiertas, R01--R05 abiertas.

La autoridad formal se actualiza en doc/channel/reach.rst. Para las
rutas compartidas de doc/ y la actividad roku-build-reconstruction se
entrega una propuesta con preimágenes. Sphinx y PlantUML ausentes;
no se acredita renderizado documental. No promoción canónica ni N5.
