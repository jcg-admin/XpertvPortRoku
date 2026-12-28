Poblaciones observadas y criterio de selección
==============================================

Los indicadores vigentes derivan de
``quality/execution-populations.json`` y sus bitácoras Git congeladas.
La corrida Desktop de 78 casos y la corrida Roku de 362 aserciones
son referencias vigentes independientes. La reproducción cruzada de
99 aserciones reutiliza oráculos con bytes Desktop. Su productor reejecuta 79 casos. Ambas poblaciones quedan completas
en Test Cases, marcadas como no aditivas. El histórico 70 PASS/1 FAIL
Desktop y 352 PASS Roku conserva su perfil y no alimenta el total
vigente. Compilar net48 no es ejecutar y no se mezcla con .NET 8.

Cada caso se identifica por campaña, suite y línea de su evidencia
original. La población ordenada, los veredictos y el control de
ejecución se contrastan contra los bytes de Git. Para una nueva
referencia vigente adjudicar explícitamente el reemplazo; no acumularlo
con repeticiones de la misma frontera. Los vínculos individuales
requieren un oráculo literal y un localizador documental. Las aristas
APPLIES_TO identifican obligación, PBI o tarea; VERIFIES se limita al
requisito y al subcriterio comprobado. Ninguna de estas relaciones
concede aceptación ni cualificación física.

DOC-POSTIMAGE tiene un control de linaje específico comprobable. La
regla global que compara HEAD con la postimagen congelada pertenece
a otro control y permanece sin cambios. Los perfiles contractuales
se identifican en el recibo local, no como admisión de BLD07 ni cierre
de X02.

Windows 27 de diciembre: preparación y ejecución portable
----------------------------------------------------------

Custodia de ambos expedientes: ``/Roku/evidence/windows-20261227-44b92712/``.
No se incorporan archivos de los expedientes al repositorio.

* **Stage 1**: ``xpr-windows-20261227-122841-evidence-20261227T123210.7z``,
  SHA-256 ``14fa96ac04ac60903b76dcbb9b4ce2c30d4b883fb7f229424d7c0e5023692a61``.
  Revisión ``44b92712e15d2cbd04c6ecc43d76f1251d21db7d``. Release net48
  533509 acredita presencia, no ejecución. Node v24.14.1 y npm 11.11.0;
  FFmpeg y ffprobe no disponibles (127). Se conservan los dos intentos
  del plan Roku, códigos 1 y 0. Disposición, estructura y plan Desktop
  terminaron con código 0; no ejecutaron el producto.
* **Stage 2**: ``evidence-stage2-20261227-123715.7z``,
  SHA-256 ``1db30cb25cf518908a530930aaacc506fe2526e2259c0ef997752b7734962262``.
  Cinco suites con código 0: HTTP (1) y ping (1) en loopback real;
  Late Segment (19) con propiedad y archivos controlados y dobles de
  proceso; Deadline (7) con reloj sintético; Producer (3) sobre opciones
  y diagnóstico, sin ejecutar FFmpeg. Configuraciones net8.0 v8.0.34.
  Se aceptan 31 controles sólo como ejecución portátil en Windows.

Stage 2 no incluye una bitácora de revisión. La atribución a la sesión
de Dirección se corrobora sólo para el archivo Bridge en tres logs:
SHA-256 ``5e0ac8d112d76520612eae9736cae730e57922115bc3f35673b2a016ad913dfe``,
igual al convertir de LF a CRLF los bytes canónicos con SHA-256
``48d8ff30b57b1f4efa74d1d78d8c1904b0aa67e56002210ebd2e282c42564357``.
No es identidad del árbol completo.

Este expediente no se suma a Windows 0007 ni modifica los totales del
Dashboard. No acredita Bridge completo, ejecución net48, FFmpeg real,
WinForms en Windows ni Roku físico.

Windows x64: medios sintéticos en 7b58ca63
----------------------------------------

Recibo: ``quality/windows-roku-media.json``. Dirección entregó el ZIP
de la revisión ``7b58ca63303d3269d218d1db26f7876a247f827b``; se
cotejaron los bytes y las 24 entradas. Los siete procesos registrados
terminaron con código cero y stderr vacío. Se reprodujo la huella de
las 122 entradas, el perfil y los dos locks en una copia Git con
conversión de fin de línea. Los conteos de restauración offline de npm
fueron observados por Dirección en consola y no se incluyen en el ZIP.

