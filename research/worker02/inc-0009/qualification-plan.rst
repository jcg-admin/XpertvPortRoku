Cualificación dirigida del build declarativo
=============================================

Candidato aislado, no aprobado para producción. Las cuatro variantes
``*.csproj`` son declaraciones generadas para inspección, no proyectos
productivos. Preparar con ``stage_sdk.py`` fuera del checkout; no
compilar directamente las plantillas de esta carpeta. El generador
conserva los bytes C# del staging histórico experimental y genera
Version.cs desde la revisión solicitada. Emite NuGet.Config sin fuentes
habilitadas para evitar una restauración implícita desde feeds públicos;
no contiene PackageReference. El perfil alternativo no queda admitido
por la mera presencia de una herramienta.

1. Worker-03/Coordinación: adjudicar SDK y referencias net48, identidad,
   procedencia, licencia, autorización anfitriona, dependencias y perfil.
   Verificar la activación y el funcionamiento básico de Roslyn/MSBuild.
2. Preparar dos destinos privados independientes con el mismo SHA Git,
   configuración y, para Installer, el SHA del Channel.zip realmente
   construido y cualificado para esa revisión. No usar el original 49
   en el perfil experimental 50. Bridge no depende de Channel.zip.
3. Depositar bajo ``refs/`` de cada programa sólo las referencias
   adjudicadas, registrar SHA-256 individual. Resolver targeting net48
   mediante referencias explícitas y ruta de framework admitida. No
   sustituir .NET Framework por el TFM net8.0 ni utilizar implementaciones
   de ejecución como si fueran ensamblados de referencia.
4. W03 debe verificar evaluación de propiedades e items, imports,
   referencias, tareas y grafo. No habilitar feeds o imports externos
   para resolver un error sin adjudicación. Capturar los argumentos de
   Csc y sus entradas efectivas: ``NoConfig`` (no figura en el perfil
   experimental directo), referencias implícitas, símbolos definidos,
   fuentes generadas, atributos, optimización, manifiesto Win32,
   determinismo, PDB y mapas de rutas. Una diferencia requiere disposición
   explícita; igualdad de XML no implica igualdad de evaluación.
5. Ejecutar los builds Roslyn directo y MSBuild independientes en el mismo
   perfil, sin alterar build/candidates.py. Comparar diagnóstico, entradas,
   PE, secciones, CLR, punto de entrada, identidad, referencias, recurso y
   CIL normalizado. Después comparar dos salidas del mismo perfil por
   artefacto. Usar controles de build/candidates.py, build/contracts.py y
   build/reconcile.py sólo con sus precondiciones efectivas. Separar N4 de
   N5, que requiere consumidores reales y STA nativo donde corresponda.
6. Reutilizar BridgeDirected, InstallerDirected, InstallerUpdateDirected,
   NativeLifecycleProbe y NativeOwnerProbe; no ejecutar los originales.
   Mantener los casos truncado y CRC, rechazo antes de reemplazo y
   generación obsoleta. Registrar código de salida por operación; un
   fallo de SDK/import/compilación no es RED del comportamiento.

No se ejecutaron los pasos 1--6 sobre un SDK en esta entrega. El staging y
sus controles están cualificados sólo como preparación independiente.
