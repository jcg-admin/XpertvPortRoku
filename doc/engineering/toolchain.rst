Herramientas para construcción y análisis
=========================================

Usar Bash desde la raíz de un clon Linux x86-64 con directorio padre
nuevo y escribible. Distinguir el perfil histórico exacto de
:doc:`/engineering/operational-profiles`. Node 24/npm 11, Python 3.12 y uv 0.13.9
corresponden al histórico; Node 22.16.0/npm 10.9.2 ya permiten la
restauración privada de brs y bsc con los locks intactos. El uso de
otros consumidores requiere sus propias precondiciones.

Las interfaces candidatas seleccionan un lote explícito, sin instalar
conjuntamente otros consumidores::

   bash build/provision.sh --discover dotnet_and_net48
   bash build/provision.sh --discover brs
   # Tras recepción, instalación y cualificación adjudicadas:
   source build/env.sh
   "$XPR_PYTHON_ANALYSIS" -B build/desktop/crossbuild.py
   "$XPR_PYTHON_ANALYSIS" -I -B build/toolchain/inventory.py > /tmp/tools.tsv

.agents/tools/bootstrap.sh propaga los argumentos. Las invocaciones sin
argumentos o con un destino Node único se rechazan con código 2 antes
de instalar. XPR_TOOLS, XPR_CACHE y TMPDIR permiten seleccionar áreas
privadas. El ambiente sólo activa XPR_ACTIVATION con su digest
XPR_ACTIVATION_SHA256 adjudicado independientemente; no activa un SDK
sólo descubierto. Para Python se exportan XPR_PYTHON_ANALYSIS,
XPR_PYTHON_DIAGNOSTICS y XPR_PYTHON_DOCS. Seleccionar explícitamente
XPR_PYTHON_GROUP para consumidores legacy de python3. Los enlaces
hermanos .roku-tools y .xpr requieren autorización y nunca se sustituyen.

La custodia ../.xpr-private debe quedar fuera de Git. Esperar al fin del
aprovisionamiento antes de iniciar decompilaciones paralelas. En una prueba,
iniciar los lectores durante la descarga del paquete compartido provocó
EOFError. Se recuperó mediante verificación SHA-256 y repetición en orden.

Entradas controladas
--------------------

* SDK .NET 8.0.428 de Microsoft para Linux x64. LICENSE.txt indica MIT
  para el SDK y hay avisos separados de terceros. Incluye Roslyn
  4.11.0-3.25569.22, que compila C# 5. El contenedor aporta la plataforma
  anfitriona. No se cambia el destino de los formularios a .NET 8.
* Microsoft.NETFramework.ReferenceAssemblies.net48 1.0.3 de NuGet. El
  nuspec remite a la licencia MIT de Microsoft/dotnet. Estas bibliotecas
  de referencia son entradas del compilador. No aportan el entorno de
  ejecución de Windows. El objetivo 4.8 corresponde a la reconstrucción,
  sin atribuir esa versión al compilador histórico.
* dncil 1.0.2 (Apache-2.0) interpreta instrucciones CIL. dnfile 0.17.0 y
  pefile 2024.8.26 (MIT) leen metadatos CLR y PE. Se instalan ruedas
  de PyPI con verificación de huellas. No se cargan los EXE como programas.

El SHA-512 del SDK proviene del
`catálogo de Microsoft <https://builds.dotnet.microsoft.com/dotnet/release-metadata/8.0/releases.json>`_.
El script exige además los SHA-256 de los dos archivos y de dos piezas
del compilador. Los bloqueos de entrada son los siguientes.

.. literalinclude:: ../../build/toolchain/downloads.sha256

.. literalinclude:: ../../build/toolchain/compiler.sha256

.. literalinclude:: ../../build/toolchain/analysis.lock

Al reutilizar la instalación se vuelven a comprobar archivos de descarga,
compilador, ubicación y versiones de los lectores. No se verifica cada
archivo extraído del SDK. Si la instalación local es dudosa, aprovisionar
una ruta vacía. No cambiar una huella para aceptar una discrepancia.

