.. _xpr-product-characterization:

Caracterización directa del producto
=====================================

:Control: XPR-COORD-PRODUCT-CHARACTERIZATION-0001
:Versión: 1.0.0
:Estado: alcance operativo candidato; no constituye aceptación funcional.
:Referencia integrada: 744379d72e03425174a27fd45dfbd7104ad1f4bb.

Propósito y autoridad
---------------------

Complementa :doc:`product-value-control`. Se conserva el objetivo
Roku-only instalable mediante Developer Mode. Bridge e Installer son
implementaciones AS-IS que se deben comprender y caracterizar; no son
nuevos productos objetivo. Las pruebas deben invocar las fuentes reales,
no traducir su algoritmo a un modelo Python. Se sustituyen únicamente
las dependencias externas indispensables y se registra el alcance de
cada sustitución. Una expectativa sin ejecución no es un resultado.
Los fallos de caracterización no se ocultan ni se corrigen modificando
producción o cambiando el oráculo sin justificación.

Este control dispone el alcance efectivo de las actividades existentes.
Conserva sus identificadores, contratos originales, estados, Ownership,
prioridades históricas, genealogías y evidencias. Autoriza preparación
local de pruebas del producto en ``tests/`` dentro del Ownership indicado;
no autoriza compilación, instalación, ejecución de binarios, conexión
externa, modificación de producción, activación de BLD07 o promoción.
Los cambios en los criterios y rutas de escritura se leen junto con
este control; los Task Contracts históricos no se reescriben.

Referencias metodológicas congeladas
------------------------------------

Se examinaron las distribuciones de Library/Roku/References:

* maestro-roku-0.72.0.tar.gz: Rooibos, preparación y limpieza, sustitución
  de dependencias de nodos. Véanse bsconfig-test.json,
  src/source/tests/BaseTestSuite.spec.bs y docs/Node-Classes-Testing.md.
* playlet-0.48.11.tar.gz: prueba del coordinador real de reproducción
  VideoPlayerDevSeam.spec.bs y JobSystem.spec.bs. Separación del
  dispositivo y control de estados, callbacks y cancelación.
* dd-sdk-roku-1.7.0.tar.gz: test/source/tests/core/Test__WriterTask.bs,
  verificación de efectos observables sobre recursos y archivos.

Se adoptan prácticas, no dependencias ni código externo. No se incorpora
Datadog ni se autoriza telemetría remota. Rooibos es una alternativa
pendiente de compatibilidad y disponibilidad material.

Línea base de pruebas del producto
----------------------------------

``tests/desktop/DesktopCharacterization.csproj`` enlaza los archivos
XuperTvBridge.cs y XuperTvInstaller.cs originales. La suite preparada
contiene cinco casos Bridge y ocho Installer; usa reflexión de métodos
estáticos privados sin iniciar formularios ni los Main originales.
La sintaxis C# 5 y el destino net48 se contrastan con build/profile.json.
El resultado actual es AUTHORED_NOT_COMPILED_NOT_EXECUTED; no acredita
los ejecutables distribuidos, audio audible, sesiones reales, STA,
autoridad de descarga, actualización, instalación ni equivalencia nativa.
``tests/desktop/README.rst`` contiene identidades y límites exactos.

La preparación de nuevas pruebas debe reutilizar los casos históricos
C# de audio, sesiones, arneses e Installer cuando su procedencia y
aserciones sean aplicables. No copiar el algoritmo productivo al test.
Cada prueba debe identificar la fuente real y revisión, entrada,
resultado esperado y observable, efectos, dependencias, y condiciones
de ejecución. Usar los mecanismos de pruebas existentes antes de
incorporar otro framework, ejecutor o lenguaje auxiliar.

Alcance operativo de los Workers
--------------------------------

Worker-01, ASIS-0007: conservar R01-08, R02-08 y R05-08. Sustituir
el desarrollo obligatorio de los tres sucesores Python por pruebas
BrightScript/BrighterScript sobre fuentes reales. R01-08: ManifestProxy
(identificar script desde XML) y VideoPlayer, transiciones HLS y estados
observables. R02-08: BridgeTask, sesión, SID, correlación y callbacks.
R05-08: TsAudioProxy y CodecProbeTask, pistas, selección y capacidades.
Preparar únicamente casos directamente ligados a R01/R02/R05 en
``tests/roku/``; no modificar componentes productivos. R03/R04 y las
80 remisiones permanecen bajo Coordinación. Si no existe seam seguro,
documentar el mínimo contrato y la adaptación requerida, sin ejecutarla.

