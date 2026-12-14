.. _xpr-analysis-processes:

==============================
Modelo de procesos recuperados
==============================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Los recorridos siguientes se recuperan del inventario estático original R01–R11, no de observación de usuarios. R01–R11 son identificadores del informe histórico, no nuevas responsabilidades de Worker-01.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Recorrido
     - Entrada y salida observable
     - Referencia
   * - Inicio y sesión (R01–R04)
     - Abrir canal → condiciones de acceso o error
     - :doc:`/architecture/flows-detail`
   * - Navegación y catálogo (R05–R09)
     - Elegir sección → catálogo/ficha o error
     - :doc:`/analysis/catalog`
   * - Preferencias y diagnóstico (R10)
     - Cambiar opciones → estado visible
     - :doc:`/architecture/flows-detail`
   * - Reproducción y retiro (R11)
     - Solicitar medio → reproducir o recuperar/cancelar
     - :doc:`/architecture/media`
   * - Preparación Desktop
     - Elegir paquete y destino → resultado de operación
     - :doc:`/requirements/installer-contracts`

Los flujos de implementación se mantienen en :doc:`/architecture/current-flows-persistence-and-operations`.
