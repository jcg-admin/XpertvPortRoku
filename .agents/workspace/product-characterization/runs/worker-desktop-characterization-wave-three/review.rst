XPR-WORKER-02 — CHARACTERIZATION-0003
====================================

Assignment XPR-W02-A0001; Ownership D01–D05; control versión 1.0.0.
Referencia operativa coord-0034; institucional coord-0031. Disposición
local: CANDIDATE_EVIDENCE_READY_WITH_CONDITIONS. Existe FAIL observable
en la frontera ZIP portable; no se declara aceptación funcional.

Recepción y custodia
--------------------

Los cuatro originales del despacho se recuperaron de Library; tres
checksums coincidieron. El archivo coord-0034 de 12,979,804 bytes
coincidió con SHA-256 54d58af4a41669c45ac7d3acf5109defc5b4affd882de751bfd32205d7297d4e.
El bundle autocontenido se clonó en un repositorio separado. HEAD
cd687a23fe1b48d716776c0afc1b7767bb9fb2e5; árbol
6177dbce48494a4a7afca109599ab62e2769bd02; 345 commits y 4,351 archivos.
El candidato f0cdf3550ed4941bf91ed1d2f23a104004c8565d es ancestro.
El manifiesto de los 4,351 archivos y fsck estricto pasaron. Se conservaron
las identidades de fuentes de reference.json. Los doce originales de
entrega anteriores no se readquirieron ni se repitió ILSpy.

La genealogía privada reconocida sigue en inc-0025
4106156fa0772f0589d29e1e4fb412376db5fdc7; rama de transferencia
e22360edf8e82e8a3baf9a22e8001a75ccc31a01 (sin merge ni nuevo checkpoint).
La adjudicación de CHARACTERIZATION-0002 permanece vigente. No se retoman
productos ASIS-0008 indisponibles ni los expedientes reservados.

D04/D05 — Contratos de selección, publicación, consumo y retiro
--------------------------------------------------------------

Preimagen Installer: 3d5bafc056f12a883d69e44c0ab0f088e411ba283fe8dd2e4d02c1a7ba483c26.
Postimagen Installer: 919122d23c4a69c4fd79a2e6929edb73582b23c790362e059bd55126d5c8197d.

La preimagen tenía customZipPath y downloadedZip sin procedencia en el
consumo; GetPackageBytes (antes línea 437) podía leer contenido cambiado
o caer al recurso cuando faltaba el ZIP seleccionado. RetireDownload
olvidaba la ruta aun si File.Delete fallaba. El callback tenía guardas de
vigencia, no una transacción de publicación. Se introdujo PackageSelection
(línea 39 de la postimagen) en el mismo archivo productivo, no en un
modelo de pruebas ni dependencia nueva. El archivo unitario conserva
compatibilidad con los consumidores csc históricos.

* Path nulo significa elección integrada (con el fallback local previo);
  Path no nulo sin Authority es manual; Path no nulo con Authority es
  descarga. Los caminos manuales no requieren autoridad OTA. Se rechaza
  convertir la ruta normalizada de una descarga actual o retiro pendiente
  en manual. No se garantiza identidad física frente a enlaces duros,
  reparse points o reutilización externa de nombres.
* Publish (96) comprueba vigencia antes de crear archivo y después de
  cerrarlo, con CreateNew. Si falla la segunda comprobación o la escritura,
  sólo intenta retirar el provisional creado por esta solicitud; preserva
  el predecesor/selección ajena. Si pasa, sustituye Path y Authority en la
  selección y luego reintenta retirar los archivos propios anteriores.
  La ruta real CheckGitHubUpdate (1024) conserva validación anterior y
  usa CurrentUpdate/HasUpdateAuthority como guarda en ambas consultas.
  PostPackage (1012) aún despacha y comprueba vigencia en el hilo UI.
* GetPackageBytes (575) lee mediante ReadSelected (128). La descarga
  exige la misma autoridad vigente antes y después de leer; ReadAuthorizedBytes
  (154) acota longitud a authority.Size (ya limitada por HasUpdateAuthority),
  verifica SHA-256 y entrega los bytes exactos a ValidateUpdatePackage
  (940). No reabre el archivo antes de devolver la instantánea. Si falla
  la selección explícita, no hay fallback silencioso. Esto también cambia
  deliberadamente el caso de manual ausente: rechaza en vez de instalar
  un paquete distinto. BtnInstall_Click (1334) registra la falla y retorna
  antes de encolar transporte. La identidad no impone autorización OTA
  sobre el archivo manual elegido deliberadamente.
