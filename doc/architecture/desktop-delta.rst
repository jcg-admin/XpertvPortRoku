Contratos de escritorio y audio externo
==============================================

XPR-EXEC-05 conserva la matriz de EXEC-04 y aplica un incremento por token
en ``research/runs/exec05/desktop.json``. El denominador sigue siendo el
inventario histórico B. Para los 49 métodos L4 se comprobó que la firma,
los bytes del cuerpo y su normalización coinciden con el PE externo D.
Son archivos distintos. La comparación de fuentes usa el método que
origina cada cierre o tipo anónimo y las declaraciones para la paleta.
Cada SHA-256 de fuente cubre el fragmento del propietario, sin atribuir
al constructor generado los efectos de su consumidor.

.. csv-table:: Nivel máximo por método de B tras conciliar con C y D
   :header: Componente, L4, L5, L6, Total

   Puente, 0, 57, 19, 76
   Instalador, 0, 73, 15, 88

Los 17 contratos anteriores se conservan. Otros 17 métodos tienen pruebas
sobre fragmentos de C y su contraparte D compilados con Roslyn en
custodia temporal. Se usan controles, mensajes, cola y archivos simulados.
Los números siguientes son RID decimales.

* Puente 1, 27, 28 y 41 conservan arranque, acción explícita, selección
  de interfaz y paleta en A, C y D. En 3 cambia el título v47 a v49 en D.
  El botón 4 verifica texto, color, borde y geometría. En 29 se comprueban
  ausencia, orden de PATH y precedencia local. En 74 y 76 se contrasta
  despacho directo y diferido. Quedan fuera WinGet, privilegios,
  adaptadores reales y cierre de ventana con acciones pendientes.
* Para 51–53 y 60–62 se compilan las expresiones anónimas de ping y sesión.
  Se comprueban texto, igualdad por valor, desigualdad y consistencia del
  hash para iguales. Ping mantiene cinco campos. La sesión en C conserva
  cuatro y en D incorpora la cuenta. Variarla afecta a la igualdad sólo
  en D. El contrato se refiere al tipo obtenido con el compilador actual,
  sin exigir el mismo número de hash ni probar el transporte.
* Instalador 20 cambia versión y selección del paquete. En 21–24 se
  comprueban fábricas con coordenadas no predeterminadas. El 39 distingue
  ausencia de equipo, modo desactivado y las dos indicaciones multimedia.
  En 42 y 86 la interfaz sigue ocupada hasta despachar el aviso. Se exige
  el mensaje en registro, estado y diálogo, además de liberar la interfaz.
  El 85 sólo reserva la captura.
* En 35–36, 57 y 68–73 permanecen los mismos cuerpos fuente de enumeración,
  trabajador y presentación en A, C y D. La colección y el monitor se
  comparten, la dirección es individual. En 46–49 también se conservan
  las funciones de solicitud y transformación. La correspondencia es
  estática. No demuestra salida de red ni aceptación por el dispositivo.
* En 59, 61, 63–64 y 66, C conserva el contexto OTA pero condiciona la
  selección a la generación vigente. En 74 y 76 descarta la prueba si
  cambiaron las entradas. En 78–79, 82 y 84 invalida consultas al tomar
  el paquete y mantiene la entrega del resultado al formulario. En 87
  conserva el destino y libera la respuesta de error en el consumidor.
  D mantiene los propietarios de A. Retener las protecciones de C.

De la etiqueta a la pista
-------------------------

Los RID 11–16 del puente coinciden entre los PE B y D. Se reprodujo la
salida histórica del normalizador B con la fuente D para 16 entradas.
La clasificación posterior explica por qué seis diferencias de
normalización sólo producen dos códigos finales distintos sin títulos.

.. csv-table:: Normalización y clasificación sin título
   :header: Entrada, B y D normalizado, D clasificado, C en ambos pasos, Decisión

   FRE, fre, fra, fra, Unificar alias bibliográfico
   es-MX, esm, spa, spa, Corregir truncamiento y preferir latino en C
   pt_BR, ptb, ptb, por, Separar región antes de normalizar
   jp, jp, jp, jpn, Admitir alias informal por compatibilidad
   latino, lat, spa, spa, Interpretar descriptor del catálogo y evitar latín
   español, esp, spa, spa, Reconocer nombre completo antes de truncar

