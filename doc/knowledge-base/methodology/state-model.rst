.. _xpr-knowledge-base-methodology-state-model:

==================================
Modelo multidimensional de estados
==================================

:Estado: candidato documental; sin promoción institucional.

Una misma unidad puede estar materializada y no aprobada, cualificada en un entorno aislado y no vigente, o aprobada y temporalmente no disponible. No se utiliza un único campo de estado para estas dimensiones.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Dimensión
     - Vocabulario inicial
   * - Autorización
     - proposed, prior_operational, authorized, rejected, not_applicable, unknown
   * - Implementación
     - planned, materialized, blocked, monitoring, unknown
   * - Cualificación
     - unverified, documented, reported, partial, verified_local, unknown
   * - Vigencia
     - historical, current, candidate, mixed_unreviewed, superseded
   * - Disponibilidad
     - available, partial, unavailable, unknown

La cualificación verified_local se limita a la evidencia indicada; no acredita producto nativo ni aprobación. La disponibilidad indica acceso a la evidencia o artefacto asociado en la revisión indicada, no una garantía de almacenamiento futuro. Para las unidades históricas sin adjudicación individual se conserva unknown y mixed_unreviewed; no se infiere autorización del directorio o de la presencia en Git.

Una transición requiere causa, revisión, autoridad aplicable y evidencia. No se convierte la consulta, recuperación o elaboración de una propuesta en cierre de una actividad. Las reglas de BLD07 y los niveles de cualificación existentes conservan su autoridad.