* RetryRetirements (84) conserva una lista de rutas pendientes tras
  IOException o UnauthorizedAccessException. Reintenta al sustituir
  selección o descartar provisional, protege la ruta seleccionada y sólo
  elimina la entrada cuando File.Delete retorna. RetireDownload (990) en
  cierre usa SelectEmbedded; la cola es de memoria, no journal durable.
  No acredita recuperación tras cierre del proceso, identidad de archivo
  reutilizado externamente ni eliminación bajo NTFS. Requiere decisión
  sobre persistencia y diagnóstico de cierre si se necesita esa garantía.

Los nueve casos PackageSelectionCharacterization se ejecutaron en
.NET 8 Linux sobre las declaraciones productivas literales: 9 PASS.
Secuencias: vencimiento antes/después de escritura, sustitución manual
mientras se escribe, colisión CreateNew, consumo (válido, cambiado y
faltante), autoridad ausente/reemplazada/invalidada durante lectura,
retiro fallido seguido de reintento, procedencia manual/integrada y
retiro provisional retenido. Las fallas de borrado se inyectaron en la
frontera File.Delete; los otros efectos de disco son reales y aislados.
Las guardas se controlan por orden de invocación, no por carreras de hilos
nativos. La prueba adicional net48 de GetPackageBytes usa el ZIP stored
original y autoridad sintética; comprueba bytes, cambio, autoridad
retirada y ausencia; está compilada, no ejecutada. No se acredita
atomicidad de publicación ni revocación concurrente después de devolver
la instantánea; una futura fuente de autoridad debe definir sincronización
con las transiciones UI. Ninguna autoridad productiva se añadió.

D04 — Brecha DEFLATE observada, P1
---------------------------------

Se reutilizaron los 16 ZIP originales y sus expectativas, sin cambio de
límites ni de ValidateUpdatePackage/ReadZipDirectory/CRC. El ejecutor
portable compiló literalmente UpdateAuthority, AdmissionLimits,
UpdateLimits, RequireUpdate, UpdateManifestVersion, UpdateMember,
ReadZipDirectory, UpdateCrc, ValidateUpdatePackage y VerifyUpdateIdentity
junto con PackageSelection. Se ejecutó el código de los casos originales.
13 PASS, 3 FAIL. Los casos trailing, concatenated y truncated-eob
esperaban InvalidDataException y el método retornó normalmente en net8.
No se observó rechazo efectivo en esa frontera; no se extrapola a net48.

Hipótesis discriminada: CRC y longitud descomprimida no demuestran el
consumo completo del flujo comprimido ni un EOB final. La estructura ZIP
acota compressedLength, pero ZipArchiveEntry.Open no expone el estado de
fin ni los bits consumidos. Propuesta separada para Coordinación: admitir
un verificador raw DEFLATE que demuestre final de bloque final, EOB
cuando aplique y consumo hasta el último byte comprimido (sin exigir
bits de padding arbitrariamente nulos); rechazar bytes completos
posteriores, concatenación o fin prematuro. Mantener los límites de
Archive, Expanded, Entries, Member, Ratio y Manifest vigentes y comprobar
la expansión incremental antes de asignar/multiplicar. Contrastar todos
los válidos y negativos originales, incluidos stored y manifiesto
comprimido; agregar contraejemplos de bloques válidos y truncamiento.
No incorporar automáticamente el prototipo previo ni aprobar otro
presupuesto experimental. La admisión de actualización no se habilita;
la raíz sigue ausente, los tres FAIL siguen abiertos, D04 fail-closed
es obligación y no un veredicto de suficiencia del método ZIP.

D02 — Secuencias productivas Bridge
----------------------------------

Preimagen Bridge: a9abb3101f0396441a0e34d0f1c9ae68fa7a545bb661da23038572f470f4132b.
Postimagen Bridge: 34f7b3d5978de316112cc0776b0d562a67df45f1be74c484aed409cd1485f3af.

HandleSession (492) admite SessionOperations (483): producción enlaza
ProbeAudioTracks, LaunchTranscode, GetBridgeTempRoot, Log y SetStreamLabel.
La secuencia original, CanStart (603), KillActiveStream (852), SID y
generación no se duplican. Stream generaliza NetworkStream; SendBytes
conserva escritura real de encabezado y cuerpo. HandleHlsFile (767)
permite controlar la lectura del segmento; no mantiene procLock en la
E/S. KillActiveStream permite capturar la acción de limpieza programada;
producción conserva ThreadPool, demora histórica y borrado. No cambia
CanStart ni BuildTranscodeArguments ni BuildVideoEncoderArguments.

Seis casos net48 compilados y no ejecutados:

* Cancelación durante lanzamiento controlado y durante sondeo: comprobar
  que se pierde la época, no se publica sesión y no se lanza después de
  cancelar durante sondeo.
* A retenida en lanzamiento: reentrar al HandleSession real de B; A no
  retira a B y STOP con SID A devuelve -1. No se inicia proceso real.