global.json desactiva la selección de otro SDK. El paquete NuGet
ilspycmd 9.1.0.7988 (MIT) contiene también ICSharpCode.Decompiler de la
misma versión. Se valida contra la huella de .agents/tools/decompile.py
antes de extraerlo temporalmente. Se conservan la invocación de Roslyn
y las referencias explícitas. Crear proyectos, manifiestos de herramientas
o restauraciones NuGet paralelas duplicaría la selección de entradas.

Caché offline de archivos Windows x64
-------------------------------------

En **Development**, recupera por separado los insumos autorizados. Pon
``dotnet-sdk-8.0.428-win-x64.zip`` y ``net48.nupkg`` en una carpeta privada de
entrada. El nombre del segundo archivo es el alias local fijado: sus
bytes corresponden a las referencias net48 1.0.3. Desde la raíz de un
clon, con Python 3.11 o superior, incorpora los archivos a otra carpeta
privada fuera de Git::

   bash build/provision.sh --intake-profile windows-x64 \
       --staging "/ruta/insumos Windows" --cache "/ruta/cache XPR"

``--staging`` es sólo la carpeta de recepción; no selecciona el ambiente
**Staging**. El comando no usa red, no extrae archivos y no instala.
Verifica SHA-512 del SDK y SHA-256 del paquete net48. Reutiliza archivos
válidos aunque se retire la carpeta de entrada. Si halla corrupción,
detiene la operación sin sustituir archivos. La publicación exige que
el volumen de la caché admita enlaces duros; no hay copia de respaldo
que pueda sobrescribir un destino existente.

En **Test**, pasa las copias verificadas al
:doc:`procedimiento de verificación local en Windows </quality/windows-verification>`.
El ejecutor comprueba de nuevo las huellas antes de extraer. La caché
no concede aprobación para Staging, Production ni los lotes de BLD07.


Custodia offline de FFmpeg y FFprobe para Windows x64
---------------------------------------------------

FFmpeg y FFprobe deben proceder de **una sola distribución y versión
adjudicadas** para Windows x64. Las huellas de ``support.sha256``
identifican insumos históricos; no son pines de Windows. No hay un par
Windows admitido en este corte. Antes de usarlo, coteja la procedencia
y la huella de la distribución con la fuente oficial o el distribuidor
adjudicado y conserva la autorización junto con las huellas exactas
de ambos ejecutables. No uses sólo el nombre, una versión declarada o la
primera coincidencia en ``PATH``.

El manifiesto adjudicado usa este contrato (los valores son ejemplos,
no pines operativos):

.. code-block:: json

   {
     "schema": "xpr_media_tools_v1",
     "platform": "windows-x64",
     "version": "VERSION_EXACTA",
     "source_url": "https://distribuidor.example.invalid/ffmpeg-release.zip",
     "sha256": {
       "ffmpeg.exe": "SHA256_DE_FFMPEG",
       "ffprobe.exe": "SHA256_DE_FFPROBE"
     }
   }

Con el SHA-256 del **manifiesto completo** adjudicado por un canal
independiente, verifica los dos archivos de la misma carpeta privada::

   python3 -B build/toolchain/verify_media_tools.py \
       --manifest "/ruta/pines multimedia.json" \
       --manifest-sha256 SHA256_DEL_MANIFIESTO_ADJUDICADO \
       --artifact-root "/ruta/insumos multimedia/bin"

El verificador no descarga, extrae, instala ni ejecuta archivos.
``VERIFIED_BYTES_ONLY`` sólo confirma coincidencia con los pines; no
demuestra por sí solo la autenticidad de la URL, la versión reportada,
el funcionamiento en Windows ni los codificadores necesarios. Para
activar el perfil de prueba todavía se requiere corroborar en Windows
la versión de los dos binarios verificados y las capacidades de
FFmpeg (entre ellas ``libx264`` y AAC), y ejecutar el control local con
medios sintéticos por separado. No habilita acceso a proveedor,
distribución ni Roku físico.