Con título se verificaron dos falsos positivos de D. American English
con eng pasa a spa por la subcadena america. Africa con deu pasa a fra
por fr. C conserva ambos idiomas explícitos. La prioridad para es-MX
es 0 en C y 1 en D. Esta preferencia es una decisión de producto.

En D, AudioTrackInfo agrega nombre al índice, idioma y prioridad.
ProbeAudioTracks acumula líneas, espera seis segundos y, si el proceso
salió, espera sin plazo para drenar eventos. Ordena por prioridad e
índice y descarta todo después de la cuarta pista. LaunchTranscode
numera nombres repetidos desde 2 y asigna claves audio_N. HandleHlsFile
sustituye NAME literalmente en el maestro y agrega AUTOSELECT sólo si
falta en todo el documento. Una lista parcialmente marcada queda así
incompleta. La cuenta del sondeo puede exceder la salida al retroceder a
una sola pista. Derivar nombres y cuenta del mapa efectivamente emitido
y asociarlos a su generación. Conservar en C las seis pistas, cancelación,
control de diagnósticos y liberación de procesos. Estas pruebas aisladas
no repiten la prueba de procesos ni acreditan reproducción en televisor.

Repetición local
----------------

Con el SDK y las bibliotecas del entorno y los tres commits de
``revisions`` disponibles localmente, desde la raíz ejecutar

.. code-block:: bash

   source build/env.sh
   python3 -B .agents/tools/desktop_delta.py > /tmp/desktop-check.json
   cmp /tmp/desktop-check.json research/runs/exec05/desktop.json

Incremento Worker-02 inc-0001
-----------------------------

Se conciliaron los 164 tokens MethodDef con las matrices EXEC-04 y EXEC-05.
Un inspector independiente PE/CLR leyó directamente las imágenes históricas
como datos y comprobó las 164 huellas de cuerpo CIL, incluyendo secciones
de excepciones. Se conservan los 57 L5 y 19 L6 del puente, así como los 73
L5 y 15 L6 del instalador. No se promovió ningún método a L6. Las firmas
se contrastaron con las matrices y los nombres y RVA de los registros PE;
no se decodificaron independientemente todos los tipos de las firmas.

Las aristas de llamadas, consumidores, campos, condiciones y recursos se
preservan en ``research/runs/worker02/inc-0001/method_contracts.json``.
La recuperación de decompilaciones y la ejecución de C# se encuentran
bloqueadas por falta de SDK y dependencias; no se sustituyeron las fuentes
mantenibles ni se publicó material privado. El procedimiento nativo y los
diagramas propuestos se conservan en ``research/worker02/``.

Reconstrucción de la receta de escritorio (W02 inc-0009)
--------------------------------------------------------

BLD01, BLD03 y BLD06 refinan D01--D05, sin sustituir el contrato
XPR-W02-A0001. La referencia de entrada es xpr-integrated-0012
(6815806fabc30afd7ca6c1588b4521e9b872d566); el padre local es inc-0008.
Para consulta en el candidato documental, véanse
:doc:`/engineering/build-engineering` y
:doc:`/engineering/build-dependencies-detail`, así como
:doc:`/engineering/build`. La revisión de entrada conserva sus propios
localizadores en Git. La propuesta de modificación de
las autoridades compartidas se entrega a Coordinación con preimagen;
no se integra unilateralmente.

.. list-table:: Evidencia por artefacto original y receta experimental
   :header-rows: 1

   * - Control
     - ART-002 Puente
     - ART-001 Instalador
   * - PE / CLR observados
     - PE32, máquina 0x14c, GUI, CLR v4.0.30319, flags 1
     - PE32, máquina 0x14c, GUI, CLR v4.0.30319, flags 1
   * - Entrada y métodos
     - Main, token 06000001, 76 métodos
     - Main, token 06000033, 88 métodos
   * - Identidad de ensamblado registrada en EXEC04
     - XuperTV-Puente-PC 0.0.0.0
     - XuperTV-Instalador 0.0.0.0
   * - Referencias originales registradas / explícitas experimentales
     - 5 / 6 (System.Core no observado en el original)
     - 6 / 7 (System.IO.Compression no observado en el original)
   * - Recurso CLR
     - Ninguno
     - XuperTV-v3-fixed.zip; bytes de Manguangua 2.0.49
   * - Nombre y versión de la receta experimental
     - Bridge, 2.0.50.0
     - Installer, 2.0.50.0

