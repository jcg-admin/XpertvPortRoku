Herramientas para construcción y análisis
=========================================

WS20 y WS21. Desde la raíz de un clon en Linux x86-64 ejecutar en Bash::

   bash build/provision.sh
   source build/env.sh
   python3 -B research/crossbuild.py

Se requieren GNU coreutils, curl con TLS, tar con gzip, Python 3.12 y pip,
así como las bibliotecas de ejecución de .NET 8 para Linux. Las descargas
proceden de Microsoft, NuGet y PyPI. El destino predeterminado es
/workspace/.xpr-build, fuera del repositorio. Para crear una instalación
independiente, antes de esos comandos exportar XPR_TOOLS con una ruta
absoluta vacía y escribible, por ejemplo con
``export XPR_TOOLS=$(mktemp -d /workspace/.xpr-tools.XXXXXXXX)``.
En otra sesión cargar build/env.sh otra vez. Se exportan DOTNET_ROOT,
XPR_NET48, PATH y PYTHONPATH. Los archivos descargados y los módulos no
se incorporan al historial.

Se verificaron una instalación vacía, su reutilización y la compilación
temporal de los dos formularios con esa instalación. La lectura del CLR
identificó los puntos de entrada y confirmó igualdad del recurso con el
paquete de entrada. Esta prueba de aprovisionamiento no es una comparación
entre dos compilaciones ni prueba la ejecución de Windows.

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

Herramientas auxiliares
-----------------------

En la disposición de /workspace, ``bash research/bootstrap.sh`` prepara
las herramientas auxiliares que falten. Ver
:doc:`../project_manager/continuity/verify` para ejecutar los contratos.
En esta imagen se identificaron las siguientes versiones.

* Python 3.12.14 (PSF) empaqueta con zipfile. Node 24.22.3 (MIT y avisos
  de terceros) y npm 11.19.1 ejecutan BrighterScript 0.73.9 y brs 0.45.0
  de npm, ambos MIT. El primero valida y el segundo simula funciones.
* FFmpeg y FFprobe 7.1.5-0+deb13u1 de Debian, compilación GPL-2.0-or-later,
  generan y comprueban datos multimedia. Las pruebas H.264 usan libx264.
* Sphinx 8.2.3 (BSD-2-Clause) y Furo 2025.9.25 (MIT) de PyPI generan HTML.
  PlantUML 1.2025.4 de Maven Central (JAR GPL-3.0-or-later) requiere Java.
  Se usaron OpenJDK 21.0.13 y Graphviz 2.42.4.

Las huellas siguientes identifican las distribuciones directas de npm,
los hashes de ruedas publicados en PyPI, el JAR y los ejecutables de la
imagen. Son referencias de comparación. El script auxiliar no bloquea
todas sus dependencias transitivas. Las licencias de las herramientas
no establecen derechos de redistribución de los productos analizados.

.. literalinclude:: ../../build/toolchain/support.sha256

Instalación aislada de las herramientas Node
---------------------------------------------

Para un entorno nuevo usar desde la raíz del checkout de coordinación::

   destino=$(mktemp -d)/validacion
   bash build/node-tools.sh "$destino"
   git clone "$(git remote get-url origin)" "$destino/repo"
   cd "$destino/repo"
   git checkout --detach 1d46b107e8f56407f8f8ebdc862860963d17285e
   source build/env.sh
   python3 -B research/windows_hls.py
   python3 -B build/candidates.py

El destino final debe ser nuevo. npm ci usa los bloqueos de
build/toolchain/bsc y brs, sin scripts de instalación. Se conserva
installed.json con el árbol resuelto. De 104 entradas de BrighterScript
y 187 de brs con integridad fijada se instalaron 103 y 187 en Linux.
Se verificaron las versiones 0.73.9 y 0.45.0, las 31 ventanas originales
y la igualdad de los nueve archivos optimizados frente a la construcción
inicial de esa revisión. npm advirtió dependencias obsoletas en brs.
Se mantienen las versiones ensayadas. Falta fijar todas las dependencias
transitivas del generador documental.