Distribución propuesta para test sintético
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El archivo ``build/toolchain/windows_media_release.json`` registra una
**propuesta sin cualificar**, no una aprobación de binarios. La
`página oficial de FFmpeg <https://ffmpeg.org/download.html#build-windows>`__
enlaza a BtbN. Para fijar los bytes, se seleccionó el activo GPL estático
Windows x64 de la rama 8.1 con
`release fechado <https://github.com/FFmpeg-Builds/FFmpeg-Builds/releases/tag/autobuild-2026-12-24-12-54>`__
y SHA-256 publicado en sus
`metadatos de GitHub <https://api.github.com/repos/FFmpeg-Builds/FFmpeg-Builds/releases/tags/autobuild-2026-12-24-12-54>`__.
GitHub informa ``immutable: false``: la URL no es una garantía de
inmutabilidad. Si el archivo se sustituye o desaparece, no sustituyas
la huella ni uses ``latest``. La
`configuración del distribuidor <https://github.com/FFmpeg-Builds/FFmpeg-Builds/blob/master/README.md>`__
distingue GPL de LGPL, que excluye libx264, entre otros.

Tras recibir el ZIP exacto por separado y autorizar su preparación
privada, ejecuta desde la raíz (no hay descarga por este comando)::

   python3 -B build/toolchain/prepare_media_tools.py \
       --archive "/ruta/ffmpeg-n8.1.4-45-gf8dfad3613-win64-gpl-8.1.zip" \
       --output "/ruta/nueva/media-windows-x64"

Se cotejan nombre, tamaño y SHA-256 antes de leer el ZIP. Se escriben
sólo ``bin/ffmpeg.exe``, ``bin/ffprobe.exe`` y ``media-tools.json`` en
un destino nuevo, sin instalar ni ejecutar. Si una extracción falla,
no reutilices su salida parcial. Conserva el ZIP original y sus
avisos de licencia fuera del repositorio. El manifiesto resultante
corresponde al par de ese ZIP, pero requiere adjudicación independiente
antes de pasarlo a ``verify_media_tools.py``.

Tras la adjudicación y la verificación de ambos binarios, comprueba en
Windows x64, con red externa deshabilitada y rutas absolutas, que
``ffmpeg -version`` y ``ffprobe -version`` identifiquen el mismo build y
que ``ffmpeg -hide_banner -encoders`` incluya un encoder ``libx264`` y
uno ``aac``. Luego, con Node 22.16.0 y brs 0.45.0 fijados, usa sólo el
arnés sintético local::

   node build/roku-only/hls/run_direct_media.mjs "/ruta/brs/bin/cli.js" \
       "/ruta/media-windows-x64/bin/ffmpeg.exe" "/ruta/media-windows-x64/bin/ffprobe.exe"

Conserva OID, código de salida, huellas y los cuatro resultados
(MP4, TS progresivo, HLS/TS y HLS/fMP4), incluido el control de segmento
faltante. Esta verificación no autoriza redistribución GPL, ni acredita
reproducción física; la propuesta permanece ``NOT_RUN`` en Windows.


Node y BrightScript privados para Windows x64
--------------------------------------------

El perfil ``windows-node-x64`` comprueba únicamente el ZIP de Node
22.16.0 para Windows x64; no repite la recepción .NET. El pin separado
``build/toolchain/node-windows.sha256`` coincide con el
`registro oficial de Node.js <https://nodejs.org/dist/v22.16.0/SHASUMS256.txt>`__.
Recibe el ZIP oficial con ese nombre en Development y compruébalo
antes de extraerlo en una carpeta privada nueva. No uses una
instalación global ni cambies la política de PowerShell.

.. code-block:: bash

   bash build/provision.sh --intake-profile windows-node-x64 \
       --staging "/ruta/insumos Windows" --cache "/ruta/archivos verificados"

El comando no descarga ni extrae. Tras extraer de forma privada el ZIP
verificado (por ejemplo, con ``Expand-Archive -LiteralPath`` hacia un
directorio nuevo), usa la raíz extraída que contiene ``node.exe``.
Restaura cada lote desde una caché npm privada ya preparada en
Development; no es la caché de ZIP de la orden anterior. Usa otro
destino nuevo y fuera del checkout para cada lote:

