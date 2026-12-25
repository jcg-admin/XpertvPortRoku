Componentes candidatos para el build declarativo
================================================

Recepción coord-0014. Cinco archivos de Dirección conservados en
Library/Roku y recuperados byte a byte. El registro incluye tamaños,
SHA-256, metadatos nuspec, miembros y referencias del Locator. No se
agregan los bytes a Git ni a los 287 originales históricos de X02.

.. list-table::
   :header-rows: 1

   * - Componente
     - Evidencia y disposición
   * - Microsoft.VisualStudio.SDK.EmbedInteropTypes 15.0.36
     - Paquete NuGet, targets de embebido de referencias Visual Studio;
       coincidencia de ID y versión para net46 de Locator. Sin DLL.
   * - Microsoft.VisualStudio.Setup.Configuration.Interop 3.14.2075
     - Paquete NuGet con DLL net35 y netstandard2.1, targets de embebido
       y configuración de Visual Studio. Referencia net46 de Locator
       coincidente; no prueba disponibilidad de Visual Studio en Linux.
   * - Microsoft.VisualStudioEng.MicroBuild.Core 1.0.0
     - Bootstrap de plugins de MSBuild. Props y targets, sin DLL.
       NO coincide con MicroBuild.Core 0.3.0 solicitado por Locator.
       No sustituir por nombre parecido; inspeccionar plugins y firma.
   * - Nerdbank.GitVersioning 3.9.50
     - Fuentes, no nupkg. SDK de bootstrap declarado 9.0.306, rollForward
       patch; el código contiene configuración de compilación propia.
       Candidato a versionamiento Git, no sustituto de los atributos
       históricos sin comparación.
   * - Source Link 8.0.0
     - Fuentes, no Microsoft.SourceLink.GitHub.8.0.0.nupkg. global.json
       declara dotnet 8.0.100-preview.7.23376.3 para tools y los SDK
       Arcade 8.0.0-beta.23451.1 y NoTargets 3.7.0. Candidato de
       trazabilidad de fuentes y símbolos.

Los tres nupkg pasan CRC y contienen .signature.p7s. La presencia de
la firma no acredita su validez ni la identidad del firmante. Los
metadatos incluyen licenseUrl; verificar condiciones y adjudicación
antes de usar los paquetes. Los dos TAR contienen archivos de licencia
pero no paquetes binarios DLL/NuGet/EXE. No se ejecutó ningún target,
no se instaló SDK y no se verificó firma criptográfica ni procedencia
contra un catálogo independiente.

MSBuildLocator 1.11.1, recibido previamente como TAR fuente, declara
net46 y net8.0; Microsoft.SourceLink.GitHub 8.0.0 y Nerdbank.GitVersioning
3.9.50 en Directory.Build.props; las dos referencias Visual Studio
están condicionadas a net46, y MicroBuild.Core 0.3.0 no tiene esa
condición. Los cinco adjuntos no completan ese grafo de restauración.
Priorizar el SDK binario compatible y net48 para el build actual.
Para hospedar MSBuild, considerar el paquete precompilado
Microsoft.Build.Locator 1.11.1 y, si se requiere MSBuildWorkspace,
Microsoft.CodeAnalysis.Workspaces.MSBuild y dependencias de lenguaje
compatibles. Evaluar el grafo cerrado antes de elegir versiones.

.. literalinclude:: ../../.agents/workspace/build-engineering/runs/coord-0014/build-reference-receipt.json
   :language: json

Consultar :doc:`/engineering/build-engineering` para la arquitectura y las tareas.

Disposición BLD04 de Worker-01
------------------------------

El empaquetado Python es independiente de MSBuild, Roslyn, NuGet,
Locator, Workspace, Source Link y GitVersioning. El target candidato
puede invocar el empaquetador actual y transmitir su SHA-256 al
Installer sin requerir SDK para crear el ZIP. No se justifica un
bootstrap de fuentes ni MicroBuild para esta tarea. Las cinco
referencias de Dirección se verificaron por identidad; no se
instalaron ni ejecutaron. Véase :doc:`/engineering/reach`.


Nota de cualificación XPR-TSK-ASIS-Q01-01
-----------------------------------------

Los perfiles fijados y sus licencias deben conciliarse por lote; los artefactos de otra procedencia no sustituyen hashes bloqueados.

Referencia: ``XPR-TSK-ASIS-Q01-01``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.


Nota de cualificación XPR-TSK-ASIS-Q02-02
-----------------------------------------

Se mantiene la separación entre perfiles de herramientas históricos y disponibilidad real. No sustituir herramientas, dependencias o versiones fijadas.

Referencia: ``XPR-TSK-ASIS-Q02-02``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.
