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


Observación documental XPR-TSK-ASIS-D01-02
------------------------------------------

Conciliación documental candidata. Descripción acotada a la revisión privada de Desktop; no se atribuye automáticamente al baseline común ni se promueve la implementación.

La preparación de las 27 prioridades se conserva por token y evidencia; las 103 L5 restantes no se promueven. Comparación CIL, prueba CoreCLR, compilación net48 y resultado Windows STA son clases distintas.

Revisión privada: ``d20d0d95cf3c0859026b6e542bcc14a6ad467123``.

Referencia de recepción: ``XPR-TSK-ASIS-D01-02``, incremento ``d5543471f4a00c3492477cdc50159e808310f761``. El registro ``.agents/workspace/agent-engineering/runs/coord-as-is-receipt/receipt.json`` identifica la propuesta, su preimagen, evidencia y límites. No constituye cierre funcional ni nativo.
