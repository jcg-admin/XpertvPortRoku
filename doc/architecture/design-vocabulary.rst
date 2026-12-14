.. _xpr-architecture-design-vocabulary:

=====================
Vocabulario de diseño
=====================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Los identificadores técnicos no sustituyen los conceptos del dominio.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Identificador
     - Significado de implementación
     - Fuente
   * - pendingVodSeek
     - Intención de posición pendiente; no acredita identidad de intento
     - :doc:`/architecture/player-integration`
   * - generation / liveGen
     - Vigencia local de trabajo
     - :doc:`/analysis/epochs-detail`
   * - SID
     - Identidad visible de intento Bridge, distinta de Process y generación
     - :doc:`/architecture/bridge-flow`
   * - procLock
     - Protección de campos compartidos; retiro externo al cerrojo
     - :doc:`/architecture/bridge-flow`
   * - detectedTracksJson / selectedAudioIdx
     - Campos de observación y selección; atomicidad no acreditada
     - :doc:`/architecture/ts-proxy`
   * - ETag
     - Validador de entidad; duplicados colapsados no recuperables
     - :doc:`/architecture/duration`

Significado conceptual: :doc:`/analysis/domain-dictionary`.
