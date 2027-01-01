.. _xpr-project-management-agent-coordination:

=======================
Coordinación de agentes
=======================

:Estado: Coordinación con roles activos y expedientes históricos separados.
:Base histórica de organización: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Dirección conserva las decisiones reservadas. Coordinación asigna frentes
independientes conforme a las responsabilidades de ``.agents/roles/README.md``
y concilia las evidencias. Véase :doc:`/project-management/planning/coordination-continuity`.

Los siguientes Assignments son históricos; no identifican agentes o
despachos vigentes.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Worker
     - Responsabilidad
     - Última incorporación candidata
   * - W01
     - R01–R05 Roku Engineering
     - inc-0016
   * - W02
     - D01–D05 Desktop Engineering
     - inc-0014; inc-0015 en custodia privada
   * - W03
     - Q01–Q03 Build and Quality Engineering
     - inc-0013; parche aislado no activado

LE-01, LE-02 y LE-03 exigen continuar tareas independientes y preservar avances. La publicación y promoción conservan sus controles. Véase :doc:`/project-management/registers/lessons-learned/xpr-ll-0001-continuous-integration-and-qualification`.

Fuentes PlantUML pendientes de render: ``diagrams/continuous-execution.puml``.

Las actividades no despachadas, dependencias y correspondencias de rutas
de los Assignments históricos se conservan en :doc:`worker-activity-control`.
El backlog vigente se mantiene en
`modular-refinement.json <planning/backlog/modular-refinement.json>`_;
consulta :doc:`execution-register` para los despachos y resultados por corte.
Las reservas de archivos se registran conforme al contrato de asignación
vigente de ``.agents/roles/README.md`` y :doc:`governance`.

Despacho concurrente posterior a LAB-0063
-----------------------------------------

La coordinación utiliza los perfiles de ``.agents/roles/`` y el backlog
existente. El corte de LAB-0063 no se modifica: las tareas siguientes
parten de su OID y usan árboles de trabajo separados. Registrar propietario
de archivo, criterio, dependencia, evidencia y revisor antes de integrar.

* Catalog/Search: SearchCatalog y contratos de pantalla; demostrar
  entrada, consulta parcial y acentos, respuesta y ficha con aislamiento.
* Media: navegación automática/manual de episodios; cubrir temporada aún
  no cargada, cancelación y fin sin sesiones duplicadas.
* Audio/Subtitle: selección y persistencia de pistas; verificar tipos
  efectivos del índice y rechazo de propietarios obsoletos.
* Architecture/SceneGraph: continuidad ficha–reproductor–ficha; preservar
  sesión cuando corresponda y retirar la sesión al cambiar contexto.
* Portal/Security: cambio de proveedor y recuperación técnica sin mezclar
  datos ni convertir una sesión temporal en identidad persistente.
* Quality: revisar cambios de los frentes en un corte integrado distinto;
  separar pruebas locales, CI hospedada y cualificación física.
* Build/DevOps: mantener Git Gate, reproducibilidad y controles de
  publicación. No cambiar referencias protegidas ni publicar sin el carril
  autorizado. Documentación actualiza los enlaces y evidencias existentes.

El siguiente despacho se determina por riesgo y dependencia, no por el
número de pruebas o laboratorios. Véase :doc:`governance` para los estados
y la política de aceptación.
