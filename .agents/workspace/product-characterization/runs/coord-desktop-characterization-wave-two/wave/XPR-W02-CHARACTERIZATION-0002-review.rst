XPR-WORKER-02 — Caracterización Desktop, segunda oleada
======================================================

:Control: XPR-COORD-W02-CHARACTERIZATION-0002 v1.0.0
:Assignment: XPR-W02-A0001
:Ownership: D01–D05
:Disposición local: CANDIDATE_EVIDENCE_READY_WITH_CONDITIONS
:Referencia operativa: coord-0033
:Referencia institucional: coord-0031 (sin promoción)

Custodia y autoridades
----------------------

Se recuperaron el despacho (2,579 bytes, SHA-256
76a782f5b52223ee0164038bd19e600608f6de6850b704c7de4e7302de75730d),
el checkpoint autocontenido (12,893,704 bytes, SHA-256
8708c5eeda8b3e7ec0793c6fb49e4d99476c6e1f647f0e6001b0ac007255727c),
los cuatro archivos de autoridad LOCAL-ENGINEERING y el paquete ILSpy.
Los tres checksums de autoridad, los checksums del checkpoint, los 4,301
archivos del manifiesto SHA-256 y la representación binaria de ls-tree
coincidieron. El HEAD común f8b3c90a35957b892f70711ec002574de5b1b935,
árbol 12cb955ef90cefd030488992d0ad8ba773dc3bed y 341 commits se
verificaron. No se hizo merge con la genealogía privada. Ambos
repositorios pasaron fsck estricto; se retiraron los remotos locales
creados por clone. Se preservaron la rama de transferencia privada
(e22360edf8e82e8a3baf9a22e8001a75ccc31a01, árbol
9fd46236a9fed7b2c23a3c7a9cd45be63b058417, 87 commits, 1,540 archivos)
y su padre 4106156fa0772f0589d29e1e4fb412376db5fdc7 (árbol
f98ef93a9883c237b8d466cdea86f4e8156eb724). Se verificaron nuevamente
los hashes del bundle privado y el contexto ASIS-0008 disponibles de la
oleada anterior, y los tres documentos originales bajo authority/.
El checkpoint privado oficial sigue siendo inc-0025. No se reconstruyó
el material auxiliar perdido ni se reconoció inc-0026.

Herramientas y productos inspeccionados
--------------------------------------

SDK Linux 8.0.428, Roslyn 4.11.0-3.25569.22 (3fb752d4), referencias
net48 1.0.3 y ILSpy 9.1.0.7988 fueron recuperados por identidad exacta.
ILSpy e ICSharpCode.Decompiler reportaron 9.1.0.7988. Los hashes y
longitudes se encuentran en verification.json. Se ejecutó la herramienta,
no los EXE originales. Las primeras llamadas de ILSpy sin deshabilitar
la comprobación de actualización no terminaron dentro del límite; sus
salidas no se usan como evidencia final. Las seis llamadas con
--disable-updatecheck terminaron con código 0 y stderr vacío. No se
atribuye al intento inicial una conexión externa observada.

* XuperTV-Puente-PC.exe: 39,424 bytes, PE32 I386, CLR ILOnly,
  metadata v4.0.30319, 76 métodos y 14 tipos (incluye <Module> y tipos
  generados). MVID 53ca9e99-de82-4f98-b658-93d3ba4ee187.
* XuperTV-Instalador.exe: 1,519,104 bytes, PE32 I386, CLR ILOnly,
  metadata v4.0.30319, 88 métodos y 18 tipos. MVID
  46206dbf-dcdb-4670-b3bb-cc6a65d44b46.

Las referencias exactas de ambos PE constan en
``decompilation/assembly-identities.txt``. Bridge referencia mscorlib,
System, System.Windows.Forms, System.Drawing y System.Web.Extensions;
Installer referencia mscorlib, System, System.Core, System.Windows.Forms,
System.Drawing y System.Xml. Todas declaran versión 4.0.0.0. El PEReader
lee los metadatos sin cargar ni ejecutar las implementaciones.
Los C# decompilados, IL y tipos se conservan íntegros en el bundle Git.
Son salidas de ILSpy, no las fuentes originales ni una reconstrucción
binariamente equivalente. La versión de lenguaje de la salida ILSpy
no sustituye C# 5 de las fuentes mantenibles.

Correspondencia y divergencias materiales
-----------------------------------------

Las fuentes de entrada se ubican en
``XuperTV Roku vmanguangua fixed/installer/``. Las líneas de esta sección
se refieren al AS-IS original de coord-0033, salvo indicación contraria.

