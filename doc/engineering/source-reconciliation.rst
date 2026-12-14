.. _xpr-engineering-source-reconciliation:

====================================
Conciliación de fuentes y artefactos
====================================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Conservar la identidad de origen y comparar por método, recurso y comportamiento. Los cuatro originales ART-001–ART-004 y los cinco ZIP históricos tienen autoridades en :doc:`/engineering/provenance`. La correspondencia de árbol no demuestra que se construyó desde ese commit.

Roslyn y MSBuild históricos acreditan 682 registros CIL coincidentes, pero PE completos distintos. Las fuentes Desktop corregidas inc-0014 se compilaron como comprobación, no distribución. W02 inc-0015 no tiene postimágenes recibidas.

Fuentes: :doc:`/engineering/assembly-detail`, :doc:`/engineering/managed-inventory`, :doc:`/architecture/desktop-delta`, :doc:`/engineering/build`.
