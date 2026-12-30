Actividades al 12 de diciembre de 2026
======================================

Seguimiento del incremento modular
-----------------------------------

La revisión local ``527d970043cee04687a6eb2ac8c1c0017e2035b4``
reprodujo el flujo sintético de Roku (362 aserciones), además de
controles dirigidos de catálogo, audio, inicio VOD, Portal y
recuperación de Vivo. Bridge se comprobó con dobles y TCP localhost;
el arnés net48 sólo se compiló. Las cohortes no son aditivas.
Consulta :doc:`/quality/recovery-verification` para la evidencia y
:ref:`xpr-adaptive-planning` para la trazabilidad a PBI y tareas.

Prioridad P0: reproducir el corte en CI Git Bash con su revisión e
insumos exactos y dejar la evidencia a disposición de Dirección.
La reproducción física sigue bloqueada hasta la autorización
correspondiente. C06, Quality Gate y BLD07 no cambian de estado.

.. note::

   Para la recepción Windows del 27 de diciembre, consulta
   :doc:`planning/execution-populations`. Stage 2 registra 31
   controles portables en Windows en una población separada.
   En el corte histórico ``d7566996`` se verificaron aparte 9 controles
   TCP de listener y 19 de sesión con arneses .NET Framework en Windows.
   Los 28 controles no se agregan a Stage 2, a Windows 0007 ni a la
   cualificación del producto actual. WinForms, FFmpeg real y Roku
   físico no quedan acreditados por estos arneses.

   En ``8f524480`` se verificó la ejecución offline automatizada: Restore,
   12 referencias, 9 controles TCP y 31 de sesión bajo .NET Framework.
   Los 40 resultados pertenecen sólo a esa revisión y no se suman a los
   28 históricos. No se construyó ni ejecutó el producto.

   En ``7b58ca63`` se verificaron 122 entradas de compilación de
   fuentes y 4/4 formatos con medios sintéticos en Windows x64.
   Las 55 solicitudes fueron por loopback; esta cohorte no se suma
   a Desktop ni acredita Roku físico o una revisión posterior.

   La repetición integral Windows de BrightScript en ``7b58ca63``
   quedó incompleta según Dirección: 182 PASS reportados y 180 sin
   aserción, clasificadas NOT_RUN. Dirección reprodujo el impedimento
   de descubrimiento SceneGraph fuera del producto; no son 180 fallas
   funcionales. Dirección confirmó el patrón Win32 como causa y el
   RED/GREEN experimental del XML personalizado; las cuatro suites
   todavía requieren revalidación.

   El complemento Windows de ``7b58ca63`` recuperó los 180 casos en
   cuatro suites con una copia experimental de brs. Los 362/362 se
   acumulan entre dos ejecuciones y no se acreditan a la punta actual.

   Dirección adjudicó por separado la campaña Windows con adaptador
   versionado en ``92eb592d``: 362/362 y 11 suites, una ejecución.
   No se suma a las pruebas históricas ni acredita Roku físico.

   Dirección adjudicó 121/121 insumos Windows y la identidad del
   contrato para XPR-ROKU-LAB-0001 en ``e79c2c91``, con herramientas
   ``3d78fdfe``. La primera construcción privada se verificó por bytes;
   el expediente está en custodia privada. La instalación y las
   pruebas físicas siguen NOT_RUN. Consulta :ref:`xpr-roku-physical-lab`.

   En LAB-0002 Dirección reportó resultados incompletos en Películas,
   Series y Buscar. Las pruebas locales reprodujeron dos límites: VOD
   podía detenerse con un total ausente o enviado como texto, y Buscar
   sólo solicitaba la primera página. El incremento permite continuar
   bajo demanda, conserva filas y no modifica el ZIP entregado. Aún
   falta verificar cuántas páginas entrega el proveedor y comprobar
   catálogo y reproducción en Roku físico.

Flujo Git y CI/CD
-----------------

Dirección confirmó develop y test en ``0dafd2c8``, main en
``1c03939f`` y Public verification #3 satisfactoria. El flujo ordinario
usa PR a develop y verificación independiente por SHA; los bundles
quedan como respaldo sin conectividad autenticada.
Project Manager conserva criterios y evidencia en el Sprint Backlog.
Build y Quality verifican ascendencia sin dependencia de la rama
histórica, REST sin GitHub CLI y los casos negativos de promoción.
Consulta :doc:`/engineering/ci-cd`. La cualificación Git Bash del nuevo
corte y la promoción estable siguen pendientes. No cambian C06, BLD07
ni Quality Gate.

Base de trabajo
---------------

Antes de XPR-INIT-02, rama work, HEAD inicial b8451e9ab3b62111b64c7273ae7943d42a4fefa9,
árbol limpio. Se verificaron las ocho huellas anteriores. No había autoridades
locales ni tablero previo. Las rutas de evidencia parten de research/runs/.
El informe :doc:`/project-management/succession/baseline` describe 8656d3b, anterior a los cambios.

Entregas verificables
---------------------

* T01 · O1 · Canal. Corrección local de B-01. Requiere bsc y brs.
  Aceptación en escritorio: cero diagnósticos y las mismas once salidas
  esperadas en ambas revisiones. Evidencia en before.log, current/static.log
  y current/regression.log. Véase :doc:`/quality/quality-detail`.