Los dos PE carecen de entrada de directorio Debug y de tabla de
certificados. Los encabezados y huellas de secciones coinciden con la
captura EXEC04; las identidades de ensamblado, referencias y métricas
CIL se reutilizan de dicha captura, no se atribuye una nueva
verificación individual de 164 cuerpos. La coincidencia de PE32 y CLR
no identifica el compilador ni acredita las opciones originales.

El candidato aislado genera proyectos SDK-style por programa y perfil
(optimized y diagnostic). Reproduce exactamente la preparación de las
fuentes C# y Version.cs del staging de Roslyn directo, conserva C# 5,
WinExe, AnyCPU, referencias explícitas, recurso lógico del Installer y
optimización por perfil. El puente puede prepararse sin ZIP. El
instalador requiere una identidad ZIP explícita y versión de perfil;
la preparación sólo comprueba identidad, versión y CRC, no constituye
la corrección de admisión de paquetes ni prueba autenticidad. No se
cambian build/candidates.py, el perfil histórico ni los locks.

Cuatro pruebas de contratos estáticos y de staging pasan; se rechazan
30 mutaciones de declaraciones. Falta evaluar los targets de MSBuild,
contrastar el comando Csc efectivo (incluidas fuentes generadas,
referencias, NoConfig, símbolos, manifiesto Win32 y ruta de depuración),
compilar y comparar dos salidas independientes por perfil. No hay
compilación, RED/GREEN C# ni N4/N5 nuevos. No se instala ni ejecuta
ningún target de las cinco referencias externas. Locator y Workspace
no son prerrequisitos para el build aislado; Source Link y GitVersioning
requieren perfiles separados de trazabilidad y versionamiento.

Evidencia recuperable en
``research/worker02/inc-0009/recipe.json``, ``project-shapes.json``,
``stage_sdk.py``, ``test_build_contract.py`` y ``static-tests.log`` del
mismo directorio. La siguiente prueba requiere SDK y referencias net48
compatibles, autorización aplicable y la adjudicación de Worker-03.
Se preservan los contraejemplos ZIP y arneses de inc-0006--inc-0008,
los 130 L5 y 34 L6, y las ocho brechas restantes de preparación de
los métodos prioritarios. X01, X02 y X03 permanecen abiertas.

Conciliación del recurso del Installer con Worker-01
----------------------------------------------------

D04 / BLD01 / BLD03 / BLD04. La confirmación de ``worker-01-inc-0009``
se contrastó con los blobs históricos y con el registro
``research/worker01/inc-0009/package-results.json``. Su SHA-256 coincide
con la postimagen del manifiesto diferencial de Worker-01. La lectura
estática del PE original localiza la fila ``ManifestResource`` (token
``28000001``), nombre ``XuperTV-v3-fixed.zip``, flags 1, Implementation
0 y offset 0. El directorio CLR tiene RVA 20960 y 1480542 bytes; el
prefijo de longitud está en el offset de archivo 13280. Desde 13284,
los 1480538 bytes son idénticos al ZIP Manguangua histórico 2.0.49,
no al ZIP v3 histórico 2.0.47. Esta evidencia de tabla CLR complementa
la búsqueda de bytes de Worker-01; no se ejecutó el EXE.

El empaquetado de la revisión integrada
``6815806fabc30afd7ca6c1588b4521e9b872d566`` produjo un Channel.zip
experimental 2.0.50 de 1498949 bytes y SHA-256
``42d0f79e4d4ad91bd4c6ed0b50539da3a4536f60b510e7d8c9760caad947649a``.
Coincide exactamente con la identidad integrada de Worker-01; el
paquete de su rama local tiene otra identidad pese a la misma versión.
Ambas variantes declarativas (optimized y diagnostic) copiaron esos
bytes exactos a Installer/Channel.zip y declararon el recurso lógico
original. Bridge no recibió ese recurso. Ambos ZIP históricos se
rechazaron como entrada de esta identidad experimental.

