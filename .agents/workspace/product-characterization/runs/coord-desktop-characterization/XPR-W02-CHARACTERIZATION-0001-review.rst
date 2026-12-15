XPR-WORKER-02 — Revisión técnica de caracterización
===================================================

:Control: XPR-COORD-W02-CHARACTERIZATION-0001 v1.0.0
:Assignment: XPR-W02-A0001
:Transferencia: XPR-COORD-HANDOVER-W02-0002
:Disposición local: CANDIDATE_EVIDENCE_READY_WITH_CONDITIONS
:Estado de pruebas: AUTHORED_NOT_COMPILED_NOT_EXECUTED
:Fecha: 2026-12-15

Custodia y referencias
---------------------

Se recuperaron 15 originales (2 custodia, 4 despacho, 8 referencia, 1
contexto). Los 3 checksums del despacho y los 7 de la referencia
coincidieron; los bundles, informe de transferencia y contexto también
coincidieron con tamaño cuando fue prescrito y SHA-256. Se verificaron
los tres documentos de autoridad contenidos en el contexto original.
No se repitió el preflight histórico. Se reconstruyeron dos repositorios
vacíos independientes, sin merge, sin origin remoto y sin modificaciones
sobre sus ramas reconocidas.

* Privada: worker-02-asis-0008-partial-recovery, 87 commits, 1540 archivos.
  HEAD e22360edf8e82e8a3baf9a22e8001a75ccc31a01; Tree
  9fd46236a9fed7b2c23a3c7a9cd45be63b058417. Padre directo oficial
  4106156fa0772f0589d29e1e4fb412376db5fdc7; Tree
  f98ef93a9883c237b8d466cdea86f4e8156eb724. El único cambio es
  custody_recovery.json (663 líneas). No se reconoce inc-0026.
* Común: coord-product-contracts, 330 commits, 4287 archivos.
  HEAD daee21fd0301a126835cde746323053053bb65f4; Tree
  fa1d419468a54afa354e9d424482b2d7cc1d7e8f. coord-0031
  (21c9c8415432e9fa060618cd4348eec351a61644) es ancestro.
* Ambos bundles autocontenidos pasaron bundle verify y fsck --strict
  --full; los directorios de trabajo originales estaban limpios.
  El bundle diferencial del despacho requiere la referencia común y
  pasó bundle verify allí; no se aplicó a ninguna genealogía.
* ASIS-0008: SUPERSEDED_BY_PRODUCT_CHARACTERIZATION_OUTPUTS_UNAVAILABLE.
  No se recuperaron ni reconstruyeron productos auxiliares perdidos.

D01-09 — Revisión de pruebas existentes
--------------------------------------

Localizadores siguientes corresponden a la referencia común congelada,
no a los números desplazados por el cambio candidato. Las fuentes reales
bajo ``XuperTV Roku vmanguangua fixed/installer/`` conservan SHA-256:

* XuperTvBridge.cs:
  6a9b4b19db2e5960cd32cb2a60c73c68027770dd347c69410a2beab26c43f2a6
* XuperTvInstaller.cs:
  1a6bd1ddd61956c98f8e0e8961bb7e709212fd3f553a13f5d8e7d500f670c733

Se revisaron las 14 llamadas Run de DesktopCharacterization.cs:190-203
(seis Bridge y ocho Installer) y las 16 declaraciones RunPackageCase de
PackageAdmissionTests.cs:15-94. Los siguientes son juicios estáticos,
no resultados de pruebas ni confirmación del comportamiento del CLR.

.. list-table:: Casos Bridge (6)
   :header-rows: 1
   :widths: 34 22 44

   * - Caso
     - Prueba / fuente
     - Revisión
   * - LanguageAliasesAreNormalized
     - 63-69 / 284-298
     - es-MX, fre, cadena inválida y null coinciden con ramas; cast
       (object)null crea un argumento, no un arreglo params nulo.
   * - LatinSpanishPrecedesEnglish
     - 71-79 / 300-356
     - Latino prioridad 0, inglés 3, índices de audio 1 y 0; default y
       metadata corresponden al orden de salida.
   * - EqualPriorityRetainsInputOrder
     - 81-89 / 314-355
     - Empate español 1, desempate por índice explícito.
   * - AmbiguousAudioPreservesAllTracks
     - 91-95 / 326-331
     - Stream de entrada distinta de 0 activa mapa opcional general.
   * - MissingAudioUsesOptionalMap
     - 97-100 / 344
     - Sin pistas detectadas devuelve mapa opcional general.
   * - SixTrackPriorityPreservesIdentity
     - 102-118 / 300-355
     - Orden 2,4,1,3,5,0 coherente con prioridades 0,1,3,4,4,5.
       Comprueba sólo orden de índices, no metadata de las seis pistas.

