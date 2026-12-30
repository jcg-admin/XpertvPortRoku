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


Revisión documental de linaje por criterio
-----------------------------------------

Usa el mismo registro para recorrer necesidad y fuente, requisito y
criterio observable, diseño que lo realiza, caso con su oráculo,
evidencia por revisión y entorno, y decisión de la autoridad. Ante
un cambio, comprueba los vínculos afectados en ambos sentidos.
``DERIVES_FROM`` conserva la procedencia; ``REALIZES`` identifica la
implementación; ``EVIDENCES`` vincula un resultado; ``VERIFIES`` se reserva
al criterio que el oráculo cubre en su entorno. Un enlace al expediente
no demuestra por sí solo que se ejecutó el caso.

Verificar que el requisito esté claro y validar que responda a la
necesidad son revisiones distintas; ninguna convierte la autorización
del requisito en aceptación del producto. Conserva el responsable,
la condición esperada, lo observado, los límites y la siguiente
comprobación. Si esa comprobación no se ejecutó, registra ``NOT_RUN``.

Primer lote para revisión: REC-01 y REC-02. Ambos siguen siendo
candidatos recuperados. Para REC-01, F-01 separa respuesta inválida,
falta de tarea y respuesta tardía; para REC-02, F-02 distingue
renovación vigente de los casos que no deben repetir la consulta.
En ``623890ec``, ``research/runs/catalog.log`` conserva la postimagen:
líneas 12–15 para F-01 y 16–20 para F-02, con SHA-256
``b6b15c664f130876b3984a737808e82dc886d9784d9b32a833538f94ce331c7d``.
Confirma los oráculos contra :doc:`/analysis/catalog` antes de
adjudicar cobertura individual; el modelo no observa Portal ni Roku.

El requisito autorizado ``XPR-REQ-TOBE-ROKU-AUTONOMY`` conserva una
identidad y criterios distintos en :doc:`functional-requirements`.
No hereda el resultado del lote REC. Como siguiente revisión, contrasta
el criterio de operación sin Bridge con el caso negativo de ausencia
de solicitud Desktop y distingue la observación sintética del resultado
físico, que no se declara obtenido para ese criterio por este lote.

El método toma como referencia el candidato es-MX de BABOK v3:
ciclo de vida (§5.1–5.5), verificación y validación (§7.2–7.4),
evaluación (§8) y criterios y backlog (§10.1–10.2). Se revisaron
la estructura completa y pasajes dirigidos, no una lectura línea por línea.

Nota de cualificación XPR-TSK-ASIS-Q03-01
-----------------------------------------

CC08, CC19 y CC34 permanecen parciales: XML y referencias literales se verifican por revisión; aislamiento de compilación y activación legacy conservan sus límites.

Referencia: ``XPR-TSK-ASIS-Q03-01``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.

Vínculo del requisito autorizado con la evidencia de composición
----------------------------------------------------------------

Para la revisión de fuentes ``bb6163d95589e973b64990cfd47fb166c1a6cde4``,
conservar la relación O1 → XPR-REQ-TOBE-ROKU-AUTONOMY →
UC-01/UC-02 → C05/C06 en el registro estructurado existente. Las
fuentes de ejecución distinguen:

* ``build/ci/roku_verify.sh``: compilación app/lib independiente,
  proyección plana de desarrollo y control de arranque con dobles.
  No se atribuye cobertura física a ese resultado.
* ``build/roku/embedded_library_build.py`` y
  ``build/roku/embedded_host_build.py``: recetas que distinguen
  archivo interior, archivo anfitrión y evidencias de cada fase;
  requieren carril privado y compuertas vigentes. Su existencia no
  confirma ejecución ni autoriza instalación o publicación estable.
* ``research/media``: investigación aislada; no se suma a la evidencia
  de los criterios nativos ni se incluye como insumo de LAB-0010.

Conservar las huellas, revisiones y resultados en sus registros de
evidencia originales. No se modifica el estado de aceptación de
C05/C06, los criterios de autonomía ni BLD07 por esta conciliación.
