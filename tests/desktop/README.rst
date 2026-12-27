Caracterización directa de Bridge e Installer
============================================

Alcance activo e histórico
-------------------------

Bridge es el único producto Desktop activo. Las campañas combinadas con
Installer, el proyecto DesktopCharacterization.csproj y el arnés
portable de 78 casos corresponden al corte histórico 7bccb09f y sus
antecedentes. Ejecuta esas campañas sólo en un checkout independiente de
la revisión fijada en su recibo; el Installer retirado no se restaura en
el árbol activo. Los 120 casos de Windows 0007 conservan su población y
no acreditan un binario Bridge actual.

El control activo del Bridge acepta únicamente su propia salida y no la
ejecuta: python -B .agents/tools/desktop_check.py --bridge RUTA_EXE.
La instalación del canal se realiza en Roku sin un ejecutable Desktop.

La campaña actual se documenta en `Etapa 3: verificación local en Windows
<windows-stage3.rst>`_. Los arneses no construyen el Bridge.

Para revalidar el predicado HLS del Bridge actual con Roslyn C# 5 y el
SDK fijado 8.0.428, indica un directorio de salida nuevo y escribible:

.. code-block:: sh

   python -B tests/desktop/bridge_hls_readiness/replay.py RUTA_SDK SALIDA_NUEVA

El ejecutor usa el predicado de producción, no lanza Bridge ni FFmpeg y
falla si una entrada del segmento inicial se adjudica incorrectamente.
Constata el anuncio del segmento, no su publicación atómica, integridad
ni decodificación. No acredita ejecución nativa Windows.

Para observar el cambio de nombre del segmento en Linux, coloca el SDK
fijado y FFmpeg en ``PATH`` y ejecuta:

.. code-block:: sh

   python -B tests/desktop/bridge_hls_publication/replay.py

El ejecutor usa material sintético y los argumentos de salida del Bridge.
``inotify`` distingue el cierre del archivo temporal de la aparición del
nombre final. No ejecuta Bridge, no prueba NTFS y no acredita la entrega
HTTP de una sesión completa.


Para repetir el control positivo de ``GET /ping`` en TCP de loopback:

.. code-block:: sh

   python -B tests/desktop/bridge_http_loopback/replay.py RUTA_SDK SALIDA_NUEVA --ping

Ejecuta el lector, el despacho y el escritor de producción; comprueba la
respuesta completa y el cierre. El adaptador JSON portable no acredita
el serializador net48 ni la ejecución nativa en Windows.

Estado: ``LOCAL_COMPILED_DESKTOP_NOT_EXECUTED``. La suite actual de 57
casos compila contra net48 con Roslyn 4.11.0; 57 NOT_RUN en ese runtime.
Nueve casos del arnés compartido pasan por separado en .NET 8 Linux,
sin enlazar las fuentes del producto. No constituye ejecución Desktop.

Las dos fuentes C# del producto se enlazan como entradas de compilación.
No se copian ni se reimplementan sus métodos. Un punto de entrada de
pruebas invoca los métodos estáticos privados por reflexión; no crea
formularios ni inicia el programa, servidores, FFmpeg o procesos.
Se usa un ejecutor mínimo con salida distinta de cero si falla un caso,
sin introducir un framework o paquetes nuevos. La sintaxis C# 5 y net48
corresponden a build/profile.json. Este proyecto no sustituye los perfiles
productivos, sus referencias exactas o sus recursos embebidos.

Fuente de referencia: 4fa14317987e1626d49299798b846b22b5f30610.

* XuperTvBridge.cs: SHA-256
  6a9b4b19db2e5960cd32cb2a60c73c68027770dd347c69410a2beab26c43f2a6.
  Métodos SanitizeIsoLang (284-298), AudioMap (318-356).
* XuperTvInstaller.cs: SHA-256
  1a6bd1ddd61956c98f8e0e8961bb7e709212fd3f553a13f5d8e7d500f670c733.
  IsAdmittedUpdateSource (531-537), ReadUpdateBytes (551-564),
  UpdateManifestVersion (589-604).