Worker-02, ASIS-0008: conservar D01-09, D02-09 y D03-09. D01-09 revisa
la suite integrada de 13 casos contra las fuentes C# reales, su
procedencia, los arneses históricos y las expectativas; proponer pruebas
adicionales discriminantes de equivalencia si son necesarias. D02-09:
propiedad, sustitución de sesión, callbacks y finalización en Bridge.
D03-09: AudioMap, clasificación, encoder reportado frente a efectivo,
metadatos y dependencias observables de Bridge. Los cambios se limitan
al código y proyecto de pruebas en ``tests/desktop/`` y su documentación.
No crear el lector de localizadores ni ampliar topologías Python como
entregables obligatorios. D04 (admisión ZIP, autoridad, publicación e
Installer) y D05 (ciclo de recursos y STA) quedan priorizados para
refinamiento y siguiente despacho, no para una nueva ejecución automática.
Los 60 expedientes de decisión y 33 retiradas siguen en Coordinación.

Worker-03, ASIS-0006 y complemento: Q01-07 y Q02-07 conservan replanning;
Q03-07 conserva awaiting_review. Priorizar identificación de perfiles,
SDK, referencias net48, compilador y toolchain BrighterScript existentes,
condiciones de aislamiento, entradas/salidas y construcción reproducible
de pruebas y paquete Roku. Preparar un procedimiento mínimo de ejecución
con las herramientas ya establecidas; no crear otro sistema de build
ni un administrador Python de suites. Q03 revisa el criterio de evidencia
sin repetir sus 219 registros. X02 permanece bajo Coordinación. Los tres
sucesores históricos y sus deficiencias se preservan; su normalización
por estilo queda diferida hasta necesidad de uso demostrada.

Coordinación y suficiencia
--------------------------

C01: integración local, custodia y decisiones de admisión. C02: relaciones
SEM y NET respaldadas por contratos comprobables del producto. C03:
documentar resultados reales y límites, mantener RST y PlantUML existentes.
C04: adjudicar suficiencia con cobertura de responsabilidades, resultados
ejecutados y brechas explícitas. C05/C06 siguen condicionadas a C04.
No se acredita Modular Monolith por simple intención ni se promueve TO-BE.

Medir responsabilidades caracterizadas, contratos comprobados en la
implementación, regresiones detectadas y capacidades realmente trasladadas.
Separar escrito, compilado, ejecutado, observado, reproducido y adjudicado.
No usar recuentos de scripts o pruebas escritas como avance funcional.
Las rutas históricas se preservan; la migración no obliga a mantener
herramientas auxiliares sin utilidad demostrada. No se establece STOP general.

Contratos de admisión y siguiente frontera de ejecución
-------------------------------------------------------

Coordinación revisó las once fuentes C# históricas de Desktop (inc-0016
hasta inc-0018). Se seleccionan escenarios, no arneses copiados ni modelos.
La suite enlazada al producto incorpora un caso adicional de orden de seis
pistas y 16 casos ZIP por identidad. El total preparado es de 30 casos:
seis Bridge y 24 Installer. Ninguno se declara compilado o ejecutado.
Tres contraejemplos del lector histórico (trailing, concatenated y
truncated-eob) conservan la expectativa de rechazo. No se incorpora el
analizador DEFLATE experimental.

El parche de bccf2044cef07fcebc29431da9dc35aee26bdb89 sobre Installer
aplica limpiamente como propuesta, pero no se integra: una comprobación
posterior al archivo provisional no elimina la ventana de concurrencia
hasta la publicación. Se necesita una prueba sobre la fuente real y una
adjudicación del punto de linealización, sin habilitar OTA.

Se recuperaron desde Library/Roku los dos originales del SDK Linux
8.0.428 y referencias net48 1.0.3, y se verificaron sus hashes, dos
componentes del compilador y ocho referencias. No se activó el SDK ni se
ejecutó una compilación. La compilación cruzada Linux con referencias
net48 no acredita ejecución en Windows/.NET Framework ni STA.

BLD07 conserva su política institucional. Se prepara una propuesta de
admisión por ruta e identidad exacta de las dos fuentes C# de pruebas;
no se abre indiscriminadamente tests/ ni se publican ZIP o binarios.
La regularización histórica masiva permanece separada por autoridad.
La transferencia de Worker-02 continúa independiente; no se emiten
nuevos despachos en esta operación y se preservan las tareas originales.