* T02 · O2 · Distribución. Requiere las reglas del publicador y los dos ZIP.
  Aceptación: reproducir las inclusiones y exclusiones en datos sintéticos,
  conservar los originales y explicar cada diferencia nueva. Ver
  current/auxiliary.log, build.log y compare.log dentro de current.
  El candidato tiene 72 archivos y ninguna entrada de directorio. Frente a
  Manguangua cambia únicamente el reproductor. Frente a v3 hay diez archivos
  distintos, el mismo conjunto que en la línea base. Sin publicación.
* T03 · O3 · Documentación. Migración de cinco informes a reStructuredText,
  diagrama PlantUML y SVG, tablero y verificador. Aceptación: compilación
  estricta sin advertencias y registros independientes en current/status.json
  y current/docs.log. Véase :doc:`/quality/recovery-verification`.

Pendientes por responsable
--------------------------

* T04 · O1 · Pruebas Roku. Bloqueada por falta de equipo autorizado.
  Confirmar T01 con altura entera, selección manual y automática y cambio
  de pista. Registrar modelo, firmware y resultado de cada etiqueta.
* T05 · O1 · Multimedia. M-02 corregido en :doc:`/quality/experiments/windows-hls`.
  Validar cambios de origen y reproducción continua en Roku.
* T06 · O1 · Datos. F-01, F-02 y N-01 corregidos en simulación.
  :doc:`/analysis/catalog` cubre nueve secuencias de paginación y sesión.
  :doc:`/architecture/ota` cubre 24 casos. Verificar entrega real de eventos.
* T07 · O2 · Windows. :doc:`/quality/desktop-check` confirma divergencias
  de versión y métodos. Pendiente de entorno Windows aislado y procedencia
  verificable del puente. Resolver B-02 y ejecutar D-01 a D-05 según
  :doc:`/architecture/desktop`. Exigir identificación de versión, resultado
  real de descarga y cierre, pistas previstas y retorno al conteo inicial
  de procesos. No se ejecutaron binarios distribuidos.

XPR-INIT-02 · Persistencia y continuidad
-------------------------------------------

* T08 · O3 · Repositorio. Regularización concluida. Base 46c58e8 recuperada
  en work. Dos árboles conservados y publicados hasta 50f079e. Autoridad,
  hook y verificador publicados en 45ca755. Las siete pruebas de sintaxis
  e identidades pasaron. Revisión semántica adicional según G01.
  Evidencia en :doc:`/project-management/lessons-learned/publication`.
* T09 · O3 · PR 1 integrado por avance rápido en 9bdfecd.
  Un clon nuevo reprodujo los resultados y las dos ramas coincidieron.
  Se conservaron los paquetes originales y las identidades de los commits.
* T01 a T03 concluyeron en escritorio. El inventario y la matriz de
  :doc:`/project-management/succession/baseline` siguen aplicando al despliegue original.
  Usar las pruebas T05 y T07 para distinguir el código de los artefactos
  distribuidos. Las nuevas bitácoras están en research/runs/hls.log y
  research/runs/desktop.log.

XPR-EXEC-01 · Investigación transversal
----------------------------------------

* T10 · O2 · :doc:`/architecture/bridge`. D-04 corregido en el canal.
  Seis falsos positivos reproducidos y quince casos locales conformes.
  D-05 se verificó después con un reloj sintético. Falta medir en Windows.
* T05 · WS05. Las 23 ventanas locales pasan tras conservar marcas por
  segmento y contabilizar las transiciones que salen de la ventana.
  Evidencia histórica hls.log y nueva hls_green.log en research/runs.
* T05 · WS07 y WS13. :doc:`/requirements/subtitle-contracts` corrige M-01 y
  M-03 en simulación. Comprobar el borrado durante interrupción física.
* T11 · WS06. :doc:`/architecture/audio` corrige A-01 y A-02 en el canal.
  Se reprodujo D-03 con dos órdenes de pistas y seis segmentos. Separar
  el comportamiento del código C# de la versión distribuida.
* T07 · WS11. :doc:`/engineering/assembly-detail` compara siete entregas.
  Faltan fuentes que correspondan con las instrucciones del puente.
* T12 · WS14. R-01 corregido en :doc:`/quality/experiments/probe`. Los 13
  controles de transporte pasan. Medir liberación real en Roku.
* T07 · WS10. D-02 y R-02 corregidos en la fuente del
  :doc:`/architecture/installer`. Doce controles de Roslyn pasan con
  transporte simulado. El ejecutable de referencia sigue intacto.
* T07 y T11 · D-01 y D-03 corregidos en las fuentes. Diez controles
  de versión del recurso pasan y las dos pistas sobreviven en los dos
  órdenes de idioma. Los ejecutables publicados no se reconstruyeron.
* T13 · O2 · :doc:`/architecture/deadline`. D-05 reproducido y corregido
  en simulación. Compilación cruzada de los dos formularios exitosa.
  Probar carga real, sustitución y parada con Windows y Roku.
* T14 · WS01, WS02, WS03, WS04, WS13, WS14 y WS15. Índices
  :doc:`/architecture/structure-detail` y :doc:`/architecture/transports`
  reproducibles. Incluyen los 75 archivos del canal y auxiliares, 586
  rutinas y 367 sitios de transporte, tiempos o recursos. Revisar las
  29 rutinas sin llamador estático antes de retirar código.
