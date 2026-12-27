.. _xpr-architecture-target-architecture-and-evolution:

==================================
Evolución arquitectónica candidata
==================================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Esta página conserva diferencias candidatas de las revisiones que
identifica; no es el AS-IS actualizado ni el diseño TO-BE Roku-only.
El diseño futuro queda separado hasta conciliar el baseline en
:doc:`as-is-code-baseline`.

Alcance vigente de distribución
-------------------------------

El ZIP Roku-only es el producto principal. La carga, el reemplazo y la
reversión de un ZIP verificado se prevén manualmente con el instalador
oficial de desarrollo de Roku. Bridge Desktop es opcional y no condiciona
el funcionamiento autónomo. El Installer Desktop y OTA se conservan sólo
como antecedentes y no son obligaciones de entrega. Este alcance no acepta
los candidatos históricos de abajo. Consulta :doc:`/engineering/build`
para las puertas de construcción y cualificación.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Cambio
     - Perspectiva
     - Resultado y límite
   * - T06/T07
     - Candidato W01 inc-0015
     - Primera PMT válida publica cero/una/múltiples pistas; T10 no acredita entrega
   * - H04/H12/H13
     - Candidato W01 inc-0015
     - Rechaza ETag contradictorios visibles; H11 no recupera colapsos
   * - SK/AT/AS
     - Caracterización W01 inc-0016
     - 58 observaciones; no cambia políticas ni interfaces
   * - D04/F04
     - Candidato W02 inc-0014
     - Validación de paquete con autoridad de prueba y control de época legacy
   * - D04 adicional
     - Reportado W02 inc-0015
     - Limpieza de provisional; fuente no recibida
   * - AP/X02
     - Candidato experimental W03 inc-0013
     - Parche de tres fuentes no aplicado; esquema de permisos pendiente

Se conservan las fuentes y pruebas originales. Dirección debe adjudicar cualquier objetivo, integración o promoción. Véase :doc:`/quality/qualification-register`.

Fuentes PlantUML candidatas: ``diagrams/ts-inventory-candidate.puml`` y ``diagrams/legacy-admission-candidate.puml``. Render pendiente; no sustituyen las figuras históricas.

Fuentes PlantUML pendientes de render: ``diagrams/etag-candidate.puml``, ``diagrams/update-admission-candidate.puml``.

La situación de cada corrección debe verificarse contra la revisión
que se documenta; no se extrapola su cualificación al AS-IS actual.