.. code-block:: bash

   python3 -B build/toolchain/restore_windows_node.py brs \
       --node-home "/ruta/node-v22.16.0-win-x64" --cache "/ruta/cache npm" \
       --output "/ruta/tools/brs" --audit-scenegraph
   python3 -B build/toolchain/restore_windows_node.py bsc \
       --node-home "/ruta/node-v22.16.0-win-x64" --cache "/ruta/cache npm" \
       --output "/ruta/tools/bsc"

La restauración ejecuta ``node.exe`` con ``npm-cli.js`` del mismo SDK;
no usa ``npm.ps1`` ni depende de los comandos de ``PATH``. Exige
Node 22.16.0 y npm 10.9.2, usa ``npm ci --offline --ignore-scripts``
con los locks en copias privadas y verifica las versiones brs 0.45.0 y
BrighterScript 0.73.9. Si falta una entrada de caché, no se recurre a red;
prepara esa caché en Development y repite en otro destino.
El recibo no concede activación, redistribución ni cualificación nativa.


Entorno Python y controles funcionales
---------------------------------------

El proyecto no distribuible sigue el patrón de grupos del
`pyproject de ehangor <https://github.com/NestorMonroy/ehangor/blob/develop/pyproject.toml>`_.
El comando «uv sync --locked --no-build» instala 35 distribuciones desde
ruedas. Los grupos analysis, docs y diagnostics cubren los consumidores
actuales. El empaquetado usa la biblioteca estándar. No se identificó
una cadena dev independiente. analysis.lock conserva evidencia de tres
ruedas. build/toolchain/verify.py contrasta esas huellas y las de Sphinx
y Furo con uv.lock y comprueba ubicación y versión de cada distribución.

* NetworkX calcula descendientes del punto de entrada en los informes
  históricos mediante call, callvirt y newobj internos. Los arcos omiten
  delegados, reflexión y resolución dinámica. No miden cobertura ejecutada.
* m3u8 comprueba secuencia, duración y discontinuidad de dos segmentos
  sintéticos. psutil vincula una escucha TCP local con el descriptor
  del proceso actual, sin recabar conexiones ajenas.
* Las pruebas actuales usan scripts con contratos específicos. Se difieren
  pytest, pytest-cov e Hypothesis hasta definir casos parametrizados o
  propiedades adicionales. Ruff y mypy requieren acordar reglas o contratos
  de tipos. Se difieren jsonschema hasta contar con esquemas estables y
  construct, tree-sitter y Mono.Cecil para evitar duplicar lectores.
  Roslyn participa como compilador, sin requerir su API de análisis.

Inventario de la plataforma
----------------------------

research/runs/exec05/tools.tsv relaciona distribuciones, grupos,
árboles Node y 212 paquetes Debian de bibliotecas ELF observadas por
ldd en las herramientas indicadas. Solo se inspeccionan ejecutables de
confianza. Las licencias provienen de metadatos y declaraciones de cada
paquete Debian, que pueden abarcar componentes adicionales. Las referencias
a copyright requieren consulta local. El inventario no enumera módulos
cargados dinámicamente por todos los códecs ni fija la imagen anfitriona.
Se observaron las siguientes versiones.

* Python 3.12.14 (PSF) empaqueta con zipfile. Node 24.22.3 (MIT y avisos
  de terceros) y npm 11.19.1 ejecutan BrighterScript 0.73.9 y brs 0.45.0
  de npm, ambos MIT. El primero valida y el segundo simula funciones.
* FFmpeg y FFprobe 7.1.5-0+deb13u1 de Debian, compilación GPL-2.0-or-later,
  generan y comprueban datos multimedia. Las pruebas H.264 usan libx264.
* Sphinx 8.2.3 (BSD-2-Clause) y Furo 2025.9.25 (MIT) de PyPI generan HTML.
  PlantUML 1.2025.4 de Maven Central (JAR GPL-3.0-or-later) requiere Java.
  Se usaron OpenJDK 21.0.13 y Graphviz 2.42.4.
* Git 2.56.1 (GPL-2.0), curl 8.14.1 (curl), tar 1.35, gzip 1.13
  y objdump 2.44 (GPL-3.0 o posterior) cubren recuperación,
  descompresión e inspección PE. strace 6.13 (LGPL-2.1 o posterior)
  y ss de iproute2 6.15.0 (GPL-2.0) permiten observación local según
  permisos del kernel. tshark está ausente. El diagnóstico de descriptores
  se resolvió sin captura de paquetes. Quedan fuera del anfitrión el
  runtime de escritorio Windows y la reproducción física en Roku.