* T15 · WS16. Verificación conjunta según :doc:`/quality/recovery-verification`.
  Los resultados históricos en runs/current pertenecen al trabajo
  inicial. La nueva captura está en research/runs/exec01.

Cobertura por flujo
-------------------

La numeración de :doc:`/architecture/flows-detail` preserva la línea base. Los
identificadores corresponden a recorridos, no a pruebas de extremo a extremo.

* R01 y R02. Inicialización y registro caracterizados por inspección.
  Falta encendido en frío, cierre, reanudación y persistencia entre reinicios.
* R03, R04, R05 y R07. Casos aislados de renovación, actualización,
  categorías y paginación con tareas simuladas. Falta sincronía real.
* R06, R09 y R10. Navegación, búsqueda y favoritos caracterizados por
  inspección. Verificar foco e historial en televisor.
* R08 y R11. Cobertura parcial de sondeo, variantes, pistas, recuperación,
  manifiestos y cierre. No se probaron los decodificadores físicos.

Se ejercitaron partes de seis de once recorridos. Los seis contratos C01
a C06 de transporte distinguen creación, error y cierre. Ninguno acredita
disponibilidad de un servicio de terceros. B-02 permanece abierto pese a
la compilación cruzada. Ninguna prueba acredita una fuga de memoria real.

* T16 · WS03 y WS04. C05 verificado con siete conexiones TCP locales,
  una lista y un segmento sintéticos. Se comprobó el fin de cada
  conexión y que la escucha sobrevive al cierre de sesión. Evidencia
  en research/runs/loopback.log. Queda el ensayo entre equipos físicos.
* T17 · WS05. M-04 corregido en el ensamblador. Cinco fallos de identidad
  en la revisión integrada y 31 casos correctos con el cambio. Validar en
  el dispositivo un cambio de servidor con numeración independiente.

XPR-EXEC-02 · Reconstrucción y cualificación
---------------------------------------------

* T18 · WS17 y WS18. :doc:`/engineering/provenance` identifica cuatro
  originales, 16 objetos y cinco distribuciones ZIP. :doc:`/engineering/managed-inventory`
  recorre 164 cuerpos CIL sin ejecutar los EXE. Pendientes las fuentes
  exactas y las condiciones de redistribución. Mantener separados los
  candidatos y los originales. No instalar en Roku ni publicar OTA.
* T19 · WS05 y WS23. :doc:`/engineering/reach` cubre nueve transiciones
  M-05. :doc:`/quality/experiments/lab` reproduce R-03 y comprueba el cierre de
  25 conexiones. Pendientes reinicio ambiguo y resistencia prolongada.
* T20 · WS19. :doc:`/requirements/audio-selection` comprueba selección bilingüe
  mediante tonos. Sigue abierta la equivalencia con grupos HLS separados.
* T21 · WS20–22. 9e5ee05 conserva la procedencia y dc44760 incorpora
  correcciones. 90df2de implementa la construcción. 977f4da sustituye
  el título v47 y es la entrada de :doc:`/engineering/build`. Las cuatro
  revisiones se comprobaron en origin/work. Conservar originales.
* T22 · WS23–24. Dos perfiles en N4. Recuperar con build/recover.sh.
  Pendientes N5 en Windows, comprobación de grupos de audio y seguimiento
  de tuberías. No iniciar N6 ni N7 sin decisión de dirección.

XPR-EXEC-03 · Recuperación y comportamiento
--------------------------------------------

* T23 · :doc:`/project-management/recovery-detail` conserva 527 pares de ruta y objeto.
  Base 497e95b. Queda sin acreditar una captura temporal HLS.
* T24 · :doc:`/architecture/groups` contrasta 4 y 6 pistas en FFmpeg.
  Conservar seis y validar selección antes de cambiar el empaquetado.
* T25 · :doc:`/architecture/pipes` identifica la tubería de CoreCLR.
  Corregido el sondeo de codificadores que dejaba tres procesos.
* T26 · :doc:`/requirements/installer-contracts` corrige dos salidas HTTP.
  39 de 39 casos controlados. Pendientes transporte y formularios Windows.
* T27 · :doc:`/engineering/decompilation-detail` acredita 76 y 88 representaciones
  vinculadas por token. Verificar las dos actividades desde otro clon.
  La equivalencia de los cierres permanece abierta.
* T28 · Nueve actividades en .agents/workspace. Repetir el verificador
  con el último SHA publicado antes de cada integración. No transferir
  extracciones privadas al repositorio.
* T29 · 1d46b10 y 1381215. Los perfiles corregidos y los ensayos de
  aislamiento se recuperaron desde GitHub. Mantener N5 parcial hasta
  completar los controles integrados de :doc:`/engineering/build`.
* T30 · Se regeneraron las dos vistas privadas desde un clon de 627d4b1.
  Coincidieron los informes por token. :doc:`/engineering/reach` registra
  46 ventanas por perfil y la disposición individual de 29 rutinas.
  :doc:`/engineering/toolchain` registra una instalación npm independiente.

Criterios de XPR-EXEC-03
-------------------------