El punto de entrada del proyecto selecciona DesktopCharacterization.Main.
No se incluye el ZIP de distribución: las pruebas no acreditan la versión
embebida ni el comportamiento de MainForm en Windows STA. La sintaxis de
URL no prueba autenticación ni autoridad de actualización. Los datos son
sintéticos, las lecturas de descarga son MemoryStream y no hay tráfico.
No se prueba AudioMap como si fuera selección real de pistas o continuidad
sonora. Los ejecutables distribuidos no se identifican con esta compilación
sin evidencia independiente de equivalencia de fuentes y artefactos.

Compilación y ejecución local
-----------------------------

La directriz XPR-COORD-LOCAL-ENGINEERING-0001 permite la ingeniería local
sin admisión de publicación BLD07. El SDK Linux 8.0.428 y las referencias
net48 1.0.3 se recuperaron y verificaron desde Library. La compilación
cruzada se realizó directamente con Roslyn, sin restauración remota,
mediante el punto de entrada DesktopCharacterization y las fuentes
productivas y de prueba enlazadas. Dos compilaciones generaron bytes idénticos.

Para reproducir la compilación desde la raíz del repositorio en Bash::

    tools=/mnt/data/xpr-local-tools
    refs="$tools/net48/build/.NETFramework/v4.8"
    channel='xupertv-roku'
    out=/mnt/data/xpr-characterization-run
    mkdir -p "$out"
    export DOTNET_ROOT="$tools/sdk"
    export DOTNET_CLI_HOME="$tools/home"
    export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
    assemblies=()
    for name in mscorlib System System.Core System.Drawing \
      System.Windows.Forms System.Web.Extensions System.Xml \
      System.IO.Compression; do
        assemblies+=("-r:$refs/$name.dll")
    done
    "$tools/sdk/dotnet" "$tools/sdk/sdk/8.0.428/Roslyn/bincore/csc.dll" \
      -nologo -nostdlib+ -target:exe -deterministic+ -platform:anycpu \
      -langversion:5 -debug- -optimize+ \
      -main:XpertvPortRoku.Tests.DesktopCharacterization \
      "-out:$out/DesktopCharacterization.exe" "${assemblies[@]}" \
      tests/desktop/*.cs \
      "$channel/installer/XuperTvBridge.cs" \
      "$channel/installer/XuperTvInstaller.cs"

La compilación no equivale a ejecutar la suite. Este anfitrión sólo
contiene Microsoft.NETCore.App y Microsoft.AspNetCore.App 8.0.34 para
Linux; no dispone de un runtime Windows/.NET Framework 4.8 compatible.
En Windows aislado, ejecutar el binario de prueba con la ruta absoluta
de los 16 ZIP sintéticos verificados. Registrar cada caso, excepciones y
código de salida. No ejecutar los EXE de distribución para esta suite.
No se acredita equivalencia entre Mono y .NET Framework por defecto.

Procedencia metodológica
-------------------------

* maestro-roku 0.72.0: bsconfig-test.json y
  src/source/tests/BaseTestSuite.spec.bs, aislamiento de dependencias.
* playlet 0.48.11: playlet-lib/src/components/VideoPlayerDev/tests/
  VideoPlayerDevSeam.spec.bs, ejercicio del coordinador real;
  playlet-lib/src/source/components/tests/JobSystem.spec.bs, cancelación.
* dd-sdk-roku 1.7.0: test/source/tests/core/Test__WriterTask.bs,
  pruebas de efectos del componente real y limpieza.

Se adoptan prácticas, no código ni dependencias de esos proyectos.
La siguiente ampliación deberá reutilizar los arneses C# históricos y
probar límites reales de sesión, propietario, cancelación, CRC y admisión
ZIP. La ejecución nativa requiere un entorno adecuado. Las pruebas de
transporte, FFmpeg, instalación, OTA y Roku físico no se han realizado.

Ampliación de contratos ZIP y audio
----------------------------------

La suite añade el escenario de seis pistas de inc-0016 y 16 casos de
``population.json`` de inc-0018 (revisión
``d20d0d95cf3c0859026b6e542bcc14a6ad467123``). Los 16 ZIP sintéticos
se verifican por tamaño y SHA-256 antes de invocar los métodos privados
reales ``VerifyUpdateIdentity`` y ``ValidateUpdatePackage``, usando los
límites reales ``UpdateLimits``. Los dos casos de identidad sólo prueban
el método de identidad. El objeto UpdateAuthority de prueba no constituye
una autoridad de actualización real. No se crea MainForm ni se extrae ZIP.

Los casos trailing, concatenated y truncated-eob exigen rechazo. El
arnés histórico extraído los aceptaba, pero el comportamiento de la fuente
actual bajo .NET Framework permanece sin ejecutar. No se incorporó el
prototipo del analizador DEFLATE. Cuatro casos válidos y doce inválidos
constituyen expectativas, no resultados observados.

El ejecutable requiere un argumento: ruta absoluta de un directorio
privado que contenga los 16 ZIP originales de inc-0018. Sin el argumento
la suite informa un NOT_RUN por cada uno de los 16 casos ZIP y devuelve 2 si los demás
casos pasan (1 si fallan). Los ZIP se conservan fuera del árbol de trabajo en esta ejecución;
se recuperan desde la genealogía privada verificada de Worker-02.
El código de salida cero sólo es posible si se ejecutan todos los
casos y no hay fallas. Si un ZIP individual falta, no es legible o
su identidad no coincide, ese caso informa NOT_RUN sin invocar el
producto; los demás casos continúan. El código 1 tiene precedencia
cuando existe una falla; en su ausencia, cualquier NOT_RUN produce 2.

Se mantiene la revalidación de publicación provisional como propuesta
pendiente de un contrato ejecutable de concurrencia. No se confunde la
segunda comprobación de vigencia con una publicación atómica.

Oleada CHARACTERIZATION-0002
---------------------------

Los 30 casos precedentes se conservan; se añaden once casos productivos
y siete del arnés. CaseRunner comparte la lectura de fixtures, las salidas
y la precedencia de códigos con el ejecutor net48 y el arnés net8.0.
Las pruebas de denegación de lectura y excepción del consumidor usan
inyección controlada; una prueba adicional net48 llama al método real
UpdateManifestVersion y verifica FAIL ante su excepción.

Bridge extrae predicados de propiedad y tiempo y el generador de
argumentos de encoder de sus rutas reales; no se cambia el algoritmo,
los bloqueos ni el comportamiento AMF reservado. El caso de clasificación
invoca ClassifyAudioTrack y conserva el índice de pista. Se añade el
vector CRC estándar de Installer, sin modificar la admisión.

Consultar el expediente de esta oleada para las identidades de fuentes
pre/post, la decompilación, comandos y resultados por runtime. Los hashes
de referencia de la primera sección corresponden al AS-IS original, no
a la nueva versión de Bridge. No se acredita equivalencia con los EXE
distribuidos ni ejecución de sesiones, FFmpeg, instalación u OTA.

Continuación del mismo despacho
--------------------------------

Se conservan los 48 casos anteriores, incluidas las 16 invocaciones ZIP.
Se incorporan nueve casos: tres de Bridge (argumentos completos, criterios
HLS y SID/directorio), cuatro de Installer (vigencia y limpieza del
provisional) y dos del arnés. La prueba de archivo bloqueado exige las
condiciones de compartición de Windows y permanece NOT_RUN.

Bridge enlaza los métodos extraídos en sus rutas reales, sin alterar la
selección de encoder ni los bloqueos. Installer vuelve a consultar la
vigencia después de guardar el provisional y antes de retirar el paquete
anterior; descarta únicamente el provisional propio si perdió vigencia.
No equivale a atomicidad ni prueba la autenticación del proveedor o el
consumo posterior del paquete. La raíz de autoridad sigue sin admitirse.

El expediente ``worker-desktop-characterization-continuation`` conserva
los resultados individuales, hashes de pre/postimagen y compilación. Se
mantiene la evidencia de ingeniería inversa de la oleada precedente, sin
repetirla ni confundirla con los nuevos hashes de las fuentes.

Oleada CHARACTERIZATION-0003
---------------------------

Se conservan los 57 casos anteriores. Se añaden nueve secuencias de
selección, publicación, consumo y retiro de Installer, seis secuencias
Bridge y una prueba del enlace real GetPackageBytes: 73 casos net48.
Los casos Bridge invocan HandleSession, HandleHlsFile y KillActiveStream
con flujo en memoria, raíz temporal propia y fronteras de sondeo,
lanzamiento y presentación controladas; no construyen una ventana ni
arrancan FFmpeg. La prueba de respuesta tardía caracteriza una brecha,
no una solución. LaunchTranscode real, reloj de vencimiento, terminación
de proceso y planificación concurrente nativa quedan pendientes.

Para ejecutar las fronteras portables del candidato en Linux, usar el
SDK y los 16 ZIP ya recibidos::

    bash tests/desktop/run_portable_characterization.sh \
      /mnt/data/w02_wave2/tools/sdk \
      /mnt/data/w02_wave2/evidence/fixtures \
      /mnt/data/xpr-portable-run

El script extrae declaraciones C# literales del archivo productivo
unitario para conservar su compatibilidad con consumidores csc. No
simula WinForms; recompila únicamente las declaraciones independientes
con referencias net8.0 y enlaza CaseRunner y los casos ZIP originales.
En Linux se observaron 22 PASS y tres FAIL (trailing, concatenated,
truncated-eob); código 1. No extrapolar al ensamblado net48. Los nueve
casos nuevos de PackageSelection ejercitan archivo, selección y retiro
reales; las fallas de eliminación se inyectan y no acreditan NTFS.

Para la ejecución nativa, aportar un Windows x64 aislado con .NET
Framework 4.8, acceso a un directorio temporal escribible y los 16 ZIP
sintéticos privados. Usar exclusivamente DesktopCharacterization.exe
compilado desde el candidato (no los EXE de distribución). No requiere
FFmpeg, OTA, Roku ni acceso a Internet. Verificar SHA-256 del ejecutable
contra el expediente y cada ZIP contra fixture-identities.sha256. En
PowerShell desde un directorio de resultados::

    Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\NET Framework Setup\NDP\v4\Full' -Name Release
    Get-CimInstance Win32_OperatingSystem | Select Caption,Version,OSArchitecture
    Get-FileHash .\DesktopCharacterization.exe -Algorithm SHA256
    & .\DesktopCharacterization.exe 'C:\xpr\fixtures' 1>stdout.log 2>stderr.log
    $LASTEXITCODE | Set-Content exit-code.txt

Registrar la versión y arquitectura de Windows, Release de .NET Framework,
identidades, salida individual y efectos. Un caso ZIP ausente queda
NOT_RUN; cualquier FAIL conserva precedencia. No usar el resultado Linux
como sustituto de esta ejecución. No es preciso adquirir SDK ni net48
otra vez. El expediente worker-desktop-characterization-wave-three
contiene los resultados y las obligaciones no ejecutadas.

Oleada CHARACTERIZATION-0004
---------------------------

El analizador productivo DeflateBoundary comprueba BFINAL, LEN/NLEN,
árboles Huffman, EOB, distancias, cardinalidad expandida y consumo del
último byte comprimido. No exige relleno nulo. ZipArchive conserva CRC
y manifest; no cambian límites ni autoridad.

Para repetir se recuperan los 16 originales desde la ruta
research/worker02/inc-0018/fixtures/ del bundle privado inc-0025,
se verifican sus hashes y se copian los 19 ZIP nuevos de
tests/desktop/fixtures/deflate/ a la carpeta privada. El generador opcional
escribe en una carpeta nueva; los tests utilizan los bytes fijados.

La suite portable conserva las secuencias históricas y el arnés.
Se agregan 19 ZIP, seis límites parametrizados, un escaneo de seis millones
de bloques fijos vacíos y ocho casos de predicado/escritor Bridge.
113 casos completos compilados en C# 5/net48, todos NOT_RUN nativos.
Portable final: 71 ejecutados, 70 PASS y un FAIL de retiro D05.

El antiguo caso Bridge sequence observes late response window pasa a
Bridge sequence suppresses obsolete success por corrección autorizada.
La vigencia se revalida antes del encabezado y cuerpo, sin sostener
procLock durante I/O. No se garantiza retirar bytes ya entregados o en
escritura. Las secuencias completas siguen NOT_RUN nativas.

D05 conserva el FAIL de retiro de un archivo ajeno que reutiliza una
ruta. Una cola en memoria no constituye recuperación duradera.
La salida portable 1 corresponde a esa falla abierta, no a D04.
Véase el expediente worker-desktop-characterization-wave-four.
