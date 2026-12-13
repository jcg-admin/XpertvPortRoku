Contratos STA dirigidos de inc-0012
====================================

Precondiciones y ejecución futura
---------------------------------

Usar Windows nativo con STA, perfil de usuario descartable, red aislada
sin salida ni acceso a equipos físicos, SDK/compilador y referencias
net48 admitidos por X02. No ejecutar los EXE históricos. Generar los
archivos mediante ``prepare_callbacks.py`` contra el padre indicado en
``callback-generation.json``. Registrar identidades de entradas, SDK,
Roslyn, referencias y salida. Compilar las dos fuentes por separado
con sus respectivos arneses, referencias del perfil Desktop y ``/main``
explícito: NativeCallbackProbe o NativeEntryProbe. Para Installer usar
exclusivamente el ZIP sintético generado mediante ``/resource:Channel.zip,
XuperTV-v3-fixed.zip`` (en una sola opción). No entregar esta identidad
como Channel.zip autorizado para una construcción de producción.

Lanzar sólo los ejecutables nuevos de fixture en procesos independientes,
con watchdog externo de 60 segundos por proceso; preservar código de
salida, salida estándar y diagnósticos. Cero significa éxito solamente si
se observó el marcador PASS correspondiente. Un timeout o excepción no es
éxito. No iniciar Show/Load del Bridge ni acciones del Installer sobre
red, archivos reales o dispositivos. El arnés Installer inicia su propio
message loop STA con el código Main mantenible, lectura de configuración
omitida y callback Shown sustituido para eliminar OTA. No se acredita el
comportamiento omitido. Los plazos son límites de fixture, no políticas
productivas. La preparación no fue compilada ni ejecutada.

Cierre por aceptación
---------------------

Las filas históricas 0600002b y 0600002c se enlazan con AcceptLoop
06000009 mediante newobj, campos de captura, ldftn, WaitCallback,
QueueUserWorkItem y HandleClient. El constructor sólo llama Object::.ctor.
El callback usa los campos this/client; el parámetro object no sustituye
la captura. Comparar identidades exactas según method-gap-resolution.json.

La copia adaptada conserva la expresión lambda y pasa el WaitCallback
real al adaptador del arnés. Registrar su tipo, nombre y token efectivos;
inspeccionar referencias del target sin exigir nombres históricos.
El oráculo exige dos targets y clientes distintos, con el propietario y
cliente correspondientes, y los endpoints cruzados. Se detiene primero
el listener, se espera al acceptThread y se demuestra que los callbacks
retenidos por la barrera todavía no han concluido. Luego se libera B
(ping) y después A (EOF), se comprueba una única invocación por cliente,
el retiro del socket observado y EOF del par correspondiente. El join
no acredita retiro automático de callbacks por StopServer. El oráculo
supone captura directa de ambos objetos en el target del compilador
operativo; un cierre con estructura distinta requiere reconciliación,
no inferencia de equivalencia por nombre. El wrapper cambia el dispatch
y agrega barreras; no prueba temporización ni despacho sin instrumentar.

Main del Installer
------------------

El cuerpo Main mantenible conserva EnableVisualStyles,
SetCompatibleTextRenderingDefault y Application.Run(new MainForm()).
El arnés comprueba Shown en el message loop STA, un callback BeginInvoke
en el mismo propietario, evento FormClosed, retorno del entrypoint y
salida del message loop. El cierre se inicia desde el callback, con
Timer como protección y watchdog externo para bloqueos del propietario.
No se ejecuta LoadSavedConfig ni CheckGitHubUpdate en la copia adaptada.
No se ejecutan escaneo, instalación, OTA ni datos externos.