.. list-table:: Casos Installer sin ZIP (8)
   :header-rows: 1
   :widths: 34 22 44

   * - Caso
     - Prueba / fuente
     - Revisión
   * - ManifestReturnsDeclaredVersion
     - 120-124 / 589-605
     - Clave canónica, único entero positivo: 50.
   * - DuplicateManifestVersionIsRejected
     - 126-131 / 594-605
     - Conteo doble rechazado por RequireUpdate.
   * - ManifestWithoutVersionIsRejected
     - 133-138 / 594-605
     - Conteo cero rechazado.
   * - NonCanonicalVersionKeyIsRejected
     - 140-145 / 598-602
     - Comparación insensible reconoce clave; exacta exige minúsculas.
   * - OversizedManifestIsRejected
     - 147-152 / 591
     - Tamaño superior al límite explícito.
   * - ExactDownloadLimitPreservesBytes
     - 154-162 / 551-564
     - MemoryStream; igualdad de bytes vía Base64 y límite inclusivo.
   * - ExcessDownloadBytesAreRejected
     - 164-171 / 559
     - Exceso rechazado antes de escribir.
   * - UpdateSourceSyntaxIsRestricted
     - 173-186 / 531-537
     - HTTPS absoluto sin usuario, query o fragmento; no acredita
       autoridad autenticada ni acceso de red.

Casos ZIP: 16/16 recuperados por git show de d20d0d95cf3c0859026b6e542bcc14a6ad467123,
``research/worker02/inc-0018/fixtures/``. Los 16 tamaños y SHA-256 se
verificaron contra historical_test_review.json; también coincidieron
literalmente nombre, tamaño, digest, versión, tamaño y digest autorizados,
resultado esperado e identityOnly de los 16 casos declarados. Se verificó
el SHA-256 de los 11 consumidores históricos listados en el recibo, sin
compilarlos ni ejecutarlos. Los ZIP permanecen fuera del Git común.

.. list-table:: Casos ZIP y frontera productiva
   :header-rows: 1
   :widths: 25 15 60

   * - Fixture
     - Esperado
     - Frontera y observación estática
   * - stored
     - Admitir
     - 660-767, 792-827; perfil permitido, sin resultado observado.
   * - deflated
     - Admitir
     - Igual; descompresión real ZipArchive y CRC.
   * - multiple
     - Admitir
     - Igual; entradas múltiples, cardinalidad y contenido.
   * - compressed-manifest
     - Admitir
     - 817-823; manifest comprimido y versión.
   * - no-manifest
     - Rechazar
     - 745-746; ausencia de manifest.
   * - wrong-version
     - Rechazar
     - 822-823; bytes válidos con versión autorizada distinta.
   * - ambiguous-version
     - Rechazar
     - 589-605 y 822-823; conteo de clave.
   * - identity-mismatch
     - Rechazar
     - 829-837; sólo identidad SHA-256, sin validar ZIP.
   * - identity-size
     - Rechazar
     - 831; sólo tamaño, sin validar ZIP.
   * - crc
     - Rechazar
     - 814-820; longitud/CRC de contenido expandido.
   * - trailing
     - Rechazar
     - 792-827; no se observa comprobación explícita de consumo lógico
       exacto de DEFLATE. Riesgo funcional; expectativa intacta.
   * - concatenated
     - Rechazar
     - Misma reserva sobre límites lógicos; expectativa intacta.
   * - local-name
     - Rechazar
     - 726-734; identidad de cabeceras locales y centrales.
   * - truncated-eob
     - Rechazar
     - Misma reserva sobre terminación lógica; expectativa intacta.
   * - duplicate
     - Rechazar
     - 711; colisión de rutas.
   * - ratio-over
     - Rechazar
     - 703, 742; límites de expansión.

El arnés histórico reportaba aceptación de trailing, concatenated y
truncated-eob en la base y rechazo con el scanner experimental. No se
traslada ese resultado a net48 ni se incorpora dicho scanner. Se mantiene
la posibilidad de una falla funcional o de un comportamiento dependiente
del runtime. Reject<InvalidDataException> desenvuelve la excepción del
producto; una excepción distinta queda visible como FAIL, no como rechazo
aceptado. No se ajustó ninguna expectativa para evitar fallas.

Reflection y frontera de inicialización
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