El verificador ``research/worker02/inc-0010/resource_contract.py``
lee ManifestResource y compara el recurso con el Channel.zip efectivo;
los cinco contratos de ``test_resource_contract.py`` comprueban el
original y rechazan discrepancias de contenido, longitud, nombre e
implementación externa. Esta prueba sobre el original no acredita
un nuevo ensamblado. Queda pendiente ejecutar MSBuild/Roslyn y aplicar
el mismo control al PE de salida para cada perfil, antes de acreditar
la integración. No se ejecutó bsc, brs ni C#, ni se cualificó un perfil
operativo. Locator, Source Link y GitVersioning no son dependencias
obligatorias del empaquetador Roku. X01--X03 permanecen abiertas.

Control discriminante del recurso emitido
-----------------------------------------

XPR-BLD-RESOURCE-0001, coord-0016. En el verificador de inc-0010,
cinco valores de flags distintos de 1 y un tamaño de directorio CLR
fuera de límites fueron admitidos. Las nueve pruebas RED registran
seis fallas y dos errores por ausencia del control Bridge. Inc-0011
introduce ``research/worker02/inc-0011/output_contract.py`` sin alterar
la evidencia anterior. Las nueve pruebas GREEN y el contrato adicional
de identidad autorizada por revisión y perfil son satisfactorios.
Se rechazan flags, multiplicidad, implementación externa, offset,
directorio fuera de sección y bytes incorrectos. En Bridge se exige
cero recursos administrados y directorio vacío para los candidatos
actuales, que no declaran recursos. Otros perfiles requieren una
adjudicación específica. El lector se limita a PE32 y no constituye
un validador general de imágenes CLR. Los offsets originales no se
exigen para una salida nueva. La autorización de entrada debe proceder
de Coordinación; una huella autodeclarada no acredita procedencia.

Se conservaron los cuatro proyectos de inc-0009 y se verificó su
identidad respecto de coord-0016. La captura de Csc y las construcciones
Roslyn/MSBuild independientes permanecen pendientes de X02. No se
compiló ni admitió un nuevo PE, ni se declara N4/N5.

D01/D05: se preparó NativeListenerProbe.cs con una única sustitución
de listener a loopback y puerto efímero. Cinco contratos adicionales
cubren inicio, parada, ShutdownAll, AcceptLoop y evento FormClosing.
Las dos identidades generadas del cierre de AcceptLoop sólo tienen
relación indirecta y Main del Installer requiere un entorno STA
controlado con supresión del Load/OTA; no se cuentan como preparados.
Total: 24/27 preparados, tres brechas pendientes, sin ejecución C#.
Se preservan los contratos ZIP, HLS y NativeOwnerProbe anteriores.

Límites estructurales de metadatos PE32
---------------------------------------

XPR-BLD-CLR-F02, coord-0019: la mutación del campo de tamaño del
stream ``#~`` en offset 14576 de ART-002, de 5472 a cero, fue aceptada
por el verificador anterior; se reprodujo el informe original byte
por byte. No se modificó el EXE. Inc-0012 incorpora
``research/worker02/inc-0012/output_contract_v2.py`` y
``metadata_bounds.py``. La validación previa exige encabezados PE32,
secciones respaldadas, encabezado/directorio CLR, raíz de metadatos,
streams únicos, delimitados, no superpuestos, encabezado ``#~`` y
cardinalidades y tamaños de filas dentro del stream declarado.
Reutiliza ManagedImage y el control de recursos previo; los tamaños de
filas acotan la lectura, sin reinterpretar firmas o CIL. No constituye
un validador semántico CLR general. Se limita a PE32 con streams y
encabezados admitidos por el perfil actual. No infiere ausencia de
recursos de una imagen que no supera esa validación.

RED: 12 pruebas, 14 fallas de aserción en subcasos; GREEN: 12/12.
Los diez contratos de inc-0011 se ejecutaron contra la interfaz nueva
sin modificar sus evidencias. Ambas baterías pasan también con
``python -O``; las condiciones nuevas usan excepciones explícitas.
La prueba de check_pair rechaza el Bridge con F02 aun si Installer y
Channel.zip son correctos. Check_pair no acredita procedencia del
ensamblado, que requiere el registro de revisión, perfil, entradas,
compilador, Csc y build efectivo. No se ejecutó MSBuild ni C#; no se
acredita un PE candidato, N4 nuevo o N5. Las cuatro declaraciones de
inc-0009 y sus consumidores conservan la identidad recibida.