Transferencia Desktop y alcance dirigido
----------------------------------------

XPR-COORD-HANDOVER-W02-0002: custodia aceptada con condiciones.
El padre oficial inc-0025 y la rama documental e22360edf8e82e8a3baf9a22e8001a75ccc31a01
son recuperables. Los productos técnicos de ASIS-0008 no están disponibles;
no se reconoce inc-0026. El alcance auxiliar se dispone como
SUPERSEDED_BY_PRODUCT_CHARACTERIZATION_OUTPUTS_UNAVAILABLE.
Los estados históricos no se convierten en aceptación.

XPR-COORD-W02-CHARACTERIZATION-0001 v1.0.0 dirige las tres tareas
existentes a la revisión concreta de las 30 pruebas C# preparadas,
preflight de compilación, fronteras reales de sesión y audio. No se
reconstruyen las herramientas perdidas. D04/D05 y las decisiones de
publicación permanecen bajo Coordinación. No se habilita compilación
ni ejecución; no se introduce nuevo código Python o producto paralelo.
Referencia congelada: daee21fd0301a126835cde746323053053bb65f4.

Separación de ingeniería local y publicación
--------------------------------------------

:Control: XPR-COORD-LOCAL-ENGINEERING-0001 v1.0.0.
:Disposición: instrucción de Dirección sobre ingeniería inversa y pruebas.

Se sustituye el alcance restrictivo anterior para el trabajo local del
proyecto. Los controles de publicación BLD07 no son precondiciones para
investigar, decompilar, editar fuentes, compilar, ejecutar pruebas o
versionar resultados en repositorios locales de custodia controlada.
Esta disposición complementa los despachos vigentes sin alterar sus
Assignment, Ownership, objetivos, genealogías ni evidencias históricas.

* Se admite C#, BrightScript y demás fuentes necesarias, incluidas las
  variantes no revisadas todavía, para desarrollo y pruebas locales.
* Las fuentes modificadas generan identidades nuevas; se conservan las
  preimágenes y se registra su procedencia. Una huella anterior no limita
  nuevas versiones, pero no se atribuye su identidad a otros bytes.
* Se admite la recuperación, extracción, análisis y uso local de ZIP,
  EXE, DLL, PDB, NUPKG, IL y material decompilado necesario. Los originales
  permanecen intactos. Las salidas generadas, SDK y cachés pueden quedar
  fuera del árbol versionado, con identidad y recuperación verificables.
* La compilación y ejecución local de pruebas del producto y herramientas
  verificadas se autorizan dentro del alcance asignado y un entorno
  aislado, con fixtures controlados, sin requerir una aprobación externa
  por cada cambio de fuente o iteración. Registrar efectos, salidas,
  fallas y restricciones reales; no ejecutar binarios de procedencia
  desconocida ni operar sobre dispositivos o servicios ajenos.
* BLD07 conserva un ámbito de publicación separado. No se requiere su
  admisión para trabajar localmente ni se deduce que un resultado local
  sea publicable, distribuible o institucionalmente aceptado. G02, push,
  OTA real, credenciales, derechos de terceros y conexiones externas no
  se amplían por esta disposición. X02 mantiene su Ownership.

El verificador existente admite ``--scope local`` para auditar custodia
sin filtros de extensión, lista de fuentes revisadas, acceso público
obligatorio ni digest independiente de autorización. La comprobación de
manifiestos, rutas, historia y bytes declarados sigue vigente. Los
resultados todavía no registrados no impiden desarrollar ni compilar;
se regularizan al consolidar la custodia. La auditoría local no es una
admisión BLD07 y no modifica sus manifiestos o autoridades.
``--scope publication`` conserva el comportamiento de publicación anterior.
La propuesta anterior de admitir dos fuentes C# por hash queda desplazada
como requisito de trabajo local. No se justifica crear más infraestructura
auxiliar; se priorizan las pruebas que ejercen el código real.

Ejecución local de contratos del producto
-----------------------------------------

Control XPR-COORD-PRODUCT-EXECUTION-0001. Sobre la referencia 2b7b054,
Coordinación recuperó los originales SDK 8.0.428 y net48 1.0.3 y ejecutó
Roslyn 4.11.0. Las 30 pruebas Desktop compilaron con las dos fuentes
productivas originales. Dos compilaciones deterministas produjeron un
PE32 idéntico. No hay ejecución Desktop: el runtime Linux 8.0.34 no
proporciona Windows Forms/net48 y no se localizó Mono o Wine. No se
confunden los casos preparados con resultados GREEN. La revalidación
provisional de Installer y los contraejemplos DEFLATE siguen pendientes
hasta obtener evidencia de ejecución real.

