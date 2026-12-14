Delimitar cobertura de recuperación HLS
=======================================

:Control: XPR-COORD-W01-ASIS-0001.
:Tarea: XPR-TSK-ASIS-R01-02.
:Perspectiva: AS-IS, baseline ``561b6bd691d7fafb275bccfa312793b8e2d51726``.
:Revisión Worker: ``0de014eb977eca7fcc2247b6db1b49a40754af93``.
:Estado: awaiting_review, sin aceptación institucional.

Hallazgos
---------

HLS-04
~~~~~~

Las historias atraso y reinicio conservadas tienen las mismas salidas hasta
20 s, incluida lectura vacía a 10 s. A 25 s atraso incorpora 92.ts; reinicio
conserva historial. Reemplazar la tarea a 20 s admite 3.ts/4.ts aun en la
rama atrasada.

Límite: Reloj lógico y entradas simuladas; no prueba un umbral físico.

Siguiente control: Usar un control con historias causalmente distintas y
prefijo idéntico; no fijar otro umbral.

HLS-05
~~~~~~

RecoveryWatch y OnRecoveryTransition comprueban propietario y generación.
OnPlayerState retira el watch al observar playing; buffering puede solicitar
vigilancia de 20 s. La recuperación depende de la visibilidad, estado y
elegibilidad; puede reintentar canal antes de buscar otro.

Límite: Los timers históricos y las 15 filas de callbacks no acreditan
ejecución en scheduler ni continuidad física.

Siguiente control: Diseñar caso nativo con orden de entrega, identidad del
Timer y estado Video; registrar resultado del consumidor.

HLS-06
~~~~~~

Las 31 ventanas actuales y nueve escenarios restart acreditan el ensamblador
bajo sus oráculos. No acreditan rotación de claves/mapas de inicialización,
wrap de contador, pausa real, cierre de listener ni identidad de instancia.

Límite: La cobertura no permite declarar recuperación integral ni inventar
casos pasados.

Siguiente control: Proponer pruebas de cada brecha con oráculo de ventana y
continuidad real separados.

Matriz de fronteras
-------------------

.. list-table::
   :header-rows: 1

   * - Dimensión
     - Señal o responsable
     - Interpretación
   * - dos historias con igual prefijo
     - comparar observaciones antes/después de divergencia
     - no concluir identidad por prefijo
   * - reemplazo de origen en reloj lógico
     - separar aceptación local de procedencia
     - control negativo: atraso
   * - evento Timer retirado
     - nodo, generación, estado y orden
     - no inferir scheduler
   * - plataforma real
     - correlacionar reproducción, descarga y cierre
     - dependencia Roku/SceneGraph
   * - claves/mapas y contador extremo
     - fixture sintético y oracle de lista
     - pendiente; sin nueva política

Evidencia recuperable
----------------------

* HLS-W31: ``research/worker01/inc-0013/logs/windows-hls.log``, 31 ventanas correctas.

* HLS-RESTART: ``research/worker01/inc-0013/logs/restart.log``, nueve casos actuales OK.

* HLS-EPOCH: ``research/worker01/inc-0013/logs/epochs.log``, atraso/reinicio, recuperación y 15 callbacks actuales.

Cierre documental
-----------------

Los destinos, preimágenes, localizadores y parches se registran en
``documentation-impact.json``. No se modifican directamente documentos
compartidos. No se repiten las pruebas históricas: se concilian sus
registros y la identidad de las rutinas. Render Sphinx/PlantUML,
adjudicación independiente y cualquier afirmación nativa permanecen
pendientes; se registra trabajo residual.