La compilación de fuentes y los cuatro casos con FFmpeg/FFprobe fueron
verificados como evidencia de Windows x64. Las 55 solicitudes incluyen
siete respuestas 404 esperadas en controles de falla; no son 55 casos
ni se suman a las cohortes Desktop. Las salidas no acreditan el
decodificador ni los eventos de un Roku, la ejecución productiva, el
despliegue o una revisión posterior.

Windows x64: repetición integral incompleta en 7b58ca63
-----------------------------------------------------

Dirección informó siete de once suites con 182 de 362 aserciones
``PASS`` y salida global 1 con Node 22.16.0, brs 0.45.0 y
BSC 0.73.9. Las 180 restantes no emitieron aserciones:
``playback_transitions`` (31), ``session_ownership`` (46),
``session_delivery`` (64) y ``audio_ownership`` (39).
El diagnóstico espera las bitácoras originales. No hay adjudicación de
fallas funcionales, ni cambio de totales de campañas, ni ampliación de
la cualificación multimedia de cuatro formatos registrada arriba.

Las cuatro suites sin resultados preparan un árbol local del reproductor
y comparten ``player_host.brs``, ``player_events.brs`` y la carga
de ``active_cases.brs``. ``session_delivery`` también requiere una
línea ``SESSION_RESULTS`` del control ``bridge_transport``.
Para cotejar el incidente conserva salida global, códigos, bitácoras por
suite y las huellas del arnés. Un código cero sin aserciones no acredita
un resultado. Guarda el worktree original sin alterarlo y haz cualquier
reproducción en otra copia del mismo corte.

Dirección reprodujo la frontera usando una aplicación mínima sin código
XuperTV: el nodo incorporado Group funcionó y la instancia XML personalizada
XprDiscoveryProbe no se creó, aunque brs devolvió 0. El XML del reproductor
y los cuatro fixtures preparados eran idénticos a los originales. La misma
excepción de tipo desconocido aparece en las cuatro suites reportadas.
Se conservan las 182 aserciones PASS y 180 NOT_RUN de este corte, sin
adjudicar la falla como una regresión funcional. El diagnóstico queda en
``quality/windows-scenegraph-discovery-reported.json``. Después se confirmó la incompatibilidad en el patrón absoluto construido
por ``path.join()``, y la sonda aislada pasó dos aserciones con la
normalización sobre dependencias privadas. Consulta
``quality/windows-scenegraph-pattern-confirmed.json``. Este RED/GREEN
no ejecutó las cuatro suites ni cambia sus 180 NOT_RUN.

Windows x64: complemento de reinicio SceneGraph en 7b58ca63
----------------------------------------------------------

Se verificó ``quality/windows-roku-replay-complementary.json`` contra
el ZIP recibido: 43 entradas, 16,409 bytes de archivo y CRC válidos.
La primera ejecución permaneció con 182 PASS y 180 NOT_RUN; en la
segunda, la copia experimental de brs recuperó Playback Transitions
31/31, Session Ownership 46/46, Session Delivery 64/64 y Audio Ownership
39/39. El total de 362/362 es cobertura acumulada sin duplicar los
casos, no una ejecución única. Las aserciones coinciden en orden,
etiqueta y resultado con una referencia Linux del corte histórico.

La procedencia Windows del corte es la declarada en el recibo de
Dirección; este ZIP no incluye huellas independientes de cada fuente
productiva. Sí se reconstruyó desde la huella del módulo original la
huella experimental de su única sustitución. El resultado no se
transfiere al adaptador versionado, a la revisión integrada posterior
ni a Roku físico.

Windows: campaña única con adaptador versionado en 92eb592d
----------------------------------------------------------

Dirección adjudicó la campaña de revisión
``92eb592d09440cc8a266228fa9e6197ac5ebc1f8``.
El recibo ``quality/windows-roku-replay-versioned.json`` preserva la
huella del ZIP, 33 entradas CRC válidas y los 11 resultados de suite.
Las 362 aserciones pertenecen a una sola ejecución, con salida global 0,
descubrimiento SceneGraph positivo, Node privado y BSC aprobados.
La huella del procesador original se preservó. El cotejo independiente
de las aserciones ordenadas se hizo con una ejecución Linux del mismo
corte, no con una nueva ejecución de Windows.

Este resultado acepta la portabilidad del arnés en la revisión probada.
No es cobertura de código, ejecución nativa de Bridge ni cualificación
de Roku físico. No se agregan los resultados anteriores de ``7b58ca63``
ni se acredita una revisión sucesora.