Se recuperaron los 248 originales npm (214 del archivo principal y 34
del expediente anterior), con SHA-256 y SHA-512 coincidentes. Se
restauraron brs 0.45.0 y BrighterScript 0.73.9 sin descarga externa.
BrighterScript validó el canal sin creación de paquete ni despliegue.
Las suites nuevas en tests/roku/ ejecutaron 31 casos sobre las fuentes
productivas: 19 de TsAudioProxy y 12 de ManifestProxy, todos PASS.
Se comprobó salida, número de aserciones y ausencia de fallas; las
advertencias de Task delimitan la capacidad del intérprete. No se
acredita reproducción física ni SceneGraph real. No se modificaron las
fuentes del producto ni se generaron modelos Python.

La evidencia está en .agents/workspace/product-characterization/runs/
coord-local-execution/verification.json. Se mantiene la separación entre
custodia local y publicación. ILSpy 9.1.0.7988 no fue localizado como
paquete original en el ámbito examinado. Las decisiones siguientes son
conseguir un entorno de ejecución Desktop y ampliar los contratos
reales de sesión, recursos y reproducción con las fronteras pertinentes.

Continuidad de caracterización y aprovisionamiento
--------------------------------------------------

Coordinación recuperó coord-0032 y adjudicó CHARACTERIZATION-0001.
Los cambios de pruebas Desktop distinguen NOT_RUN de FAIL por fixture
individual; se conservaron las dos fuentes C# productivas. Dos nuevas
compilaciones deterministas de 30 casos fueron exitosas; no se ejecutaron
por ausencia de runtime Windows/net48. La evidencia y los tres despachos
actualizados residen bajo .agents/workspace/product-characterization/.
Los 36 originales X02 restantes se verificaron individualmente y se
confirmó ILSpy 9.1.0.7988. La recepción histórica 287/287 no equivale a
aprovisionamiento ni cualificación. Se mantiene X02 en Worker-03. No se
promueve la referencia institucional ni se modifica BLD07.

Recepción acumulativa de caracterización Desktop
-------------------------------------------------

Coordinación recuperó los doce originales de CHARACTERIZATION-0002 y
su continuación, verificó diez checksums, reconstruyó ambos commits y
reprodujo la aplicación y reversión exacta de los dos diffs. Se admite
el candidato acumulativo f0cdf355 mediante avance rápido exclusivamente
para ingeniería local. Se conservan las dos fuentes productivas
modificadas con sus identidades anteriores y nuevas; los originales
ZIP y EXE permanecen intactos. La decompilación recibida identifica
no equivalencia de los EXE distribuidos con las fuentes mantenibles;
no se repitió ILSpy ni se ejecutaron esos EXE en esta recepción.

Coordinación reprodujo dos compilaciones net48 idénticas del candidato
final (109,568 bytes, SHA-256
4ae4c843dd441e6dab151b468c3e13126ef71d533827f7894de110908b8442dc).
La suite de 57 casos incluye 48 productivos y nueve del arnés; todos
quedan NOT_RUN en net48. Los nueve casos del arnés compartido pasaron
independientemente en .NET 8 Linux. Git Gate pasó para ambos commits y
sus siete pruebas de regresión. Se preserva la evidencia de ILSpy con
espacios finales; el código y las pruebas pasan diff --check ordinario.
La recepción no reproduce los 16 fixtures privados ni la ejecución
nativa del producto, ni declara cerradas las incidencias históricas.

CHARACTERIZATION-0003 focaliza D02 en intercalados reales de sesión,
propiedad y respuesta; D04/D05 en procedencia, punto de publicación,
consumo y retiro de paquetes; D01 en ejecución efectiva de los contratos.
D03 conserva su evidencia y D03-F01-SPIKE permanece reservado. La
revalidación de provisional no acredita atomicidad. Se conserva
fail-closed y la obligación de admisión DEFLATE estricta; no se activa
el prototipo ni se debilitan expectativas. Las decisiones históricas
reservadas, BLD07 y la referencia institucional siguen intactas.
La disponibilidad de Windows/net48 es una obligación específica,
no un bloqueo de todo el trabajo local independiente.