Coordinación y seis frentes paralelos. La base fue 497e95b en ambas
ramas. Los archivos de evidencia abreviados corresponden a
research/runs/exec03. La primera comprobación remota de 627d4b1 registró
38 aprobaciones y una diferencia histórica esperada en outcomes.json.
La comparación devuelve 1 y no se cuenta como aprobada.

.. csv-table::
   :header: ID, Estado, Evidencia y resultado, Continuidad
   :widths: 9, 16, 43, 32

   CC01, Verificado, 497e95b y 47 revisiones previas, Coordinación revisa ramas
   CC02, Verificado, workspace.log con nueve actividades, Conservar identidades
   CC03, Verificado, .agents/context/common.md, Mantener autoridades RST
   CC04, Verificado, roles y assignment.md por actividad, Renovar al reasignar
   CC05, Verificado, findings y Skill de preservación, Registrar cada hito
   CC06, Verificado, manifest.json por actividad, Verificar contra ancestro
   CC07, Verificado, recovery.tsv con 527 identidades, Recuperación por blob
   CC08, Parcial, 2296 huellas en 21 registros, Recuperación investiga captura HLS
   CC09, Verificado, Los cuatro originales coinciden con la base, Custodia sin redistribución
   CC10, Verificado, ILSpy 9.1 con control de cierre y recurso, Revisar CS1701 en otro runtime
   CC11, Verificado, Puente de 38871 bytes C#, Custodia local
   CC12, Verificado, Instalador de 35631 bytes C#, Custodia local
   CC13, Verificado, Dos manifiestos con custodia y huellas, No publicar extracciones
   CC14, Verificado, Comparación privada y regeneración desde GitHub, Depende de conservar entradas
   CC15, Verificado, Dos matrices con 164 tokens enlazados, Revisar semántica por caso
   CC16, Parcial, context.log y consulta por método, Analizar transformaciones de cierres
   CC17, Verificado, Matriz A/B/C y candidatos diferenciados, Conservar 977f4da y 1d46b10
   CC18, Parcial, Selección y errores contrastados, Conciliación revisa equivalencia
   CC19, Parcial, Contratos HTTP y multimedia ejecutados, Integración de formularios
   CC20, Verificado, groups.log con seis tonos y cancelación, Audio valida selector
   CC21, Verificado, installer.log de cuatro fallos a cero, Instalador valida Windows
   CC22, Verificado, pipes.log con 538 cierres entre controles, Red mide transporte Windows
   CC23, Verificado, Mismo sitio de CoreCLR con GC forzado, Recursos repite en Windows
   CC24, Verificado, channel.log con 46 ventanas por perfil, Multimedia distingue reinicio
   CC25, Verificado, dispatch.tsv con 29 disposiciones, No eliminar por ausencia léxica
   CC26, Verificado, Regresiones conservadas en outcomes.json, QA repite al cambiar fuentes
   CC27, Verificado, .agents/tools/workspace.py y workspace.log, Verificar custodia por separado
   CC28, Verificado, Pérdida simulada de actividad detectada, Comparar ancestro publicado
   CC29, Verificado, Once pruebas de .agents/tools/tests/test_workspace.py, Revisar además contenidos
   CC30, Verificado, isolation.log y lista explícita de entradas, Repetir al cambiar empaquetado
   CC31, Verificado, Clones de 1381215 y 627d4b1, GitHub excluye los privados
   CC32, Verificado, optimized.json y diagnostic.json, N4 sólo en Linux ensayado
   CC33, Verificado, Pruebas de hijos y respuestas HTTP, Ampliar carga concurrente
   CC34, Parcial, N5 por componentes en canal puente e instalador, Windows y selección pendientes
   CC35, Verificado, Sphinx estricto y diagrama de decompilación, Regenerar al cambiar custodia
   CC36, Verificado, T23 a T30, Coordinación conserva frontera
   CC37, Verificado, Lecciones de recursos y recuperación, Aplicar controles diferenciales
   CC38, Verificado, bf0680b 1d46b10 1381215 y 627d4b1 en GitHub, Revisar punta tras integrar

XPR-EXEC-04 · Reconstrucción semántica
----------------------------------------

* T31 · CC16 y CC18. :doc:`/engineering/rebuild` comprueba que las dos
  vistas completas compilan sin editar. El análisis se limita a los
  artefactos privados. Contrastar la semántica antes de atribuir una
  divergencia al compilador.
* T32 · CC08. :doc:`/analysis/epochs-detail` reproduce los 10901 bytes de
  la captura por dos arneses. No se identifica de forma única la
  invocación original. Los siete eventos retirados ya no causan acciones.
* T33 · CC19. :doc:`/architecture/session-race` distingue propiedad durante
  lectura y al detener. :doc:`/architecture/selector` conserva pistas
  seleccionables. :doc:`/architecture/installer-flow` separa la selección
  vigente de la respuesta anterior. Pendientes la UI nativa y el
  descubrimiento de pistas en hardware.
* T34 · CC16. Los 77 miembros generados tienen una disposición y una
  relación con el documento completo en :doc:`/architecture/bridge-flow`
  y :doc:`/architecture/installer-flow`. Pendiente equivalencia funcional
  de varios cierres. CC18 permanece parcial con 115 de 164 métodos en
  L5 o L6 y 49 en L4. Consultar :doc:`/engineering/decompilation-detail`.