* A retenida en presentación tras CanStart: reentrar al HandleSession
  real de B y esperar observar 200 con SID A mientras B es vigente.
  Este caso caracteriza la brecha, no la declara corregida. Si se ejecuta
  y PASS, sólo confirma el contraejemplo esperado; una corrección de
  contrato requerirá cambiar explícitamente esa expectativa. No tomar
  procLock durante transporte. Decidir protocolo/consumidor con Coordinación.
* Sustitución de SID/directorio durante lectura HLS: esperar 404 y
  conservación del directorio sucesor. La lectura del archivo es real;
  la sustitución se inyecta en la frontera de lectura.
* Retiro diferido: capturar acción del directorio anterior, instalar
  sucesor controlado y ejecutar la acción real; esperar que sólo se
  elimine el anterior y STOP antiguo no modifique el sucesor.

Las pruebas construyen estado de BridgeForm sin llamar constructor, usan
reflexión sobre campos y dependen de net48/WinForms para cargar el tipo;
la memoria no reproduce sockets ni WinForms. Son intercalados por
reentrada, no evidencia de sincronización entre hilos. LaunchTranscode
(671) sigue como dependencia sustituida en esos casos: no se cualifica
arranque de proceso, señales de salida, tiempo real de vencimiento ni
fallas de terminación/limpieza. Sigue pendiente el seam del productor,
reloj y fallas de liberación; no se retira ningún directorio del sucesor
en una ejecución observada porque los casos aún son NOT_RUN.

D01 y D03 — Ejecución, preservación y obligaciones
-------------------------------------------------

57 casos preservados, 16 nuevos (9 selección, 6 Bridge, 1 consumo real).
73 compilados dos veces con Roslyn 4.11.0, C# 5, SDK 8.0.428 y referencias
net48 1.0.3 ya recuperadas, sin restauración remota ni advertencias.
DesktopCharacterization.exe 132608 bytes SHA-256
f49e33d467aa68679e0f01c999eee7f2d5f08596e726d8e3a555cfe8599e52b3.
Resultado 73 NOT_RUN net48; 0 PASS, 0 FAIL. No se modificó CaseRunner,
por lo que no se repitió la regresión de nueve casos del arnés; sus
PASS históricos de coord-0034 se preservan, no se suman a esta oleada.
Las siete regresiones Git Gate sí se ejecutaron correctamente.

La ejecución Linux utiliza .NET 8.0.34, las declaraciones literales de
Installer extraídas mediante run_portable_characterization.sh, no un
ensamblado net48 ni simulación de WinForms. Registra SHA-256 de fuente,
declaraciones, entrada y binario. La clase envolvente MainForm estática
es sólo contenedor de las declaraciones extraídas; no crea ni sustituye
una ventana. Se enlazan CaseRunner y pruebas originales. 25 ejecutados,
22 PASS, 3 FAIL, código 1; otros 48 casos no ejercitados en este runtime.
Las 16 entradas ZIP se verificaron por tamaño y digest antes de consumir.
No confundir la ejecución de esa frontera con la ruta UI o autenticación.

Procedimiento Windows en tests/desktop/README.rst: aportar Windows x64
con .NET Framework 4.8 compatible, directorio temporal escribible,
DesktopCharacterization.exe con hash comprobado y los 16 ZIP privados
con fixture-identities.sha256. Capturar versión/arquitectura, Release del
runtime, hashes, stdout, stderr, código de salida, efectos y excepciones.
No ejecutar EXE distribuidos, OTA, FFmpeg ni dispositivos ajenos. No se
necesita una nueva adquisición de SDK, Roslyn, ILSpy ni referencias.

D03 conserva las pruebas, selección y argumentos. D03-F01-SPIKE reservado:
AMF detectado/reportado frente a libx264 solicitado; encoder efectivo no
acreditado. No se cambia esa política ni se ejecuta FFmpeg.

Documentation Impact y disposición
----------------------------------

Actualizados tests/desktop/README.rst, doc/architecture/installer-flow.rst,
doc/architecture/bridge-flow.rst y notas de sus PlantUML históricos. Se
conservan RID y evidencias históricas; diagramas no renderizados en esta
oleada. No se modifican decisiones institucionales, BLD07, G02, X02,
AUT-01–07, SEM-05, N01–N08. D01: compilado; ejecución portable con FAIL
explícitos, Windows pendiente. D02: seam productivo y pruebas compiladas,
concurrencia y proceso nativos pendientes. D03: preservación. D04: avance
parcial de identidad/selección, DEFLATE no cualificada. D05: retiro y
reintento en memoria verificados en frontera portable, limpieza de proceso,
NTFS, cierre y recuperación durable pendientes. No cierre funcional ni
promoción; no STOP general. La aceptación corresponde a Coordinación.
