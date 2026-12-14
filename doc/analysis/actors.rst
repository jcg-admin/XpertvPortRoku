.. _xpr-analysis-actors:

=================
Modelo de actores
=================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Actor significa rol externo que interactúa con el sistema; no es sinónimo de tarea, clase o agente de ingeniería.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Actor candidato
     - Objetivo observable
     - Fuente
   * - Usuario Roku
     - Acceder a catálogo, seleccionar, reproducir, cambiar opciones
     - :doc:`/architecture/flows-detail`
   * - Operador Desktop
     - Seleccionar paquete y destino; consultar estado
     - :doc:`/requirements/installer-contracts`
   * - Servicio de datos
     - Responder a solicitudes de sesión y catálogo
     - :doc:`/architecture/network`
   * - Origen multimedia
     - Entregar recursos solicitados
     - :doc:`/architecture/upstream`
   * - Servicio de actualización
     - Proporcionar candidatos de actualización; autoridad productiva no demostrada
     - :doc:`/architecture/ota`

Los roles de ingeniería pertenecen a gestión del proyecto. No se inventan actores comerciales ni permisos de acceso.