Preparación dirigida de las tres identidades restantes
------------------------------------------------------

Se verificaron las tres identidades CIL pendientes y AcceptLoop como
relación de contexto. NativeCallbackProbe.cs observa el WaitCallback
real de la copia mantenible adaptada, dos clientes distintos, captura de
propietario y cliente, barreras independientes, join del hilo de
aceptación y retiro de cada socket tras invocación. No acredita el retiro
automático por StopServer ni el dispatch sin instrumentación. Las dos
identidades generadas tienen preparación por sucesor semántico, no
identidad CIL acreditada. NativeEntryProbe.cs llama el Main mantenible
intacto en STA y prepara message loop, callback de UI y cierre acotado;
omite lectura de configuración y OTA de forma explícita. Se generaron
ambas copias y arneses de forma reproducible, sin compilación o ejecución.
Ver ``research/worker02/inc-0012/native-contracts.rst`` y
``method-gap-resolution.json``. Preparación acumulada: 27/27 (24 previas,
dos sucesores semánticos y un entrypoint mantenible); no implica cierre
de las tres identidades históricas por evidencia funcional. Se conservan
130 L5 y 34 L6 sin promoción. Contratos ZIP/HLS/HTTP anteriores intactos;
X01 deshabilitada, X02 P0 y X03 abierta.

Cualificación MSBuild y correcciones Desktop (inc-0014)
-------------------------------------------------------

XPR-W02-BUILD-0030-01. Revisión integrada de referencia 76c45cc5;
se preserva el padre local e32b756f. Con SDK 8.0.428 privado se
reproduce la sonda del mutex: XDG_RUNTIME_DIR=/run/oai inexistente
impide mutex con nombre, incluido NuGet-Migrations; el mutex sin
nombre funciona. Un directorio privado existente con modo 0700
permite los tres mutex y la CLI normal. No se modifica el SDK ni se
fabrican assets. BLD03/BLD05: 8 Restore y 8 Build MSBuild satisfactorios,
4 pares idénticos, 8 PE32 v2 admitidos y 682 registros CIL iguales a
Roslyn directo, sobre la revisión 74992ee0 autorizada. Las ocho imágenes
coinciden con coord-0030, no con los PE completos de Roslyn directo.
Los atributos y referencias comparados son iguales; MVID, timestamp y
sección .text difieren. DllCharacteristics cambia de 0x8540 a 0x8560,
coherente con /highentropyva+ observado. Csc incorpora además defines,
configuración de analizadores, opciones SDK y referencias en distinto
orden. No se atribuye causalidad exclusiva a esos parámetros.

D04: bajo XPR-COORD-0030-D04-0001 se modifica CheckGitHubUpdate y sus
auxiliares. La autoridad independiente exige versión, longitud, SHA-256,
revisión y origen exactos. No existe proveedor autenticado adjudicado;
updateAuthority queda nula y OTA falla cerrada antes de acceder a red.
Se impide redirección y se valida versión del manifest remoto. Los bytes
se leen con límite; se verifica el directorio ZIP, encabezados locales,
CRC explícito, tamaños reales, rutas, colisiones y manifest único. Se
rechazan cifrado, enlaces, múltiples discos, ZIP64, descriptores de datos
y campos extra no admitidos. No se extraen entradas a disco. Envelope
candidato: contenedor y expansión 8 MiB, 128 entradas, miembro 2 MiB,
ratio 64 y manifest 64 KiB. Se verifica la época de selección y la
secuencia de consulta al admitir y publicar; en rechazo se conserva
el archivo, selección, etiqueta y época de selección. La autoridad
permanece nula en el producto: el doble aislado aporta las identidades
y permite sólo HTTP loopback. No se introduce raíz de confianza.