Bridge: HandleSession (fuente 481–583; decompilado 432 y siguientes,
IL fin 2321) y LaunchTranscode (593 y siguientes; decompilado 815,
IL fin 3967) no son equivalentes. El ejecutable usa AudioTrackInfo,
ProbeAudioTracks con lista de pistas y parámetro multiAudio en
LaunchTranscode; la fuente emplea AudioTrack, AudioMap, propietario y
presupuesto. ClassifyAudioTrack cambia de seis parámetros con salidas
por referencia (decompilado 595, IL fin 2776) a objeto y hint (fuente
300). CanStart y sessionEpoch no aparecen en el decompilado. El retiro
sin parámetros (decompilado 1060, IL fin 4393) difiere del retiro
condicionado por propietario, SID y época de admisión (fuente 790).
No se declara equivalencia aunque coincidan Program, BridgeForm y otras
firmas. DetectEncoder (decompilado 1401, fuente 1059) admite tres
candidatos, pero ambos generadores de argumentos sólo tienen ramas
específicas QSV y NVENC. En el caso AMF se conserva la caída a libx264.

Installer: CheckGitHubUpdate (decompilado 517–599, IL fin 3746)
usa búsqueda de versión, descarga a memoria y comprobación PK y tamaño
mínimo; escribe a ruta temporal por versión. No contiene las rutas
HasUpdateAuthority, VerifyUpdateIdentity, ReadZipDirectory,
ValidateUpdatePackage, CurrentUpdate, PostPackage o RetireDownload de
la fuente vigente. Su GetPackageBytes (decompilado 477, IL fin 3647)
conserva selección externa/embebida/local. La fuente actual agrega
admisión acotada, autoridad, SHA-256, CRC y revisión de vigencia.
Las diferencias se sostienen por cuerpos de métodos y llamadas, no sólo
por nombres. No se acredita identidad de los EXE con la fuente actual.

D01-09 — Suite y semántica de ejecución
---------------------------------------

Se conservaron los 30 nombres de caso y las 16 expectativas ZIP. Los
16 originales fueron recuperados por Git show de la revisión privada
d20d0d95cf3c0859026b6e542bcc14a6ad467123 (sin incluir ZIP en Git común),
con tamaños y SHA-256 coincidentes. Los hashes se conservan en el
manifiesto de fixtures y las entradas originales de PackageAdmissionTests.
Se detectó que el despacho anterior agregaba un único NOT_RUN al faltar
el directorio, en vez de 16 resultados individuales. Se refactorizó
CaseRunner para que cada caso compruebe su entrada antes de invocar el
consumidor; la suite no retorna anticipadamente por la ausencia del
root. Se mantiene FAIL (1) sobre NOT_RUN (2) y éxito (0) sólo sin ambos.
La captura de IOException, InvalidDataException y UnauthorizedAccessException
se limita a la lectura del fixture. Las excepciones del consumidor son
fallas; el caso productivo adicional invoca UpdateManifestVersion y
comprueba esta separación. Los siete casos del arnés se ejecutaron en
.NET 8 Linux sobre el mismo CaseRunner; la denegación de lectura es
inyectada, no una prueba del permiso NTFS. Se ensayan archivo inexistente,
root ausente, tamaño, digest, aceptación, continuidad y precedencia.

D02-09 — Sesión, correlación y recursos Bridge
---------------------------------------------

Adaptación mínima local: IsCurrentOwner, IsSessionBudgetAvailable y
CanReplaceSession extraen los predicados que se usan bajo procLock;
CanStart mantiene el cortocircuito y el límite exclusivo 15,500 ms.
KillActiveStream conserva su retorno -1 ante admisión vencida/SID ajeno,
la comparación de propietario, incremento de época y separación de
recursos bajo el bloqueo. No se añade un modelo alternativo. Pruebas
nuevas invocan por reflexión los predicados reales con época vigente,
sustituida, apagada, SID atrasado y límite 15499/15500. No demuestran
interleavings de hilo ni I/O. Se retiene el escenario histórico STA
NativeOwnerProbe.cs (inc-0008) como evidencia no ejecutada.

HandleSession admite bajo época observada y comprueba propietario antes
y después de LaunchTranscode; puede perder propiedad entre la última
comprobación y SendJson (fuente 560–567). HandleHlsFile compara SID y
ruta antes y después de lecturas compartidas; el intervalo entre la
última comprobación y envío sigue siendo una frontera a caracterizar,
no una falla de ejecución acreditada. El stop con SID impide retiro
ajeno, mientras stop legado sin SID mantiene semántica anterior.
LaunchTranscode registra el proceso bajo bloqueo, dispone si el dueño
ya no puede iniciar, y espera playlist/segmento con presupuesto. La
cancelación por cambio de época requiere casos con transporte, proceso
y tiempo inyectables. No se abrió servidor ni se ejecutó FFmpeg.
Pendiente: seam del coordinador real para secuencias completas,
respuesta tardía y cancelación, más prueba nativa aislada de recursos.
No se modificó el flujo de respuesta ni se afirma corregida su carrera.

D03-09 — Audio y encoder
------------------------