Las huellas auxiliares conservan las versiones observadas. El JAR se
verifica también al reutilizarlo y se ejecuta -testdot.

.. literalinclude:: ../../build/toolchain/support.sha256

Árboles Node
------------

Se preservan dos entornos por sus árboles y ejecutables independientes.
build/node-tools.sh instala en un destino nuevo con npm ci sin scripts
y genera installed.json. Al reutilizar se comparan manifiestos, bloqueos
y el árbol de npm ls --all. BrighterScript instaló 103 de 104 entradas
(fsevents es opcional para macOS) y brs 187. npm señaló obsolescencia
de lodash.isequal, urix, uuid, source-map-resolve, source-map-url y
resolve-url. Actualizar esas ramas exige repetir las pruebas de validación
y simulación. Los bloqueos conservan integridad de origen, sin acreditar
integridad de cada archivo local tras instalar. Consultar
research/runs/exec05/tools.log y :doc:`/quality/recovery-verification`.

Recepción independiente en Chat (X02)
-------------------------------------

La comunicación complementaria 1.0.1 conserva el Assignment XPR-W03-A0001.
El expediente X02 registra el inventario reconciliado de distribuciones
originales, los hashes de los locks y el control de recepción offline en
``research/runs/worker-03/inc-0001/x02-1.0.1/``. Se verificaron mecanismos
sintéticos de caché npm y ruedas con hashes; no se cualificó la instalación
real con las versiones bloqueadas. No compartir ambientes virtuales ni
cachés completas; cada conversación recibe y verifica los originales
aprobados por Coordinación. La disponibilidad de herramientas no se
transfiere automáticamente entre conversaciones.

Aprovisionamiento independiente X02 (coord-0005)
------------------------------------------------

La recepción por consumidor conserva la población global de 287
originales. Los lotes se adjudican en build/toolchain/x02-lots.json.
La entrada ``build/provision.sh --offline-lot`` y la entrada equivalente
para brs o bsc en ``build/node-tools.sh`` requieren integridad y una
adjudicación de licencia vinculada al inventario. Un lote completo puede
continuar sin los demás; el cierre global sigue siendo obligatorio.

Las nuevas rutas de ejecución son candidatas. Las pruebas con datos
sintéticos y las comprobaciones de rechazo por insumo ausente no acreditan
la instalación de las distribuciones bloqueadas. Las versiones de
anfitrión históricas se registran en build/toolchain/x02-host.json; sus
originales y compatibilidad efectiva quedan pendientes. No se modifica
ningún lock ni se sustituye la cualificación de Windows Forms o Roku OS.

Conciliación de recepción y custodia (coord-0007)
-------------------------------------------------

Se conserva la interfaz única ``--offline-lot`` y los ocho lotes de
Coordinación. Las contribuciones de W03 inc-0003 quedan recuperables por
Git; la interfaz alternativa ``--offline`` no se activa. La instalación
requiere ``--approval-sha256`` con la identidad comunicada por Dirección.
Antes de consumir originales, se copia el lote a un área privada y se
reverifican los bytes. Para net48 se exige la referencia mscorlib.dll en
el paquete. La comprobación de presencia no acredita compilación.

El experimento sintético de W03 con ``uv sync --locked --offline`` se
reprodujo; la integración de la verificación del lock y de tags reales
CPython 3.12 en los tres grupos Python permanece pendiente. No se cambia
ningún lock ni se acredita un runtime por los resultados sintéticos.
El kit de adquisición contiene inventarios y procedimientos, no originales.
La prioridad es recibir y cualificar los dos originales del lote SDK/net48
para Desktop Engineering, sin esperar los otros lotes.

Conciliación dirigida de custodia (coord-0009)
----------------------------------------------