* DesktopCharacterization.cs:16-33 busca método privado estático por
  nombre. Los siete nombres usados se corresponden con una sola firma:
  BridgeForm.SanitizeIsoLang(string), AudioMap(string,string);
  MainForm.UpdateManifestVersion(byte[],int), ReadUpdateBytes(Stream,int),
  IsAdmittedUpdateSource(string), VerifyUpdateIdentity(byte[],UpdateAuthority)
  y ValidateUpdatePackage(byte[],int,AdmissionLimits) (siete nombres en
  total). No se detectó sobrecarga de estos métodos en la fuente congelada.
  La resolución por nombre sería frágil ante sobrecargas futuras; no es
  falla concreta de la fuente actual.
* Installer:487-522 declara UpdateAuthority privado con constructor
  interno (int,int,string,string,string,string), AdmissionLimits y campo
  privado estático UpdateLimits. PackageAdmissionTests.cs:104-129 usa
  tipos y flags compatibles, sin construir MainForm.
* ExceptionDispatchInfo, ZipArchive, MemoryStream, SHA256 y reflexión
  pertenecen al perfil net48. El punto de entrada excluye ambos Program.Main.
  El inicializador estático de Installer (57-58,406-430) consulta el recurso
  embebido; sin recurso retorna 0, sin instanciar la UI. No acredita versión
  distribuida. La inicialización real sigue sin ejecutar.
* El proyecto lista cuatro archivos fuente (dos pruebas, dos productos),
  net48, LangVersion 5 y StartupObject
  XpertvPortRoku.Tests.DesktopCharacterization. No se identificó sintaxis
  posterior a C# 5 en las pruebas o fuentes enlazadas en revisión estática;
  no se afirma que un compilador haya validado la sintaxis.

Deficiencia y corrección candidata
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

En la base, PackageAdmissionTests.cs:101-103 lee el fixture dentro de
Run. ReadFixture (135-151) puede fallar por inexistencia, acceso, tamaño
o digest sin llamar a ninguna función productiva; Run:49-61 reporta FAIL.
Esto confunde falta de precondición con falla de prueba. El Main:204-210
sólo distingue NOT_RUN cuando falta el directorio completo.

Se separa ReadFixture del bloque de ejecución de producto; se reporta
NOT_RUN individual ante InvalidDataException de identidad de fixture,
IOException o UnauthorizedAccessException. Se conserva la validación de
bytes y SHA-256, y se usa la misma instancia de bytes verificados para el
producto. La captura no envuelve reflection ni VerifyUpdateIdentity ni
ValidateUpdatePackage. Se contabiliza notRun; código de salida 1 tiene
precedencia si hay FAIL, 2 cuando sólo hay NOT_RUN, 0 sólo si todos pasan.
Se mantiene el NOT_RUN de grupo por directorio no disponible. No se
agregaron casos de producto ni dependencias. El comportamiento corregido
no ha sido compilado ni ejecutado. Los errores de entorno inesperados
fuera de los tres tipos previstos no se declaran resultados de producto;
su manejo ulterior dependerá de evidencia de ejecución autorizada.

D02-09 — Sesión y propiedad de Bridge
-------------------------------------

* HandleSession:481-583 es de instancia y toma NetworkStream, rawJson,
  reqHost. Captura época bajo procLock (485-486), valida disponibilidad de
  FFmpeg y JSON/URL (487-535), solicita admisión (537-542), sondea y lanza
  hasta tres URL con fallback de encoder (545-575), publica JSON con SID,
  URL y encoder (562-568); evita responder por falla si perdió propiedad
  (577-582). La comprobación previa a publicar no equivale a respuesta
  atómica: una respuesta retenida puede conservar un SID anterior.
* CanStart:585-591 exige running, misma época y presupuesto menor de
  15500 ms bajo bloqueo. Entradas: owner, Stopwatch; efectos observables:
  bool y ausencia de modificación de estado. Reservas: tiempo real y
  concurrencia. Su cuerpo no requiere I/O, pero es miembro de BridgeForm.
* KillActiveStream:790-826 exige época de admisión vigente, SID esperado
  concordante y owner vigente. Un owner obsoleto retorna época actual
  sin retirar recursos; sin owner se incrementa la época; con owner
  vigente se retiran los recursos sin incrementarla (permite fallback).
  Extrae y limpia referencias bajo bloqueo, mata/espera/dispone proceso
  fuera del bloqueo y encola eliminación de directorio. Observables:
  época, SID, proceso, directorio y efectos de limpieza.
* La construcción BridgeForm:68-73 inicializa UI y registra Load y cierre.
  No hay frontera segura para invocar HandleSession directamente sin
  formulario, transporte y efectos externos. No usar objetos sin
  constructor para simular un formulario ni copiar métodos en otro modelo.
