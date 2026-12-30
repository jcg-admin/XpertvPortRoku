.. _xpr-quality-verification-model:

======================
Modelo de verificación
======================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Separar controles estáticos, pruebas discriminantes, regresión, recuperación y plataforma. La evidencia tiene identidad, oráculo, alcance y límites.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Control
     - Demuestra
     - No demuestra
   * - SHA-256 y Git
     - Identidad y genealogía
     - Autenticidad productiva
   * - Inventario y CIL
     - Estructura y correspondencia
     - Ejecución integral
   * - brs y CoreCLR adaptado
     - Comportamiento de rutinas con dobles
     - SceneGraph/Windows nativos
   * - Roslyn/MSBuild
     - Construcción por revisión y perfil
     - Identidad PE entre rutas ni distribución
   * - BLD07
     - Preservación local y recuperación
     - Autorización externa o cualificación funcional
   * - Sphinx/PlantUML
     - Construcción/render si se ejecutan
     - Equivalencia semántica por sí sola

QG01–QG07: :doc:`/project-management/registers/lessons-learned/xpr-ll-0001-continuous-integration-and-qualification`.


Conciliación del control de publicación y ejecución
---------------------------------------------------

En ``bb6163d95589e973b64990cfd47fb166c1a6cde4`` (merge PR 29)
las fuentes del adaptador App se integraron, sin cambiar por ello el
controlador operacional fijado a ``b061eb74``. El resultado local
del carril v2 no implica su activación hospedada. La admisión se
verifica por fase, identidad y controlador, no por nombre de una
rama o por el estado de un PR.

Coordinación reportó para la ejecución 52642030623 la fase
``verify`` (job 162959767284) satisfactoria y ``stage``
(job 162959928147) en espera. Dirección reportó ruleset, ámbito
del ambiente limitado a rama y bypass desactivado; sus valores no
fueron inspeccionados independientemente en esta conciliación.
Consultar el registro operacional en :doc:`/engineering/ci-cd`
y la adjudicación en los registros de Project Management.

Los controles locales de carrera de referencia G02 usaron dos
casos Git sintéticos. Un resultado local no garantiza que el ancla
de otra referencia permanezca estable: se exige nueva verificación
de identidad en la admisión del PR. No se acredita una publicación
autenticada v2 mediante esos casos. Separadamente, las pruebas
sintéticas de arranque y compilación del canal no equivalen a
ejecución Roku; los resultados físicos parciales, por corte y modelo,
se conservan en :doc:`recovery-verification`. Ninguna población
transfiere automáticamente aceptación a LAB-0010, LAB-0011 o al
corte de fuentes conciliado.

Duración TS: resultado y finalización de recursos — conciliación AS-IS
----------------------------------------------------------------------

Conciliación documental candidata. Fuente Roku de la rama privada cotejada por identidad con el baseline AS-IS. Las observaciones históricas se recuperaron por revisión y hash; no se reejecutaron.

El control de VodDurTask separa FetchVodRange/ReadVodRange (transferencia,
temporal, AsyncCancel y retorno) de
StartVodDurTask/StopVodDurTask/OnVodDurDone (nodo, generación y admisión del
resultado). DeleteFile se solicita tras retornar el lector; no se verifica
su éxito ni la limpieza tras interrupción por STOP. El rechazo de tamaño o
de respuesta 200 no prueba una cota de escritura previa al evento.

H08 de inc-0015 acredita cancelación antes de admisión en un doble; H06/H10
acreditan rechazo de respuesta/tamaño. Para cualificación nativa se requiere
correlación del temporal y transferencia, observación de finalización,
ausencia posterior del archivo y rechazo de un callback retirado. No se
afirma duración exacta ni cierre físico.

Referencia de recepción: ``XPR-TSK-ASIS-R04-02``, incremento ``61fa6c325b11be443ef65905b2a55344b189a554``. El registro ``.agents/workspace/agent-engineering/runs/coord-as-is-receipt/receipt.json`` identifica la propuesta, su preimagen, evidencia y límites. No constituye cierre funcional ni nativo.


Observación documental XPR-TSK-ASIS-D01-02
------------------------------------------

Conciliación documental candidata. Descripción acotada a la revisión privada de Desktop; no se atribuye automáticamente al baseline común ni se promueve la implementación.

Mantener por separado evidencia de preparación de contrato, ejecución portable y cualificación nativa; la preparación histórica de 27 prioridades no constituye cierre L5.

Revisión privada: ``d20d0d95cf3c0859026b6e542bcc14a6ad467123``.

Referencia de recepción: ``XPR-TSK-ASIS-D01-02``, incremento ``d5543471f4a00c3492477cdc50159e808310f761``. El registro ``.agents/workspace/agent-engineering/runs/coord-as-is-receipt/receipt.json`` identifica la propuesta, su preimagen, evidencia y límites. No constituye cierre funcional ni nativo.


Nota de cualificación XPR-TSK-ASIS-Q02-02
-----------------------------------------

Los controles de build históricos no permiten declarar reproducibilidad actual sin fuentes, herramientas, admisión y ejecuciones independientes correspondientes.

Referencia: ``XPR-TSK-ASIS-Q02-02``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.


Nota de cualificación XPR-TSK-ASIS-Q03-01
-----------------------------------------

La inspección de XML y recursos no equivale a prueba nativa; aislamiento histórico no se recompiló. Las revisiones exactas y las ausencias se registran separadamente.

Referencia: ``XPR-TSK-ASIS-Q03-01``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.