El incremento W03 inc-0003 ya integra la genealogía desde coord-0007.
La recepción verifica toda la ascendencia de los originales, rechaza
rutas no canónicas y archivos no regulares, y abre los directorios y
archivos originales sin seguir enlaces simbólicos. El consumidor recibe
únicamente la copia privada del lote reverificado.

La identidad externa de la autorización continúa siendo obligatoria.
Para instalar, se exige además ``hosts[lot]`` en esa misma autorización,
con disposición ``approved_for_installation``, SHA-256 de las evidencias
adjudicadas de ABI y procedencia, y el registro ``snapshot`` del anfitrión
observado. El control compara plataforma y familia ABI, así como ruta e
identidad de cada ejecutable anfitrión requerido. No se exige completar
los demás lotes ni tener instalado previamente el binario del propio lote.
La recepción ``--check-only`` sigue separada de la autorización de
instalación. Los hashes de evidencia deben proceder de Dirección; el
control no valida por sí solo el contenido de esos informes, ni sustituye
la cualificación de dependencias nativas, tags de wheels y consumidores.

Para registrar las identidades anfitrionas de un lote, desde la raíz:

.. code-block:: bash

   PYTHONPATH=build/toolchain python3 -B -c \
     'import json, offline_provision as p; print(json.dumps(p.observe_host("brs"), indent=2))'

La autorización debe corresponder al ambiente de instalación efectivo,
no solamente al ambiente utilizado para adquirir los originales. Las
pruebas de custodia utilizan fixtures; la instalación de los runtimes
reales y la cualificación N5 continúan pendientes.

Perfiles operativos y dependencias de construcción (coord-0014)
----------------------------------------------------------------

XPR-X02-PROFILES-0001 en .agents/workspace/build-engineering/runs/coord-0012 distingue el perfil
histórico de los perfiles operativos compatibles. La exigencia de las
versiones exactas anteriores se limita a reproducir la evidencia
histórica; AP01--AP05 deben conciliar descubrimiento, admisión y
activación de perfiles. Node 22.16.0 y npm 10.9.2 son candidatos
adjudicados (190 restricciones Node satisfechas), no instalación
cualificada. Library es una vía alternativa de custodia, no la única
fuente de aprovisionamiento. Las interfaces históricas siguen vigentes
hasta integrar los candidatos con pruebas. Véanse :doc:`/engineering/build-dependencies-detail`
y :doc:`/engineering/build-engineering` para el alcance de MSBuild, Source Link,
versionamiento y los paquetes recibidos.

Recepción de fuentes y originales npm (coord-0023)
--------------------------------------------------

Dirección aportó fuentes de brs 0.45.0 y BrighterScript 0.73.9. Los
archivos de Library/Roku conservan sus bytes; no contienen lib/index.js
ni dist/index.js, respectivamente. No son los tarballs de registry.npmjs.org
fijados en los locks. Se mantienen como referencias auxiliares, sin
construcción desde TypeScript ni sustitución de la distribución histórica.

Se recuperaron de la caché local 34 tarballs originales, 601762 bytes,
verificados por SHA-512 y por los recibos privados anteriores. Se publicaron
en Library/Roku/xpr-npm-recovered-34.tar.xz, cuyo SHA-256 es
``c5a91ee265de39a2a225d41fd86fe052c7d374d252fe3992bfece1e305ad3a2d``.
No se transfieren cachés completas ni se incorporan binarios en Git.
El lote brs requiere 176 originales únicos (20 recuperados, 156 pendientes);
bsc requiere 100 (22 recuperados, 78 pendientes). Hay 28 compartidos,
ocho recuperados y veinte pendientes; total 248 únicos para Linux,
34 recuperados y 214 pendientes, incluidos ambos paquetes principales.
fsevents 2.3.3 es opcional fuera de Linux.

El inventario y las huellas exactas se conservan en
``.agents/workspace/build-engineering/runs/coord-0023/npm-inventory.json``. El procedimiento auxiliar
fetch-npm-originals.py permite recibir los pendientes desde un anfitrión
con red, sin ejecutar paquetes ni modificar locks. Node 22.16.0/npm 10.9.2
se mantienen como perfil operativo candidato. No se acreditó instalación
ni ejecución brs/bsc; X02 continúa abierta.