* T35 · CC34. La máquina disponible es Linux. No se identificó una VM
  Windows nativa autorizada. :doc:`/engineering/build` registra el nuevo
  N4 de 8d59c27 y los límites de N5. En un clon limpio de esa revisión
  pasaron 45 controles de 46. compare devolvió 1 por las diferencias
  históricas previstas. Evidencia en research/runs/exec04/outcomes.json.
  Mantener pendientes CC19 y CC34 hasta ensayar las fronteras nativas.
* T36 · En un clon de 5d3133d se recuperaron independientemente ambos
  perfiles de 8d59c27. Por perfil se verificaron 46 ventanas y 39 casos
  del instalador. R-06 prolongado produjo 577 cierres en 72 sustituciones.
  R-07 sigue dependiendo de que el cliente disponga de SID. Una parada
  sin identificador conserva el alcance global.

Integración XPR-EXEC-05
--------------------------

* T37 · :doc:`/architecture/upstream` y :doc:`/engineering/external-reconciliation`.
  Conciliadas 19 rutas de D conservando los cuatro históricos.
  Publicación OTA simulada en cuatro escenarios.
* T38 · CC16 y CC18. :doc:`/architecture/desktop-delta` actualiza T34
  para B. Quedan 130 L5 y 34 L6. Los 49 pendientes se conciliaron.
  Continuar con contratos de interfaz y temporización reales.
* T39 · CC08 y CC19. :doc:`/architecture/player-integration`,
  :doc:`/architecture/ts-proxy` y :doc:`/architecture/duration`. Ensayos
  sintéticos aprobados. Pendientes identidad de reinicio HLS, parada
  anterior al SID, escucha y liberación de recursos en Roku.
* T40 · CC34. :doc:`/engineering/toolchain` y :doc:`/engineering/build`.
  Aprovisionamiento limpio, repetición, dos perfiles N4 y recuperación
  desde GitHub verificados. N5 sigue abierto. Actualizar el entorno
  publicado desde el borrador revisado y repetir en una máquina nueva.

XPR-COORD-01 · Integración provisional coord-0003
--------------------------------------------------

* Base histórica inmutable: ``xpr-base-0001`` (1c03939).
* Incrementos recuperados: W01 inc-0001 e inc-0002; W02 inc-0001.
* Merge de los Workers: ``e262c2d16dbb6a488068432383bffea800556ed3``.
  Las revisiones activas se identifican en el expediente de coordinación.
* X01: requisitos semánticos adjudicados; binding de protocolo y pruebas
  combinadas de cliente y servidor pendientes. X02: aprovisionamiento
  bloqueado; informe W03 localizado, Delta no recibido.
* N5 integral no acreditado; no se modifica el estado canónico.
* Véase :doc:`/project-management/registers/lessons-learned/xpr-ll-0001-continuous-integration-and-qualification`.

XPR-COORD-01 · Integración provisional coord-0004
--------------------------------------------------

* Se incorporaron W02 inc-0002 y W01 inc-0003 con su genealogía
  original. Ninguno modifica código productivo.
* X01: binding candidato único XPR-X01-0001 1.1.0 adjudicado para
  cualificación dirigida. F01--F04 corresponden a modelos Python;
  la prueba productiva y la conformidad de los Workers siguen abiertas.
* El arnés C# debe distinguir pérdida HTTP de cancelación autorizada.
  El lote prioritario Desktop es D01=8, D02=8, D03=11. Conservados
  130 L5 y 34 L6, sin promociones.
* X02: informe y procedimiento offline de W03 recuperados; Delta y
  distribuciones reales no recibidos. No se acredita ejecución nativa.
* Referencia provisional ``xpr-integrated-0002``; identidades y Quality
  Gates en el expediente de coordinación. Sin promoción canónica.

XPR-COORD-01 · Integración provisional coord-0005
--------------------------------------------------

* W03 inc-0001 e inc-0002 recuperados e integrados con genealogía original;
  45 rutas sin superposición con la revisión integrada anterior.
* X02-F01: lotes independientes, población global preservada; nueve
  pruebas de recepción por lote satisfactorias.
* X02-F02: entradas offline explícitas incorporadas como candidatas;
  instalación de originales y regresiones funcionales pendientes.
* X02-F03: versiones de anfitrión históricas adjudicadas; distribución,
  licencias, ABI y dependencias efectivas pendientes de cualificación.
* Referencia provisional ``xpr-integrated-0003``. X01 y X02 permanecen
  abiertos; no hay promoción de métodos ni de checkpoint canónico.

XPR-COORD-01 · Integración provisional coord-0006
--------------------------------------------------

* W01 inc-0004 y W02 inc-0003 recibidos e integrados preservando
  su genealogía; 27 altas y ningún cambio productivo.
* X01: conformidad semántica W01 registrada; la respuesta W02 previa
  a la adjudicación requiere confirmación de representación. ADD-0001
  documenta C01--C07; F01--F04 y S01--S20 se conservan.
* X03: configuración, enrollment y transporte protegido son una
  subdependencia P0 de X01; las rutas compartidas quedan reservadas.
* Siete pruebas del clasificador y cuatro del generador se reprodujeron;
  ambos ejecutores devolvieron 77 por ausencia de herramientas. No hay
  RED funcional ni nueva cualificación de BrightScript o C#.
* X02: se mantienen los lotes de coord-0005; instalación y utilización
  efectiva pendientes. Se conservan 130 L5 y 34 L6, sin promociones.