Se amplían las pruebas de metadato language, hints para idioma desconocido,
prioridad de España e identidad de índice (llamada directa a
ClassifyAudioTrack), idioma no reconocible y límite de 32 pistas. Se
preserva el fallback de AudioMap para entradas ambiguas y exceso de
pistas. Se extrae BuildVideoEncoderArguments directamente de
LaunchTranscode; las tres cadenas literales no se alteran. Prueba
regresiva de los cuatro candidatos, incluida la divergencia AMF. Distinguir:
DetectEncoder devuelve un candidato que superó su sondeo, HandleSession
reporta enc, BuildVideoEncoderArguments solicita -c:v y sólo evidencia
de proceso puede determinar el encoder efectivo. En esta oleada no se
ejecutó el sondeo ni FFmpeg; D03-F01-SPIKE permanece reservado. No se
prueba audio audible, selección real ni continuidad HLS.

D04 — Admisión y revalidación Installer
--------------------------------------

No se modifica Installer. HasUpdateAuthority (539–549) exige autoridad
no nula, versión superior, tamaño acotado, digest, revisión y URL
admitidas; updateAuthority inicia nulo y no existe raíz autenticada
admitida. ReadZipDirectory (660–768) verifica EOCD, consistencia de
directorio y cabeceras locales, límites, rutas, duplicados, continuidad
sin huecos y metadatos; ValidateUpdatePackage (792–827) abre entradas
con ZipArchive, verifica longitud expandida, CRC y versión de manifest.
Se añadió vector CRC 123456789 -> CBF43926, compilado no ejecutado net48.
Los tres casos trailing/concatenated/truncated-eob mantienen rechazo
esperado. La comprobación del tamaño expandido y CRC no demuestra que
DeflateStream consuma exactamente toda la región comprimida o su EOB;
la brecha histórica sigue abierta, no se introduce el prototipo DEFLATE.
CurrentUpdate (839–844) compara época de petición y selección y objeto
de autoridad; PostPackage (856–866) vuelve a comprobar en callback.
CheckGitHubUpdate (868–934) valida, escribe CreateNew y publica, pero
la vigencia no se vuelve a comprobar después de la escritura y antes
del cambio de puntero. Propuesta precedente de revalidación no integrada;
requeriría contrato ejecutable de concurrencia. GetPackageBytes lee
rutas seleccionadas o recursos, sin acreditar revalidación de identidad
de los bytes en el momento de consumo. Registrar como brecha por
adjudicar, no ampliar autoridad ni debilitar fail-closed.

D05 — Ciclo de vida de recursos
------------------------------

Bridge: StopServer/ShutdownAll (239–257) marcan running falso, detienen
listener y retiran sesión. ProbeAudioTracks (358–416) dispone Process y
trata de terminarlo en finally; el sondeo de encoder (1059–1091) usa
finally y Dispose. KillActiveStream (790–826) desacopla proceso y ruta
bajo lock, termina/espera/dispone fuera del lock y encola eliminación
retardada. El callback de Exited verifica identidad de proceso. Las
excepciones de limpieza se silencian, de modo que no se acredita retiro
físico ni limpieza garantizada; pendiente una prueba de falla controlada
de proceso/archivo y verificación de no retirar recursos de un sucesor.
Installer: los streams de ZIP, HTTP y recursos usan using; el cierre de
formulario incrementa packageEpoch y llama RetireDownload (línea 85).
RetireDownload (847–854) borra best-effort y limpia la referencia incluso
si falla el borrado; la selección manual aumenta época sin borrar
inmediatamente la descarga previa. CheckGitHubUpdate limpia un archivo
provisional ante error de escritura; las comprobaciones de vigencia
no son una transacción de publicación. No se realizaron operaciones
de red, instalaciones ni OTA. Propuestas de seam de limpieza y
revalidación se mantienen documentadas, no materializadas como cambios
productivos de esta oleada.

Verificación, resultados y Documentation Impact
-----------------------------------------------

Dos compilaciones cruzadas net48 del candidato final devolvieron 0,
sin advertencias y con igualdad binaria (101,888 bytes, SHA-256
aebaa9f5fbd6a77a7a01c07ec595d495b5424477aab46be5edea1133b98a0f91).
48 casos: 30 conservados, 11 adicionales productivos y 7 del arnés.
0 PASS, 0 FAIL y 48 NOT_RUN en net48 por ausencia de Windows/.NET
Framework 4.8 compatible. Separadamente, siete PASS, cero FAIL y cero
NOT_RUN del arnés en net8.0 Linux, código 0. Se conserva el recibo de
Coordinación como evidencia anterior, no se confunde con el nuevo
resultado. No se ejecutó el producto original ni el candidato net48.
No se afirma equivalencia de runtime. Se conservan nueve insuficiencias
históricas y reservas nativas; no se repite la campaña metodológica
completa. La prueba de Git Gate se ejecuta al consolidar.

Impacto documental: tests/desktop/README.rst se actualiza con el estado
actual y compilación; build/commands.rst conserva comandos; este
expediente documenta divergencias respecto de los EXE originales.
Los documentos de arquitectura, contratos D04/D05, expedientes de
admisión y matriz de tareas no se cierran ni se reescriben. Coordinación
puede adjudicar el diff, revisar pre/post imágenes y disponer la
incorporación de referencias en la documentación canónica. No se
modifica BLD07, G02, X02 ni se reconoce checkpoint privado nuevo.