* Adaptación mínima propuesta (no implementada): separar la propiedad de
  sesión y su bloqueo de la UI en un componente productivo invocado por
  BridgeForm, conservando una única fuente de verdad; inyectar reloj o
  presupuesto, retiro de proceso y directorio; aislar escritura de
  respuesta de la conexión, sondeo y lanzamiento de FFmpeg. No extraer
  lógica duplicada. Las pruebas deberán invocar esas implementaciones
  reales y controlar barreras sólo en las dependencias/efectos externos.
  Esta adaptación requiere autorización de modificación productiva.

Escenarios recuperados, no ejecutados: inc-0016/bridge-directed/BridgeDirected.cs
(755-764,800-812,915-941) retiene respuesta A, admite B/C, verifica SID
único, retirada de A/B, 409 ante stops obsoletos y preservación de C;
inc-0017/bridge/BridgeDirected.cs (755-764,915-935) retiene respuesta,
admite sucesor, lo detiene y comprueba que la respuesta anterior no
resucite propietario. Ambos arneses históricos introducen barreras
BeforeAdmission/BeforeResponse, clases extraídas y dependencias de
transporte/proceso; no son pruebas de la fuente enlazada actual. Sus
escenarios son insumos de contrato, no código a importar ni resultados
reproducidos. Conservar distinción respuesta antigua vs propietario
actual, liberación de proceso/directorio y parada obsoleta. No ejecutar
consumidores ni abrir sockets.

D03-09 — Audio real y encoder
----------------------------

SanitizeIsoLang:284-298 normaliza alias y tags de tres letras, no prueba
ISO completo. ClassifyAudioTrack:300-316 usa pistas de texto/hint sólo
cuando el tag normalizado es und, asigna prioridades latino 0, español
1, España 2, inglés 3, otros/und 4 y portugués 5. AudioMap:318-356
asigna ordinal relativo de audio (no índice absoluto de stream), preserva
orden al empatar y emite disposición y metadata de salida; mapa general
opcional si no hay pistas o hay ambigüedad. Las seis pruebas verifican
normalización, orden, fallback y algunos argumentos exactos, no resultado
sonoro. Brechas: clasificación explícita España, hint en und, metadata
por cada una de las seis pistas, límite 32 y reportes incompletos. No se
escribieron casos nuevos. El escenario histórico inc-0017:888-913 distingue
ClassifyAudioTrack, AudioMap y ProbeAudioTracks, que requiere proceso real.

ProbeAudioTracks:360-410 tiene sondeo FFmpeg con stderr, límite 65536,
presupuesto compartido, cancelación y retiro del proceso. LaunchTranscode:
593-702 construye argumentos (621-625), publica estado bajo procLock,
inicia proceso, escribe HLS y espera archivos; DetectEncoder:1059-1094
prueba candidatos qsv, nvenc, amf mediante proceso y resultado de salida.
La selección efectiva de pistas requiere ejecución FFmpeg y observación
del artefacto, no inferencia del string. D03-F01: DetectEncoder admite
h264_amf (1061); LaunchTranscode sólo tiene ramas qsv/nvenc (603-610) y
cae en libx264 (613), mientras HandleSession comunica enc (566). Se
confirma estáticamente la divergencia potencial reportado/argumento;
no se afirma encoder efectivo de una ejecución. D03-F01-SPIKE reservado.
No se autoriza proceso, sondeo, HLS, ni campaña adicional.

Preflight exclusivamente estático y comando propuesto
------------------------------------------------------

build/profile.json fija SDK 8.0.428, net48 1.0.3, C# 5, las cinco
referencias comunes y System.Web.Extensions/System.Xml/System.IO.Compression.
El recibo original identifica los dos paquetes por tamaño y SHA-256 y
los ocho ensamblados de referencia; también identifica csc.dll y
Microsoft.CodeAnalysis.CSharp.dll. No se buscaron ni materializaron los
paquetes del SDK/referencias en este entorno: sus bytes de herramientas
no se verificaron de nuevo. El recibo declara extracted=false,
installed=false, executed=false. El preflight de disponibilidad efectiva
está pendiente de Coordinación; ningún SDK fue activado. No se usa
``dotnet build`` ni restore. El comando de compilación, condicionado a
la autorización y materialización local verificadas, es el siguiente.
``REPO`` debe apuntar a la rama candidata recuperada, ``SDK_ROOT`` a la
raíz local extraída del SDK aprobado, ``NET48_ROOT`` a
build/.NETFramework/v4.8 del paquete aprobado; no son rutas ya verificadas.
Verificar previamente hashes del recibo y rutas absolutas. Ejecutar en
entorno aislado sin red, con salida desechable no versionada:

