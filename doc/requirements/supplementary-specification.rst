.. _xpr-requirements-supplementary-specification:

========================================
Especificación complementaria recuperada
========================================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Los presupuestos de tiempo, tamaños y restricciones siguientes son parámetros observados o de fixture, no SLA ni límites productivos aprobados.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Restricción
     - Fuente y límite
   * - 8 s / 8 KiB cabeceras; 15 s inactividad TS
     - :doc:`/architecture/ts-proxy`; no acredita DNS ni cancelación física
   * - 15.5 s presupuesto compartido Bridge
     - :doc:`/architecture/bridge-flow`; no plazo absoluto de SO
   * - Rango 206 y ventanas PTS
     - :doc:`/architecture/duration`; no continuidad en zona omitida
   * - Envelope D04 candidato
     - 8 MiB, 128 entradas, 2 MiB/miembro, 64:1, manifest 64 KiB; no productivo
   * - Compatibilidad nativa
     - Roku y Windows/STA pendientes; no promoción