Aprovisionamiento npm efectivo (coord-0024)
-------------------------------------------

Se reciben los 214 tarballs pendientes, todos con SHA-512 histórico
verificado. Con los 34 anteriores se completan los 248 originales
Linux (176 brs, 100 bsc, 28 compartidos). Se preservan los locks.
Se restaura una caché privada por digest y se ejecuta npm ci offline
con Node 22.16.0/npm 10.9.2, engine-strict e ignore-scripts.
Se verifican 187 instancias brs y 103 bsc; fsevents queda fuera por
plataforma. Ambas CLI ejecutan las versiones históricas de las herramientas.
La validación bsc del canal termina con código 0 sin diagnósticos.
Dos programas de audio brs ejecutados; FormatJson produce JSON anidado
sin escape en cuatro observaciones PMT. Cinco controles A pasan.
No se acredita SceneGraph nativo, auditoría de vulnerabilidades ni
activación compartida AP01--AP05. X02 continúa abierta para otros lotes.
Evidencia: research/runs/coord-0024/.

Conciliación candidata AP01--AP05 (coord-0025)
----------------------------------------------

XPR-W03-BUILD-0025-01 autoriza reproducir la restauración privada de
coord-0024, no activar herramientas compartidas. El núcleo común del
instalador usa el sembrador de caché adjudicado, staging privado y npm
ci offline con engine-strict, ignore-scripts, no-audit y no-fund.
El perfil operativo separa las configuraciones privadas global y de
usuario de npm: dos referencias a /dev/null causaban un error real de
npm 10.9.2. Se verifica cada versión instalada y se fija la identidad del
árbol de dependencias antes de admitir una activación. Los registros
propuestos de custodia, anfitrión y activación requieren una adjudicación
externa; las restauraciones privadas no son una autorización de uso
compartido. Se conservan íntegros los resultados de coord-0023 y
coord-0024 anteriores. X02 permanece P0 para los componentes pendientes.


Worker-01 · BUILD-0024-01
-------------------------

Se restauraron de forma privada los lotes brs/bsc con 248 originales
verificados y locks históricos intactos; 187/103 instancias, brs 0.45.0 y
bsc 0.73.9 con Node 22.16.0/npm 10.9.2. Sin scripts, auditoría online ni
activación compartida AP01--AP05. Bsc valida el canal sin desplegar.
El intérprete tiene una limitación FormatJson con cadenas JSON anidadas;
se corrigió la observación en una copia aislada, no el intérprete.
Véase ``.agents/workspace/audio-equivalence/runs/audio-observation-inc-0013/qualification.rst``.

Integración de interfaces AP (coord-0027)
-----------------------------------------

Se integra provisionalmente el mecanismo AP01--AP05 de W03 inc-0011,
con conciliación de los hechos de W01. El núcleo restaura ambos lotes
por separado y conserva los locks históricos. Se verifican 2046 y
2643 entradas de sus árboles, con huellas idénticas a las del Worker.
No se emite todavía ninguna autorización real de instalación normal
ni activación compartida; ambas propuestas pendientes se rechazan.

Las sondas de versión de Node/npm eliminan NODE_OPTIONS, NODE_PATH y
variables npm_config heredadas. La activación Node rechaza NODE_OPTIONS
o NODE_PATH no vacías antes de ejecutar herramientas. Para una sesión
cualificada, se requiere un entorno limpio y una autorización externa
vinculada al anfitrión y al árbol efectivo. No se acredita protección
contra toda modificación concurrente del anfitrión.

Se comprueban 240 avisos nominales y dos referencias MIT completas en
README (errno e isarray). Los seis avisos exactos restantes requieren
revisión; truncate-utf8-bytes declara WTFPL, no MIT. Los recibos npm
acreditan identidad de los originales, no procedencia del anfitrión.
Véanse los resultados de .agents/workspace/build-engineering/runs/coord-0027/.