.. code-block:: bash

   : "${REPO:?}" "${SDK_ROOT:?}" "${NET48_ROOT:?}"
   set -e
   export DOTNET_ROOT="$SDK_ROOT"
   export DOTNET_MULTILEVEL_LOOKUP=0
   export DOTNET_CLI_TELEMETRY_OPTOUT=1
   export DOTNET_SKIP_FIRST_TIME_EXPERIENCE=1
   export DOTNET_CLI_HOME="$(mktemp -d)"
   out="$(mktemp -d)"
   product="$REPO/XuperTV Roku vmanguangua fixed/installer"
   "$SDK_ROOT/dotnet" "$SDK_ROOT/sdk/8.0.428/Roslyn/bincore/csc.dll" \
     -nologo -noconfig -nostdlib+ -target:exe -deterministic+ \
     -platform:anycpu -langversion:5 -debug- -optimize- \
     -main:XpertvPortRoku.Tests.DesktopCharacterization \
     "-out:$out/DesktopCharacterization.exe" \
     "-r:$NET48_ROOT/mscorlib.dll" \
     "-r:$NET48_ROOT/System.dll" \
     "-r:$NET48_ROOT/System.Core.dll" \
     "-r:$NET48_ROOT/System.Drawing.dll" \
     "-r:$NET48_ROOT/System.Windows.Forms.dll" \
     "-r:$NET48_ROOT/System.Web.Extensions.dll" \
     "-r:$NET48_ROOT/System.Xml.dll" \
     "-r:$NET48_ROOT/System.IO.Compression.dll" \
     "$REPO/tests/desktop/DesktopCharacterization.cs" \
     "$REPO/tests/desktop/PackageAdmissionTests.cs" \
     "$product/XuperTvBridge.cs" "$product/XuperTvInstaller.cs"

No es un comando ejecutado. La compilación cruzada no habilita la
ejecución net48 en Linux ni Windows STA. No incluye recurso de
distribución, no prueba equivalencia de binarios. Para autorización de
ejecución posterior: proporcionar runtime net48 aislado y directorio
de los 16 ZIP verificados; capturar resultados por caso y código de
salida. No autorizar automáticamente a partir de este preflight.

Candidato Git y verificación
----------------------------

Rama worker-02-desktop-characterization-candidate (separada de privada
y de coord-product-contracts). Padre:
daee21fd0301a126835cde746323053053bb65f4. HEAD:
077fb48a3fc44a5b59376f1b0df5199818fe41ca. Tree:
d78c6d1d712b4a2ed17ed076146bfc8c68e8225a.
Tres rutas cambiadas exclusivamente bajo tests/desktop/: DesktopCharacterization.cs,
PackageAdmissionTests.cs y README.rst (39 adiciones, 6 eliminaciones).
Autor Nestor Monroy, committer jcg-admin, cuatro variables GIT_* explícitas.
El primer commit local tuvo un mensaje con literal de salto de línea y
Git Gate lo rechazó; se corrigió mediante amend antes de exportar. El
commit final pasó Git Gate institucional (identidades y sintaxis); revisión
semántica manual del asunto en inglés, imperativo y propósito efectuada.
Git diff --check, fsck --strict --full, recuperación independiente del
bundle sobre la referencia común, aplicación del diff, igualdad de
postimagen y reversión exacta verificadas. No se realizó push/promoción.

Disposición de tareas y condiciones
-----------------------------------

* XPR-TSK-ASIS-D01-09: revisión estática y preparación candidata completas;
  pendiente adjudicación y autorización específica para compilación y
  ejecución; herramienta no materializada ni activada localmente.
* XPR-TSK-ASIS-D02-09: fronteras y escenarios identificados; requiere
  decisión de Coordinación sobre adaptación de la implementación real.
* XPR-TSK-ASIS-D03-09: revisión de seis casos y brechas completa en alcance
  estático; ejecución, encoder efectivo y ampliación reservados.

No se declara aceptación institucional ni se cambia estado contractual de
tareas. Se conserva BLD07, G02, D04 fail-closed, X02 bajo Coordinación,
nueve insuficiencias, 17 reservas nativas, 164 métodos históricos,
60 expedientes de decisión y 33 rutas. No se integró bccf2044cef07fcebc29431da9dc35aee26bdb89
ni prototipo DEFLATE. Sin instalaciones, adquisición, C# compilado o
ejecutado, FFmpeg, sockets, Windows STA, Roku, OTA, subagentes ni nuevos
modelos Python. No se generó checkpoint privado adicional.
