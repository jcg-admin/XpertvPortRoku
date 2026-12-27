.. _xpr-requirements-traceability:

====================
Trazabilidad inicial
====================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

.. note::

   La recepción :doc:`Windows Stage 1/2 </project-management/planning/execution-populations>`
   se aplica al contexto de D02/R02 y C06 como evidencia suplementaria
   de alcance. No identifica una verificación individual de requisitos:
   no se agrega una relación VERIFIES ni se amplía la cobertura de esta
   matriz.

Relaciones propuestas siguiendo :doc:`/knowledge-base/traceability/semantic-relations`. Los localizadores se refieren a autoridades de detalle preservadas.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Requisito
     - Realización identificada
     - Verificación
     - Fuente
   * - REC-01
     - MaybeLoadMoreVod / OnVodPageResp
     - F-01, nueve casos de catálogo
     - :doc:`/analysis/catalog`
   * - REC-02
     - OnCategoriesResp / OnRenewActive
     - F-02
     - :doc:`/analysis/catalog`
   * - REC-03
     - ScanAndPatchChunk / campos Task
     - T06/T07; AS01–AS04 caracterizaciones
     - :doc:`/architecture/ts-proxy`
   * - REC-04
     - ReadVodRange
     - H04/H12/H13
     - :doc:`/architecture/duration`
   * - REC-05
     - Admisión legacy Bridge
     - F04
     - :doc:`/architecture/session-race`
   * - REC-06
     - CheckGitHubUpdate y validación
     - D04 inc-0014; inc-0015 reportado
     - :doc:`/architecture/desktop-delta`

La evidencia de las últimas entregas está en :doc:`/quality/qualification-register`. La cobertura de esta matriz es seis requisitos candidatos, no cobertura de todas las rutinas.


Nota de cualificación XPR-TSK-ASIS-Q03-01
-----------------------------------------

CC08, CC19 y CC34 permanecen parciales: XML y referencias literales se verifican por revisión; aislamiento de compilación y activación legacy conservan sus límites.

Referencia: ``XPR-TSK-ASIS-Q03-01``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.