* Referencia provisional ``xpr-integrated-0004``. No hay promoción
  canónica; se mantienen R01--R05, D01--D05 y Q01--Q03.

XPR-COORD-01 · Conciliación documental coord-0007 a coord-0014
----------------------------------------------------------------

* coord-0007/0009: custodia y autorización anfitriona X02 reforzadas;
  33 pruebas de custodia registradas. Instalación real pendiente.
* coord-0008/0010/0011: confirmaciones bilaterales C02/C03; C06
  condicionada a ejecución efectiva. 13 casos léxicos adicionales,
  13 programas CurPos y L01--L07 preparados, sin ejecución productiva.
* coord-0012: W03 inc-0004/0005, 34 originales recuperados en custodia
  privada reportada; 21 contratos de candidatos, AP01--AP05 abiertos.
  Perfiles históricos y operativos separados; 190 restricciones Node
  satisfechas para candidato Node 22/npm 10; patches no activados.
* coord-0013: W02 inc-0006/0007, 25 altas, nueve pruebas independientes
  y dos inspecciones ZIP reproducidas; 14/27 métodos prioritarios con
  casos preparados, 13 brechas. 130 L5 y 34 L6 sin promoción. Dos
  fuentes .NET auxiliares en Library; no SDK instalado ni C# ejecutado.
* coord-0014: :doc:`/engineering/build-engineering` y
  :doc:`/engineering/build-dependencies-detail` establecen tareas BLD01--BLD07.
  Cinco nuevas referencias recibidas, sin ejecución. El workspace
  build-engineering registra XPR-BLD-F01; verificador global falla
  por un registro histórico de build/node-tools.sh. La recuperación
  exacta se localizó en 5650277f, distinta de la revisión declarada, donde la ruta no existe.
  No se cambia el manifiesto anterior. Debe corregirse el verificador
  con TDD y conservar ambas identidades. Véase
  .agents/workspace/build-engineering/runs/coord-0014/documentation-audit.json.

Referencia de entrada: xpr-integrated-0011 (813c6d8b), 784 rutas.
Referencia de salida: xpr-integrated-0012 (coord-0014), identidad en el
expediente verificable. W01 inc-0006, W02 inc-0007, W03 inc-0005 son los
últimos padres recibidos formalmente; no sustituir entregas posteriores.
X01--X03 abiertas; N5 integral no acreditado, sin promoción canónica.

Continuidad BLD01/BLD04 · Worker-01 inc-0009
--------------------------------------------

Dos ZIP históricos reconstruidos byte a byte dos veces con metadatos
originales y blobs históricos; dos empaquetados por revisión local e
integrada, sin ejecución de bsc/brs. El recurso CLR candidato y la
compilación siguen pendientes. R01--R05 abiertas. Véase
:doc:`/engineering/reach`.

Recepción formal coord-0015
---------------------------

Worker-01 inc-0007, inc-0008 e inc-0009 recibidos; 50 altas y una
modificación. Se reproducen los ocho empaquetados y siete contratos
de recepción. BLD01/BLD04: dos ZIP históricos iguales byte a byte con
metadatos originales; falta perfil declarativo autónomo. No equiparar
la búsqueda de bytes del recurso con la tabla CLR. Los experimentos
HLS de inc-0007/0008 se preservan, no se repitieron. Los manifiestos
HLS iguales a secuencia 92 pueden corresponder a segmentos distintos;
los resultados de FFmpeg/HTTP no acreditan comportamiento Roku.
BLD03/BLD05: PE pendientes. BLD07: discrepancia histórica abierta.
Últimos padres recibidos: W01 inc-0009, W02 inc-0007, W03 inc-0005.
Los padres locales posteriores publicados deben preservarse.

Recepción formal coord-0016
---------------------------

W02 inc-0008/0009/0010: 40 altas, dos modificaciones documentales
sucesivas, 42 postimágenes y 18 checksums. Se reproducen cuatro
pruebas independientes, cuatro estáticas y cinco CLR, con informe
de recurso idéntico. 19/27 métodos prioritarios preparados, ocho
brechas; 130 L5 y 34 L6 sin promoción. Se concilia ART-001 con
ART-004 y la entrada experimental del Installer. XPR-BLD-RESOURCE-0001
exige verificar PE emitido y ausencia del recurso en Bridge.
Candidatos MSBuild preparados, no compilados. BLD07 continúa abierto.
Últimos padres recibidos: W01 inc-0009, W02 inc-0010, W03 inc-0005;
preservar entregas posteriores. X01--X03 abiertas.

Recepción formal coord-0017
---------------------------

W01 inc-0010: 20 altas, una modificación, 21 postimágenes. Dos ZIP
históricos reconstruidos autónomamente, cuatro salidas idénticas.
12 pruebas nuevas, siete anteriores y cuatro controles negativos
reproducidos; dos programas dirigidos regenerados, no ejecutados.
Se admite el contrato candidato histórico y se requiere admisión
independiente de perfil y salida. BLD07 abierto, PE pendientes.
Últimos padres recibidos: W01 inc-0010, W02 inc-0010, W03 inc-0005.
Preservar entregas posteriores. X01 deshabilitada, X02/X03 abiertas.

Recepción formal coord-0018
---------------------------

