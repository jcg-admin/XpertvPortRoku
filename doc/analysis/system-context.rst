.. _xpr-analysis-system-context:

====================
Contexto del sistema
====================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Perspectiva del problema: el usuario solicita contenidos y reproducción; los servicios externos proveen datos y medios. El operador prepara el canal y el puente opcional. No se describen llamadas internas en este modelo.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Frontera
     - Intercambio observable
     - Fuente
   * - Usuario / canal
     - Selección, navegación, reproducción y cancelación
     - :doc:`/architecture/flows-detail`
   * - Canal / portal
     - Sesión y catálogo
     - :doc:`/architecture/network`
   * - Canal / origen
     - Listas, medios y resultados de transporte
     - :doc:`/architecture/media`
   * - Canal / puente opcional
     - Solicitud de reproducción y entrega HLS
     - :doc:`/architecture/upstream`
   * - Operador / instalación
     - Selección de paquete y destino
     - :doc:`/requirements/installer-contracts`

No se acredita un túnel genérico ni acceso a servicios reales. La vista de componentes existente se conserva en :doc:`/project-management/succession/baseline`.

Fuente PlantUML candidata: ``diagrams/system-context.puml``. Render pendiente; no se declara SVG generado.