coord-0028: recepción y prueba privada .NET
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Se recibieron los dos originales SDK 8.0.428 y net48 1.0.3 con
identidades históricas exactas y recuperación desde Library. Roslyn
emitió los cuatro candidatos experimentales de la revisión 74992ee0,
dos veces por perfil con identidades iguales; los ocho controles PE32
pasaron. Installer contiene el recurso autorizado y Bridge carece de
recursos administrados. MSBuild inicia y evalúa el proyecto, pero Restore
falla por el mutex NuGet-Migrations del entorno. No se ejecutó Windows,
no se acreditó equivalencia histórica ni se activó AP compartida.
Consultar ``research/runs/coord-0028/build-summary.json``.

Adjudicación de Coordinación 0030
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Se integra inc-0013 de Desktop: evidencia de ocho PE Roslyn y 682
registros CIL conciliados con coord-0028. El consumidor Bridge
reproduce cinco controles y F04; se reproducen catorce controles
léxicos. El Installer reproduce dos controles y nueve fallas del
contrato de fixture. Se autoriza TDD localizado según la autoridad
XPR-COORD-0030-D04-0001, sin activar OTA ni X01.
El mutex falla cuando XDG_RUNTIME_DIR hereda /run/oai inexistente.
Un directorio privado existente permite la CLI normal, Restore y
Build: ocho construcciones MSBuild, cuatro pares idénticos y ocho
admisiones PE32 v2. Los 682 registros CIL coinciden con Roslyn;
las huellas de los PE completos difieren. No se modifica el SDK
ni se fabrican assets. No se acredita ejecución Windows nativa.
Consultar ``research/runs/coord-0030/disposition.json``.


Nota de cualificación XPR-TSK-ASIS-Q01-01
-----------------------------------------

El aprovisionamiento por lote mantiene separados recepción, uso interno, host, instalación y activación. La comprobación de bytes no concede una operación; la API directa no acredita identidad externa de su dict.

Referencia: ``XPR-TSK-ASIS-Q01-01``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.


Nota de cualificación XPR-TSK-ASIS-Q01-02
-----------------------------------------

La CLI activa prepara verified_stage; provision directa consume su ruta de entrada. El propietario único de staging es una propuesta inc-0019 pendiente de adjudicación.

Referencia: ``XPR-TSK-ASIS-Q01-02``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.


Nota de cualificación XPR-TSK-ASIS-Q03-02
-----------------------------------------

Los perfiles históricos son Sphinx 8.2.3, Furo 2025.9.25, Docutils 0.21.2 y PlantUML 1.2025.4. El cierre de lote y las autoridades siguen independientes de X02 global.

Referencia: ``XPR-TSK-ASIS-Q03-02``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.


Custodia histórica de X02
-------------------------

Se propone reubicar 22 rutas históricas del expediente X02-1.0.1 mediante renombres exactos, sin conceder admisión, instalación ni activación. La cita histórica conserva revisión y ruta originales. Las rutas candidatas y su mapa inverso se encuentran en el inventario de migración. Los consumidores que calculan rutas relativas deben conciliarse por separado; no se ejecutan los arneses originales. Los sucesores preservan seis contratos de staging, tres controles del guard y cinco oráculos del modelo de aprobación; la identidad esperada sintética no es autoridad.

Evidencia candidata: ``.agents/workspace/build-engineering/runs/w03-as-is-0004/XPR-TSK-ASIS-Q01-05/migration_inventory.json`` y ``.agents/workspace/build-engineering/runs/w03-as-is-0004/XPR-TSK-ASIS-Q01-05/consumer_resolution.json``. Adjudicación pendiente.

La ruta del expediente X02 citada arriba es histórica. Para la
migración candidata, el inventario y los fixtures se localizan en::

   .agents/workspace/build-engineering/runs/historical-x02-provisioning/x02-1.0.1/

Su identidad original y la aprobación independiente se conservan.
No se autoriza el uso operativo de los sucesores por su ubicación.

La opción ``--audit-scenegraph`` es optativa y exclusiva de brs.
Comparte con el adaptador la comprobación de versión y huella del
procesador instalado, y registra ``VERIFIED_BYTES_ONLY`` sin arrancar
el simulador. Un error de integridad impide emitir el recibo. La
verificación no cambia el árbol de herramientas ni sustituye el
preflight de descubrimiento. Para ejecutar usa el Node privado
explícito y el modo de compatibilidad del runbook de Windows.