W03 inc-0006, inc-0007 e inc-0008 recibidos; 74 altas y 18 checksums.
Candidato unificado: 24 rutas verificadas, 56/57 pruebas en la revisión
vigente tras registro de 11 productos en clon experimental. Se rechaza
activación integral hasta conciliar BLD07 y las autoridades W01/W02.
Dos ZIP reproducidos, sin instalación ni compilación PE. W01 inc-0010,
W02 inc-0010, W03 inc-0008 son los últimos padres recibidos.
X01 deshabilitada, X02 P0 y X03 abiertas.

Recepción formal coord-0019
---------------------------

W02 inc-0011 recibido; 12 altas, una modificación y 13 postimágenes.
Diez contratos PE32 y regeneración de NativeListenerProbe verificados.
24/27 métodos prioritarios preparados, tres brechas; 130 L5 y 34 L6.
XPR-BLD-CLR-F02 requiere controlar los límites del stream #~ antes de
aceptar ausencia de recursos. BLD07 sigue abierto; no se activa el
candidato compartido de W03. No hay nuevos PE ni ejecución C#.
Últimos padres recibidos: W01 inc-0010, W02 inc-0011, W03 inc-0008.
X01 deshabilitada, X02 P0 y X03 abierta.

Admisión histórica candidata W01 inc-0011
-----------------------------------------

BLD04: 13 contratos, 19 regresiones, dos admisiones y cuatro controles
negativos; target independiente propuesto. Identidad experimental
medida por revisión 74992ee0, pendiente de autorización y PE. R05:
remultiplexado invierte ordinales con los PID y el idioma preservados;
SceneGraph pendiente. X01 deshabilitada, X02/X03 abiertas; no N4/N5.

Recepción formal coord-0020
---------------------------

W01 inc-0011 recibido; 23 altas y una modificación. 13 contratos
de admisión, 19 regresiones y 22 pruebas de gobernanza reproducidos.
Target histórico independiente activado provisionalmente y verificado;
recurso experimental autorizado sólo para revisión/perfil comprobados.
Remultiplexados R05 reproducidos; BrightScript y PE pendientes.
Últimos padres recibidos: W01 inc-0011, W02 inc-0011, W03 inc-0008.
BLD07 abierto, X01 deshabilitada, X02 P0 y X03 abierta.

Recepción formal coord-0021
---------------------------

W03 inc-0009 recibido; 59 altas, seis checksums y 28 postimágenes
propuestas verificadas. Candidato modular reproducido sobre coord-0018.
BLD07 conciliada independientemente de X02; se preservan las autoridades
históricas y se verifica la política de evolución explícita. BLD04
histórico ya activo (W01); fachada adicional pendiente de conciliación.
AP01--AP05 y BLD03/05 no activadas. W03 inc-0009 es el último padre
recibido. X01 deshabilitada, X02 P0, X03 abierta.

Continuidad funcional candidata W01 inc-0012
--------------------------------------------

R05: derivado de pista única y tres PMT inspeccionadas con CRC válido.
Se identifican fronteras de ordinal, ID nativo, PID, nodo y generación.
15 casos preparados en dos programas reales, no ejecutados.
Se conservan target histórico y recurso experimental autorizados en
coord-0020; no otra construcción. X02 P0 y X03 abiertas; BLD07 verificada localmente;
X01 deshabilitada. Recepción formal en coord-0022.

Recepción formal coord-0022
---------------------------

W01 inc-0012: 18 altas, una modificación, 19 postimágenes. R03/R05:
15 casos preparados; 8 controles, 6 candidatos, A09 observación.
R05 no acredita transición nativa ni alcanzabilidad UI. W02 inc-0012:
21 altas, una modificación, 22 postimágenes. F02 rechazado por v2;
12/12 nuevos y 10/10 regresiones, ambos con Python -O; 2/2 preparación.
27/27 métodos prioritarios preparados; 130 L5, 34 L6, cero promociones.
BLD07 se mantiene mediante una nueva autorización de evolución, preservando
los 298 registros previos; no se reabren hallazgos históricos por evolución.
W03 inc-0009 sigue siendo el último padre recibido. X01 deshabilitada,
X02 P0, X03 abierta. No se ejecutó BRS/C# ni se emitieron nuevos PE.

Recepción de insumos npm coord-0023
------------------------------------

Dos archivos fuente recibidos y conservados en Library/Roku. 34 tarballs
originales recuperados y publicados con SHA-512 verificado; 214 de 248
originales npm Linux siguen pendientes. Lotes independientes brs/bsc.
No se modifican locks, no se activa AP01--AP05 ni se acredita ejecución.
Los padres de los Workers y las responsabilidades adjudicadas permanecen.
X01 deshabilitada, X02 P0, X03 abierta.

Aprovisionamiento npm coord-0024
--------------------------------

214 originales recibidos; 248/248 originales Linux en custodia.
Instalación offline privada brs/bsc satisfactoria con locks intactos.
Validación bsc del canal sin diagnósticos. Dos programas brs de audio
terminan; cinco controles A pasan; cuatro observaciones PMT inválidas
por serialización FormatJson. No se declara RED funcional global.
X02 sigue P0 para los demás consumidores; AP01--AP05 pendiente de
integración. X01 deshabilitada; X03 abierta; sin PE ni promoción.

