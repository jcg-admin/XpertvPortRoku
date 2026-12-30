.. _xpr-business-business-objectives:

==============================
Objetivos y límites de negocio
==============================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Los objetivos O1–O3 de :doc:`/business/objectives-detail` son objetivos técnicos del proyecto, no una estrategia comercial validada. No se infieren ingresos, mercado, acuerdos ni indicadores de negocio.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - ID existente
     - Resultado perseguido
     - Evidencia y frontera
   * - O1
     - Mantener comportamiento y distinguir analizador, intérprete y Roku OS
     - :doc:`/architecture/flows-detail`; pruebas físicas pendientes
   * - O2
     - Procedencia, recursos y vida de procesos
     - :doc:`/engineering/provenance`; no acredita autenticidad productiva
   * - O3
     - Evidencia reproducible y continuidad
     - :doc:`/project-management/dashboard-detail`; BLD07 independiente

Vigencia frente al TO-BE autorizado
-----------------------------------

En la revisión de fuentes ``bb6163d95589e973b64990cfd47fb166c1a6cde4``,
O1 se relaciona con la autonomía Roku autorizada en
:doc:`/requirements/functional-requirements`: autenticar, navegar y
reproducir contenido compatible sin computadora externa durante la
reproducción. O2 se relaciona con la procedencia del canal y su biblioteca
embebida; O3 con el cotejo de revisiones, las pruebas reproducibles y
sus límites. Estos vínculos no sustituyen los objetivos O1–O3 ni
constituyen nuevas metas comerciales.

El motor experimental Linux tiene un objetivo técnico independiente:
evaluar viabilidad, no acreditar autonomía Roku. No forma parte del
alcance de producto de LAB-0010.
