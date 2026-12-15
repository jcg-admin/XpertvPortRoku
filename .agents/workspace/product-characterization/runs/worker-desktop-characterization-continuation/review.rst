Continuación de CHARACTERIZATION-0002
====================================

:Assignment: XPR-W02-A0001
:Ownership: D01–D05
:Control: XPR-COORD-W02-CHARACTERIZATION-0002 v1.0.0
:Referencia común: coord-0033
:Padre del incremento: 2408b20923969f48554849855109b2daeb2a0e4c
:Disposición: CANDIDATE_EVIDENCE_READY_WITH_CONDITIONS

Recepción y continuidad
-----------------------

Se recuperaron los cuatro documentos consolidados y se verificaron los
tres checksums. El RST original coincide byte a byte con la copia
anterior. El MD operativo confirma el mismo alcance; el handover es
antecedente de Coordinación, no reasignación ni adjudicación del candidato
posterior. Se conservaron el Assignment, la rama privada de transferencia
(e22360edf8e82e8a3baf9a22e8001a75ccc31a01) y el checkpoint privado oficial
4106156fa0772f0589d29e1e4fb412376db5fdc7. No se reconoció inc-0026.

El padre común f8b3c90a35957b892f70711ec002574de5b1b935 (341 commits,
4,301 archivos) y el candidato previo estaban disponibles localmente.
Se verificaron el archivo del checkpoint, sus 15 checksums internos,
los tres del control de ingeniería y los tres originales de herramientas;
se mantuvieron los repositorios separados. Los 16 fixtures de la revisión
privada conservaron sus hashes. No se reconstruyeron productos perdidos
ASIS-0008. Se usaron las autoridades, fuentes y herramientas ya recuperadas.

La evidencia anterior en ``worker-desktop-characterization-wave-two``
conserva las seis decompilaciones ILSpy, los tipos, identidades PE/CLR,
contraste con fuentes y resultados anteriores. No se repitió esa campaña.
Los ejecutables distribuidos siguen sin equivalencia probada con las
fuentes, incluidas sus nuevas modificaciones. No se ejecutaron los EXE
originales. Las identidades SHA-256 anteriores y actuales se distinguen.

D01-09: ejecutor de pruebas
-------------------------

Se conservaron las 48 identidades de prueba anteriores, incluidas las 30
originales y 16 ZIP. Dos casos nuevos ejercen CaseRunner sin sustituir el
producto: FAIL anterior a un fixture ausente, y excepción de acceso del
consumidor posterior a la validación de identidad. En .NET 8 Linux los
nueve casos del arnés dieron PASS, código 0. La excepción controlada no
constituye prueba de permisos NTFS ni excepción de Installer ejecutada.
La suite net48 de 57 casos compila; todos permanecen NOT_RUN en net48.

D02-09: sesión, disponibilidad HLS y respuestas tardías
------------------------------------------------------

Bridge conserva HandleSession (línea 481), CanStart (585) y
KillActiveStream (834). En LaunchTranscode (653) se extraen directamente
BuildTranscodeArguments (630) e IsHlsReady (735). La lógica, cadenas,
condiciones de tamaño (>2048), marca EXTINF cero, búsqueda de extensión
.TS sin distinción de mayúsculas, bloqueos y presupuestos se preservan.
HandleHlsFile (749) usa IsHlsSessionCurrent (743) en los tres controles
originales: espera, antes de leer y después de I/O. No se cambia el
contrato de retorno de KillActiveStream ni el orden de retiro.

Los casos llaman los métodos reales por reflexión. Se probarán los
límites de disponibilidad y la sustitución de SID/directorio con datos
sintéticos, no un servidor o modelo paralelo. La ventana entre la última
comprobación de vigencia y el envío HTTP en HandleSession y HandleHlsFile
continúa abierta: las verificaciones previas no prueban entrega atómica.
También queda pendiente correlacionar la salida del proceso, cancelación,
retiro y nuevo propietario bajo intercalados reales. No se introdujo un
bloqueo durante la escritura de red ni se acredita que una carrera se
haya reproducido en esta interacción.

D03-09: argumentos de transcodificación
--------------------------------------

BuildTranscodeArguments conserva exactamente el formato anterior: headers,
escape de comillas, seek positivo, URL, audioMap, encoder, parámetros HLS
y rutas. Se añadió una expectativa completa independiente para un caso
AMF y controles negativos de seek y headers vacíos. Las pruebas enlazan
las fuentes reales; no ejecutan FFmpeg. AMF detectado/reportado permanece
h264_amf y su argumento libx264 en el caso estático. El encoder efectivo
no está acreditado; D03-F01-SPIKE permanece reservado. Se conservan los
casos de normalización, clasificación y selección de audio previos.

