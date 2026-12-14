.. _xpr-document-transition:

Disposición efectiva del primer lote
===================================

:Estado: candidato local; no autorizado como revisión integrada.

La :doc:`document-disposition` conserva la población original.
Este registro documenta traslados y nuevas representaciones.
Los destinos de las demás filas siguen propuestos.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Origen
     - Destino efectivo
     - Identidad
   * - ``doc/project_manager/lessons-learned/continuous-integration.rst``
     - ``doc/project-management/lessons-learned/continuous-integration.rst``
     - SHA-256 idéntico
   * - ``doc/project_manager/continuity/x01-add0001-confirmation.rst``
     - ``doc/project-management/succession/x01-add0001-confirmation.rst``
     - SHA-256 idéntico
   * - ``doc/project_manager/continuity/x01-roku-confirmation.rst``
     - ``doc/project-management/succession/x01-roku-confirmation.rst``
     - SHA-256 idéntico

La vista principal se reorganizó por responsabilidad. Los archivos de
fuente de los modelos y los diagramas nuevos se identifican en el
registro estructurado del lote. Las figuras históricas conservan su
identidad; los nuevos PlantUML todavía requieren render verificable.
