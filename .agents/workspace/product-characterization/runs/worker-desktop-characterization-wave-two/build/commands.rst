Reproducción local
==================

Se empleó el SDK Linux 8.0.428 extraído del original verificado, sin
restauración, instalación global ni acceso a dispositivos. Los siguientes
comandos se ejecutan desde la raíz del repositorio; ``tools`` señala el
directorio privado de extracción de los tres paquetes originales.

::

    export DOTNET_ROOT="$tools/sdk"
    export DOTNET_CLI_HOME="$tools/home"
    export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
    csc="$DOTNET_ROOT/sdk/8.0.428/Roslyn/bincore/csc.dll"
    ilspy="$tools/ilspy/tools/net8.0/any/ilspycmd.dll"
    refs="$tools/net48/build/.NETFramework/v4.8"
    p='XuperTV Roku vmanguangua fixed/installer'
    assemblies=()
    for name in mscorlib System System.Core System.Drawing \
        System.Windows.Forms System.Web.Extensions System.Xml \
        System.IO.Compression; do
      assemblies+=("-r:$refs/$name.dll")
    done
    mkdir -p "$out/first" "$out/second"
    for name in first second; do
      "$DOTNET_ROOT/dotnet" "$csc" -nologo -nostdlib+ -target:exe \
        -deterministic+ -platform:anycpu -langversion:5 -debug- -optimize+ \
        -main:XpertvPortRoku.Tests.DesktopCharacterization \
        "-out:$out/$name/DesktopCharacterization.exe" "${assemblies[@]}" \
        tests/desktop/*.cs "$p/XuperTvBridge.cs" "$p/XuperTvInstaller.cs"
    done
    cmp "$out/first/DesktopCharacterization.exe" \
        "$out/second/DesktopCharacterization.exe"

Para ILSpy se usaron las opciones ``--disable-updatecheck -r "$refs"``
con el EXE como entrada; se agregaron ``-il`` y ``-l c`` respectivamente
para las otras dos vistas. Las seis llamadas finales devolvieron 0.
El lector de identidad PE/CLR se compiló con las referencias net8.0 y
utiliza PEReader, no Assembly.Load ni ejecución del EXE inspeccionado.

Ejecución separada del arnés compartido en Linux::

    refs8=()
    for name in "$DOTNET_ROOT"/packs/Microsoft.NETCore.App.Ref/*/ref/net8.0/*.dll; do
      refs8+=("-r:$name")
    done
    "$DOTNET_ROOT/dotnet" "$csc" -nologo -nostdlib+ -target:exe \
      -deterministic+ -langversion:5 \
      -main:XpertvPortRoku.Tests.HarnessCharacterization \
      "-out:$out/HarnessCharacterization.dll" "${refs8[@]}" \
      tests/desktop/CaseRunner.cs tests/desktop/HarnessCharacterization.cs
    # Copiar el runtimeconfig.json del expediente junto al DLL.
    "$DOTNET_ROOT/dotnet" "$out/HarnessCharacterization.dll"

La ejecución net48 permanece NOT_RUN. No se intentó cargar el EXE net48
con CoreCLR ni se fabricó un sustituto WinForms. Los binarios generados
no forman parte de la entrega de publicación; se reconstruyen desde
fuentes y herramientas con identidad registrada.
