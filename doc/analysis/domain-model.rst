.. _xpr-analysis-domain-model:

=============================
Modelo conceptual del dominio
=============================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Relaciones recuperadas. No se fija cardinalidad exacta cuando la evidencia no la demuestra.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Origen
     - Relación
     - Destino
     - Frontera
   * - Usuario
     - selecciona
     - Contenido
     - Selección observable, no identidad de proveedor
   * - Solicitud de reproducción
     - puede tener
     - Intentos
     - Reintento y fallback no son solicitud nueva necesariamente
   * - Intento
     - posee
     - Resultados de productor
     - Vigencia debe contrastarse; eventos tardíos posibles
   * - Inventario observado
     - describe
     - Pistas
     - PID e índice no son identidad universal
   * - Intención de seek
     - se consume durante
     - Reproducción
     - SK05 deja abierta procedencia del evento
   * - Operación de instalación
     - selecciona
     - Paquete
     - Autoridad y publicación independientes

Fuentes: :doc:`/analysis/domain-dictionary`, :doc:`/analysis/epochs-detail`, :doc:`/architecture/bridge-flow`, :doc:`/requirements/installer-contracts`. El modelo no representa clases C# ni XML.

Fuentes PlantUML pendientes de render: ``diagrams/domain-relations.puml``.