Recepción formal coord-0025
---------------------------

W03 inc-0010 recibido: 59 altas. 55 contratos reproducidos sobre su
referencia; 11 contratos de fachada ZIP y 7 de fachada PE conciliada
sobre la revisión actual. Se incorpora BLD04 y la fachada de staging
y comprobación PE32 v2, sin compilar. F02 no se reabre. AP01--AP05
continúa candidata, npm 248/248 y ejecución privada previa acreditada.
Inventario de avisos npm: 248 declaraciones, ocho sin archivo de aviso
identificado por nombre; no constituye adjudicación jurídica.
W01/W02 inc-0012; W03 inc-0010. X01 deshabilitada, X02 P0, X03 abierta.


Worker-01 · BUILD-0024-01 (recepción verificada)
------------------------------------------------

Aprovisionamiento privado 248 originales, bsc/brs ejecutados. R01 contratos
HLS y epochs satisfechos; R02 cuatro discrepancias candidato X01, guarda
SID comprobada; R03/R05 ocho controles y seis discrepancias aisladas,
A09 observación. R04 corrección de ETag contradictorios con TDD;
continuidad PTS y HTTP nativo pendientes. CurPos seis resultados y siete
incompatibilidades brs. L01--L07 sin precondiciones. BLD07 verificada en
coord-0024, X01 deshabilitada, X02 P0 (otros lotes/AP), X03 abierta.
No N4/N5 ni promoción canónica.

Recepción formal coord-0027
---------------------------

W03 inc-0011: 89 altas auténticas. Se reproducen 71 contratos originales,
73 tras conciliar aislamiento del entorno Node. Dos instalaciones
privadas con 248 originales y árboles exactos; bsc valida el canal.
Se integra provisionalmente el mecanismo AP; no se emiten permisos
reales de activación. Seis avisos exactos y procedencia/autorización de
anfitrión pendientes. F02 y fachadas BLD04/BLD03 conservadas, cuatro PE
pendientes. W01 inc-0013, W02 inc-0012, W03 inc-0011. X01 deshabilitada,
X02 P0, X03 abierta, W03-C5-04 abierta. Sin N4 integral, N5 ni promoción.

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

Cualificación funcional BUILD-0026-01 (inc-0014)
------------------------------------------------

R03/R05: las rutinas reales con dobles delimitados discriminan la
transición del inventario PMT en una tarea y el cambio de significado
del cursor antes de OK. RED 3/14, GREEN y REFACTOR 14/14. El reporte
actualizado se consume en el reproductor; la confirmación de audio
requiere una nueva acción si cambian las opciones o el contexto.
No se modifica la política de selección del proxy. Se conservan los
controles históricos, la PMT fragmentada y la validación bsc.
R04: 11 observaciones con dobles de cabecera, rango y cancelación;
contradicción de cabeceras en el mismo mapa pendiente de adjudicación.
R02: cinco observaciones startSec, ninguna negativa; búsqueda previa
positiva puede conservarse. No se acredita HTTP ni SceneGraph nativo.
Véase ``.agents/workspace/playback-lifecycle/runs/playback-contracts-inc-0014/qualification.rst`` y
``qualification-results.json`` del mismo directorio. X01 deshabilitada,
X02 P0 restante, X03 abierta; no N4 integral, N5 ni promoción canónica.

Adjudicación de Coordinación 0029
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Se reproducen RED 3/14 y REFACTOR 14/14, las observaciones del
consumidor de inventario, once cabeceras y cinco valores startSec.
Se aceptan provisionalmente ambas correcciones dentro del alcance de
los dobles delimitados; bsc valida sin diagnósticos. La primera PMT
con una pista (PID 263) no publica inventario: T06 queda como
frontera de alcance junto con F01 (opciones de metadatos sin inventario).
H04 requiere rechazo de valores ETag explícitamente contradictorios
en la misma respuesta, sin inferir detección de claves colapsadas H11.
El selector mixto existente pasó con Roslyn/CoreCLR, FFmpeg y brs:
referencia histórica con tres diferencias; versión actual sin ellas.
No se acredita Roku nativo, HTTP nativo, Windows Forms ni N4/N5.
Consultar ``.agents/workspace/playback-lifecycle/runs/coord-0029/disposition.json``.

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


Continuidad directa desde el 24 de diciembre de 2026
-----------------------------------------------------

:doc:`planning/coordination-continuity` sustituye la modalidad de
despachos a Workers. La instantánea integrada XPR-COORD-SNAPSHOT-0001
preserva el árbol local coord-0036, su historia, sus evidencias y las
obligaciones pendientes para ejecución directa por XPR-COORD-01. No
constituye promoción institucional ni cierre funcional.

Seguimiento operativo del 29 de diciembre de 2026
------------------------------------------------

La integración de PR29 queda fijada en ``bb6163d``; los resultados de
CI y del publicador se consultan en :doc:`/engineering/ci-cd`. El estado
de la condición de activación y los riesgos residuales están en
:ref:`xpr-dec-0002` y :ref:`xpr-rsk-0002`. No equiparar verify PASS
con publicación, calificación física ni aceptación. Prioridad P0:
video/audio nativo y las revisiones documentales reservadas en
:doc:`registers/actions/index`. Las cifras y cohortes anteriores
se conservan como antecedentes.
