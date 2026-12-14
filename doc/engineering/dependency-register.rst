.. _xpr-engineering-dependency-register:

========================
Registro de dependencias
========================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

La recepción de bytes, disponibilidad, licencia, instalación, uso y activación son estados independientes.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Población
     - Estado acreditado histórico
     - Pendiente
   * - npm
     - 248 originales verificados; brs/bsc privados
     - Seis avisos exactos; autorizaciones por lote
   * - dotnet_and_net48
     - 2/2 originales, SDK 8.0.428 y net48 1.0.3
     - Construcción de nuevas fuentes por identidad
   * - 35 ruedas Python
     - Sin recibo verificado en la población restante
     - 4 analysis, 2 diagnostics, 29 docs
   * - ILSpy / PlantUML
     - Dos originales sin recibo en la población restante
     - Recepción y cualificación

Total 250/287, no incluye Node anfitrión. Fuentes: :doc:`/engineering/build-dependencies-detail`, :doc:`/engineering/operational-profiles`; ``.agents/workspace/build-engineering/runs/provisioning-inc-0013/A05-remaining-distributions.json``.


Observación documental XPR-TSK-ASIS-D03-01
------------------------------------------

Conciliación documental candidata. Descripción acotada a la revisión privada de Desktop; no se atribuye automáticamente al baseline común ni se promueve la implementación.

Registrar discrepancia estática de encoder: DetectEncoder puede devolver h264_amf, pero LaunchTranscode cae en rama libx264 salvo qsv o nvenc. Propuesta Spike de identidad efectiva del encoder, no corrección TO-BE.

Revisión privada: ``d20d0d95cf3c0859026b6e542bcc14a6ad467123``.

Referencia de recepción: ``XPR-TSK-ASIS-D03-01``, incremento ``d5543471f4a00c3492477cdc50159e808310f761``. El registro ``.agents/workspace/agent-engineering/runs/coord-as-is-receipt/receipt.json`` identifica la propuesta, su preimagen, evidencia y límites. No constituye cierre funcional ni nativo.


Nota de cualificación XPR-TSK-ASIS-Q01-01
-----------------------------------------

El inventario observado declara 287 originales únicos y ocho lotes; las 35 ruedas se vinculan por URL, versión, tamaño y SHA-256 al lock. Los 250 recibidos son un estado histórico, no una nueva recepción.

Referencia: ``XPR-TSK-ASIS-Q01-01``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.