D04/D05: publicación provisional y retiro
----------------------------------------

Se revisó la propuesta histórica installer-revalidation-proposal.diff
contra la fuente actual. En CheckGitHubUpdate (885) la verificación
CurrentUpdate (839) antes del callback de UI no cubría el intervalo de
escritura del archivo provisional. Se añadió RevalidateProvisional (865)
que consulta el predicado real después de cerrar el archivo y antes de
RetireDownload, cambios a downloadedZip/customZipPath y packageEpoch.
Si la vigencia se perdió, sólo se descarta la ruta provisional propia.
DiscardProvisional (858) también se usa al fallar una escritura que creó
el archivo. Si File.Delete falla por IOException o UnauthorizedAccessException,
registra la ruta y el error mediante el Log existente.

Los cuatro casos invocan el método productivo con un predicado controlado
y archivos temporales sintéticos: vigente, vencido, vencido con handle
exclusivo, y eliminación de un archivo ya ausente. Se comprueba preservación
del archivo anterior. No invocan CurrentUpdate en un formulario real ni
simulan el flujo completo del callback STA. El caso de handle exige Windows;
no se interpreta como ejecutado. La corrección es local y no acredita
atomicidad: queda una ventana tras la segunda consulta de vigencia. No
establece autenticación del proveedor. Se conservan HasUpdateAuthority,
VerifyUpdateIdentity, ValidateUpdatePackage, UpdateLimits, el algoritmo
CRC y las 16 expectativas ZIP sin modificaciones. Sigue pendiente la
admisión DEFLATE estricta de trailing/concatenated/truncated-eob.

GetPackageBytes (437) vuelve a leer la ruta seleccionada sin verificar
la identidad de una descarga ya admitida; si desaparece, puede caer al
paquete embebido. RetireDownload (847) pierde su localizador si falla la
eliminación. Estas obligaciones D04/D05 se registran sin corregir todavía:
requieren distinguir explícitamente procedencia manual/embebida/OTA y
propiedad de cada ruta; no se acredita una revalidación de consumo ni
recuperación de archivos huérfanos. La autoridad de publicación permanece
fail-closed; no se modificó la raíz de confianza, los criterios de
admisión ni la fuente externa. No se ejecutó OTA.

Compilación, pruebas y Execution State
-------------------------------------

Roslyn 4.11.0 del SDK Linux 8.0.428 y referencias net48 1.0.3, con sintaxis
C# 5, sin restauración remota. Dos compilaciones definitivas con código 0,
ninguna advertencia, resultado binario idéntico de 109,568 bytes, SHA-256
4ae4c843dd441e6dab151b468c3e13126ef71d533827f7894de110908b8442dc.
El comando es el mismo documentado en build/commands.rst del expediente
precedente, utilizando tests/desktop/*.cs y ambas fuentes reales.

* net48: 57 compiladas; 0 PASS, 0 FAIL, 57 NOT_RUN; no hay runtime compatible.
* net8 Linux: nueve casos del arnés, 9 PASS, 0 FAIL, 0 NOT_RUN.
* Git Gate: siete regresiones PASS. No sustituyen pruebas del producto.
* D01-09: ampliación compilada y arnés ejecutado; ejecución net48 pendiente.
* D02-09: fronteras reales ampliadas, compiladas; intercalados pendientes.
* D03-09: argumentos completos caracterizados; FFmpeg efectivo no probado.
* D04: revalidación local candidata, compilada; aceptación y DEFLATE pendientes.
* D05: descarte de provisional candidato; retiro integral y STA pendientes.

Los resultados individuales están en case_results.json. verification.json
conserva hashes, pre/postimágenes y comprobaciones. No se suman los nueve
PASS Linux a los 57 casos net48. No se intentó cargar net48 con CoreCLR.

Documentation Impact y reservas
-------------------------------

Se actualiza tests/desktop/README.rst para distinguir los dos entornos y
el alcance del incremento. Este expediente complementa el anterior y no
sustituye las salidas ILSpy originales. Las rutas de arquitectura Desktop,
contratos de sesión y documentación de admisión/recursos requieren
conciliación por Coordinación después de la adjudicación; no se cambia
la documentación institucional ni los estados de tareas reservadas.
Las evidencias previas conservan sus hashes. Los cambios no modifican
BLD07, G02, X02, autoridades de custodia ni las reservas nativas. No hay
push, promoción, dispositivos, servicios externos ni subagentes.
