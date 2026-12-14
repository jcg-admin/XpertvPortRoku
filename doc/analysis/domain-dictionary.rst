.. _xpr-analysis-domain-dictionary:

=======================
Diccionario del dominio
=======================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

El significado conceptual se separa del identificador de implementación. Las definiciones son operativas y recuperadas; no agregan políticas.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Concepto
     - Significado y límite
     - Fuente
   * - Sesión
     - Contexto de acceso; distinta de una sesión de reproducción del puente
     - :doc:`/architecture/network`
   * - Contenido
     - Elemento seleccionado para consulta o reproducción
     - :doc:`/analysis/catalog`
   * - Intento de reproducción
     - Realización particular de una solicitud; puede retirarse o sustituirse
     - :doc:`/analysis/epochs-detail`
   * - Inventario observado
     - Conjunto de pistas determinado por una PMT válida; vacío no equivale a desconocido
     - :doc:`/architecture/ts-proxy`
   * - Intención de seek
     - Posición solicitada todavía pendiente de consumo
     - :doc:`/architecture/player-integration`
   * - Paquete
     - Contenedor de canal seleccionado para operación de instalación o actualización
     - :doc:`/requirements/installer-contracts`
   * - Productor
     - Origen de resultados asociado a una realización; su identidad no se reduce al índice de pista
     - :doc:`/architecture/bridge-flow`