RED histórico de 9/11 preservado; nuevo RED de cuatro casos adicionales
y un control que ya rechazaba por tamaño. GREEN: 44/44 contratos.
REFACTOR: tabla CRC-32 y campo de autoridad volatile; 49/49 casos
satisfactorios, incluidos los 11 anteriores con límites del fixture,
fronteras exactas y excesos de los seis límites candidatos, autoridades
ausentes/incorrectas/revocadas, HTTP truncado/503 y los tres ZIP
conocidos. Los 47 primeros resultados se conservaron al alcanzar el
límite del ejecutor; los dos restantes se ejecutaron con el mismo DLL.
No se acredita aceptación de todos los formatos ZIP ni autenticación
real del proveedor, OTA, transacción ante todo fallo de disco o UI
nativa. Ver ``research/worker02/inc-0014/fixture-measurements.json`` y
los resultados RED/GREEN/REFACTOR.

D02/D03: F04 se convierte en aserción y reproduce la sustitución del
sucesor. La admisión compara bajo procLock la época observada al entrar
a HandleSession antes de incrementar y retirar productor. La operación
retenida recibe 409; SID, PID, directorio y época del sucesor se
conservan. El stop explícito del propietario invalida la admisión
retenida sin revivir productor. Se preservan BR-LOSS, cinco controles
Bridge, 14 léxicos y las tres observaciones HTTP del Installer. El
fence es local: no deduce orden de intenciones no observadas, no
autoriza transferencia ni implementa X01. Las pruebas ejecutan cuerpos
mantenibles con dobles CoreCLR declarados; las fuentes completas
modificadas compilan contra net48 sin acreditar un nuevo recurso ni
perfil de salida de la revisión corregida. Los cinco arneses STA
anteriores no se ejecutan en Linux; no se promueven métodos históricos.

BLD07: autoridad coord-0030, 12 actividades y 946 registros verificados;
se preserva la política y se proponen cambios compartidos con preimagen.
Los PE de la revisión autorizada y los de comprobación de fuente no
se ejecutan ni incorporan a Git. Se conservan 27 prioridades, 130 L5 y
34 L6. X01 deshabilitada, X02 P0 para componentes restantes, X03 abierta.
No se acredita N4 integral, N5 ni promoción canónica.

Aprovisionamiento y ejecución efectiva (inc-0013)
-------------------------------------------------

XPR-W02-BUILD-0028-01. Desde el padre local inc-0012 se recuperó
xpr-integrated-0026 (coord-0028) y se verificaron los originales SDK
8.0.428 y referencias net48 1.0.3. Extracción privada; 5559 miembros TAR,
374 miembros NuGet y CRC satisfactorio. Roslyn 4.11.0-3.25569.22,
CoreCLR 8.0.34 y MSBuild 17.11.71.50904; las dos huellas de compilador
coinciden. No se instaló globalmente ni se activó AP compartido.

BLD03/BLD05: ocho compilaciones Roslyn directas de la revisión
``74992ee0e19e53abe13d359ea3be6316f422666b`` produjeron cuatro pares
idénticos, iguales a coord-0028; ocho admisiones PE32 v2 satisfactorias.
Los 682 registros de métodos (341 por conjunto de cuatro perfiles)
coinciden con los inventarios de referencia. Los cuatro perfiles declaran
AssemblyVersion 2.0.50.0 y el atributo informativo incorpora esa revisión;
la lectura se hizo con PEReader/MetadataReader, sin cargar los EXE.
El Installer contiene los bytes autorizados de Channel.zip (1498949 bytes,
SHA-256 a0077b9afb53f7e1aa6c2114a7521cc97de035bca0779d548c36cfa314611d39),
con nombre lógico, flags e Implementation esperados. Bridge carece de
recursos administrados. Los cuatro proyectos se evaluaron por MSBuild.dll;
Restore falla con IOException del mutex NuGet-Migrations. No hubo Build
MSBuild, argumentos Csc de MSBuild ni equivalencia entre mecanismos.

D02/D03: BridgeDirected y extensión léxica se compilaron y ejecutaron en
CoreCLR con sus sustituciones declaradas. Cinco controles Bridge pasan;
pérdida de respuesta conserva propietario, pero la aceptación anterior
tardía devuelve 200 y sustituye al sucesor (F04). El código de salida del
arnés no incluye esa observación negativa. Los 14 casos léxicos pasan
sobre ReadHttpRequest y el oráculo del arnés, no sobre un codec X01 real.

