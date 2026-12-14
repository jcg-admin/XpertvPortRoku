.. _xpr-requirements-failure-conditions:

====================
Condiciones de falla
====================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Una condición observada no equivale a una excepción nativa demostrada.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Condición
     - Resultado esperado o caracterizado
     - Fuente
   * - Respuesta de catálogo inválida
     - No confirmar contador; reintentar página pendiente
     - :doc:`/analysis/catalog`
   * - Evento obsoleto
     - No actuar sobre propietario retirado
     - :doc:`/analysis/epochs-detail`
   * - ETag contradictorio visible
     - Rechazo candidato; no recuperar duplicados colapsados
     - :doc:`/architecture/duration`
   * - Falla de envío
     - No inferir bytes entregados a partir de PMT procesada
     - :doc:`/architecture/ts-proxy`
   * - Autoridad de actualización nula
     - Rechazo antes de acceso a red, candidato
     - :doc:`/architecture/desktop-delta`
   * - Permiso de aprovisionamiento pendiente
     - No instalar ni activar; AP candidato en revisión
     - :doc:`/engineering/operational-profiles`
