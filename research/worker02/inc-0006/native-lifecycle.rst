Pruebas dirigidas de propietario STA
====================================

NativeLifecycleProbe.cs amplía sólo cuatro identidades prioritarias antes
sin caso ejecutable: Bridge 0600001f/06000021 y Installer
06000019/0600001a. Usa fuentes mantenibles, no ensamblados históricos.
No ejecuta Show, Load, Shown, StartServer, CheckGitHubUpdate ni instalación.
No verifica todavía cierre concurrente, reinicio del listener, constructores
históricos ni closures por separado.

Precondiciones: Windows nativo aislado y autorizado; usuario de pruebas sin
configuración personal; .NET Framework 4.8 y compilador cualificados; sin
acceso a Roku ni red externa. No cambiar firewall o privilegios. Compilar
los dos archivos C# mantenibles y NativeLifecycleProbe.cs con entrada
/main:NativeLifecycleProbe, /target:exe y referencias System.Windows.Forms,
System.Drawing, System.Web.Extensions, System.IO.Compression,
System.IO.Compression.FileSystem y System.Xml. No incorporar EXE históricos.
El recurso de paquete no es necesario para los cuatro controles; su ausencia
no acredita versión ni comportamiento OTA. La compilación y las referencias
exactas se verificarán en dicho anfitrión antes de ejecutar. Ejecutar bajo
un supervisor con timeout y registrar excepciones, salida y versión CLR.

La prueba establece handle sin mostrar el formulario y usa un hilo auxiliar
para invocar los métodos existentes, con comprobaciones de afinidad de hilo.
El STA bombea la cola hasta observar el estado esperado; verifica texto,
separador de bitácora, habilitación de controles y límites de progreso.
Los temporizadores del arnés son límites del fixture, no del contrato X01.
Estado: preparado, no compilado, no ejecutado. Un timeout es inconcluso
hasta distinguir ausencia de despacho de error de producto.