D04: InstallerDirected observa HTTP 200, 503 completo y excepción 503
truncado. InstallerUpdateDirected obtiene dos contratos satisfactorios
(válido vigente y válido obsoleto) y nueve fallas discriminantes: el paquete
inválido reemplaza la selección vigente. Se confirma RED de truncamiento,
CRC, versión, rutas, colisiones y límites del fixture, no una corrección
GREEN productiva. La política de integridad, límites y autenticidad queda
pendiente de adjudicación; no se modifica CheckGitHubUpdate.

D01/D05: las cinco pruebas STA ya preparadas compilan con Roslyn/net48;
no se ejecutan en Linux. Sus sustituciones y fronteras se conservan.
No se promueve ningún método histórico a L6. Se conservan los 130 L5,
34 L6 y 27 prioridades preparadas. X01 deshabilitada, X02 abierta P0 para
restantes componentes y X03 abierta. BLD07: 12 actividades, 698 registros
con la autorización coord-0028; no se autoautoriza nueva evolución.

Evidencias en ``research/worker02/inc-0013/``: resultados de build y CIL,
atributos, consumidores, RED de actualización, compilaciones STA y
propuesta del workspace compartido. Los binarios originales y generados
se mantienen fuera de Git. No se acredita N4 integral, N5 ni promoción.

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


Observación documental XPR-TSK-ASIS-D01-01
------------------------------------------

Conciliación documental candidata. Descripción acotada a la revisión privada de Desktop; no se atribuye automáticamente al baseline común ni se promueve la implementación.

Se conserva el denominador histórico de 164 métodos y 27 prioridades L5. La identidad de la fuente privada no sustituye la huella CIL del original.

Revisión privada: ``d20d0d95cf3c0859026b6e542bcc14a6ad467123``.

Referencia de recepción: ``XPR-TSK-ASIS-D01-01``, incremento ``d5543471f4a00c3492477cdc50159e808310f761``. El registro ``.agents/workspace/agent-engineering/runs/coord-as-is-receipt/receipt.json`` identifica la propuesta, su preimagen, evidencia y límites. No constituye cierre funcional ni nativo.

Disposición residual de localizadores Desktop
=============================================

Control ASIS-0007; unidad D01. Se revisaron 19 relaciones
residuales y 0 registros de manifiesto. No se ejecutaron consumidores
históricos, ni se autoriza retirada, admisión BLD07 o promoción.

* ``ACTIVE_DOCUMENT_LOCATOR_PROPOSED``: 1.
* ``COLOCATED_DEPENDENCY_IDENTITY_VERIFIED_RUNTIME_RESERVED``: 4.
* ``EXECUTABLE_DEPENDENCY_IDENTITY_VERIFIED_RUNTIME_RESERVED``: 3.
* ``FROZEN_REFERENCE_PRESERVED``: 8.
* ``QUALIFIED_GUARD_RUNTIME_RESERVED``: 3.

Localizadores candidatos (no sustituyen la procedencia congelada):

* ``research/worker02/inc-0009/recipe.json``
  -> ``.agents/workspace/artifact-qualification/runs/desktop-historical-inc-0009/recipe.json``.
* ``research/runs/worker02/inc-0001/method_contracts.json``
  -> ``.agents/workspace/artifact-qualification/runs/desktop-baseline-inc-0001/method_contracts.json``.
* ``research/worker02/inc-0012/native-contracts.rst``
  -> ``.agents/workspace/connection-lifecycle/runs/desktop-historical-inc-0012/native-contracts.rst``.
* ``research/worker02/inc-0012/output_contract_v2.py``
  -> ``.agents/workspace/connection-lifecycle/runs/desktop-historical-inc-0012/output_contract_v2.py``.
* ``research/worker02/inc-0010/resource_contract.py``
  -> ``.agents/workspace/audio-equivalence/runs/desktop-historical-inc-0010/resource_contract.py``.
  Variante posterior; no equivale al blob histórico.
* ``research/worker02/inc-0014/fixture-measurements.json``
  -> ``.agents/workspace/installer-decompilation/runs/desktop-historical-inc-0014/fixture-measurements.json``.
* ``research/worker02/inc-0011/output_contract.py``
  -> ``.agents/workspace/bridge-decompilation/runs/desktop-historical-inc-0011/output_contract.py``.
  Variante posterior; no equivale al blob histórico.

La recuperación histórica conserva la revisión exacta del registro.
Los destinos requieren adjudicación de Coordinación antes de retirada.
