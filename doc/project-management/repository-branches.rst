.. _xpr-project-management-repository-branches:

=======================
Ramas y continuidad Git
=======================

Conciliación de la rama operativa
--------------------------------

* Rama: ``xpr-coord-operational-milestone``.
* Base del intervalo: ``329cc5b313490b04ed54207155b9e5118f6e5405``.
* Punta publicada informada por Dirección:
  ``c90f2aabb2663c7e248ecb6616965edcd384a1af``.
* Alcance informado por Dirección: ocho bundles. La ascendencia y
  los 87 commits se comprobaron en Git local.
* En esta conciliación no se consultó el remoto ni se hizo push.
  Un sucesor local no se considera publicado sin confirmación separada.

Confirmación posterior (27 de diciembre)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

* Base de las dos entregas: ``469e840c96a8f9fe6a8e178f7fffb1c6b5c34881``.
* Punta publicada informada: ``d5191d72e7a2c65a44bcbe44d9d755b68fe192f6``.
* Ascendencia y 25 commits comprobados en Git local, sin push.

Confirmación de las entregas de autonomía
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

* Base: ``d5191d72e7a2c65a44bcbe44d9d755b68fe192f6``.
* Punta publicada informada: ``e54ce0d2b07858ff32bb5c98061db6b05967aa90``.
* 34 commits y ascendencia comprobados localmente; sin consulta ni push.

Base publicada para la recepción Windows
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dirección confirmó la publicación de
``44b92712e15d2cbd04c6ecc43d76f1251d21db7d`` en la rama operativa.
``93f3f41b`` es una entrega local posterior, no una publicación.
La revisión registrada por Stage 1 no se extrapola al árbol completo
de Stage 2; véase :doc:`planning/execution-populations`.

La publicación Git no es admisión de construcción ni cualificación
de los productos.

Operación vigente y transición propuesta
---------------------------------------

La única rama operativa de publicación es
``xpr-coord-operational-milestone``, dentro del alcance previamente
autorizado. Coordinación integra por avance rápido; sólo se publica
mediante el integrador y sobre la referencia autorizada. Una rama
local o un worktree no concede escritura remota. Véase
:doc:`repository-management-detail`.

La siguiente separación es una **propuesta no habilitada**. No crea
ramas, modifica protecciones ni cambia el destino de publicación.

.. list-table::
   :header-rows: 1

   * - Rama futura
     - Responsabilidad propuesta
   * - ``develop``
     - Integrar incrementos revisados con base, evidencia y dueño
       identificados; la integración no equivale a aceptación.
   * - ``test``
     - Fijar la revisión candidata para verificación independiente.
       Sólo usa datos sintéticos y evidencia pública depurada; no
       aloja insumos privados, artefactos de LAB ni credenciales.
   * - ``main``
     - Conservar únicamente el estado aprobado para ese destino.
       Publicar Git no habilita construcción, instalación ni
       distribución.

Para encargos concurrentes, usa familias **locales** como
``feature/<encargo>``, ``fix/<encargo>``, ``refactor/<encargo>``,
``test/<encargo>`` y ``docs/<encargo>`` en worktrees aislados, con
base exacta y rutas exclusivas. Entrega la evidencia y el diff o
referencia al integrador; conserva el original si el incremento no
se admite. Los nombres no reactivan Workers históricos ni autorizan
crear las ramas futuras.

Antes de habilitar la transición, Dirección debe poder cotejar:

#. Repositorio, referencias, base y punta por SHA completo, con
   ascendencia comprobada; autorización expresa por destino.
#. Dueños y revisores con permisos y protecciones **acreditados**
   por su configuración efectiva, no sólo por un archivo propuesto.
#. Git Gate, integridad y pruebas del flujo aprobados en Linux y
   Windows/Git Bash sobre el intervalo exacto.
#. Separación comprobada entre el flujo de pruebas y la custodia
   privada, sin secretos ni publicación automática de salidas.
#. Retiro del permiso o pausa de promoción practicables sin forzar
   referencias, reescribir historia publicada ni perder evidencia.
   Si una comprobación falla, se conserva el flujo vigente.

Ensayo local de transición
~~~~~~~~~~~~~~~~~~~~~~~~~

El ensayo sintético Linux se hizo en un repositorio descartable bajo
``/tmp``, sin remotos y separado del checkout XPR. Reproduce sólo la
mecánica Git: fija la base con ``git rev-parse HEAD``, crea referencias
locales sintéticas y un worktree para el encargo. Los pasos clave,
desde esa copia descartable, son::

   git branch develop "$base"
   git branch test "$base"
   git worktree add -b feature/rehearsal "$feature_worktree" "$base"
   # Después de un commit sintético en ese worktree:
   candidate=$(git -C "$feature_worktree" rev-parse HEAD)
   git switch develop
   git merge --ff-only "$candidate"
   test "$(git rev-parse HEAD)" = "$candidate"
   git switch test
   git merge --ff-only "$candidate"
   test "$(git rev-parse HEAD)" = "$candidate"

El control negativo partió de ``main`` con un commit sintético divergente:
``git merge --ff-only "$candidate"`` fue rechazado y el SHA completo de
``main`` quedó intacto. El ensayo también verificó ``git fsck --strict
--no-dangling`` y ausencia de remotos. Conserva en el relevo los SHA
exactos, comandos, salidas y entorno para reproducción independiente de
Calidad; consulta el contrato de asignación ``.agents/context/assignment-template.md``.

Esto no acredita ejecución Windows/Git Bash, revisión independiente ni
protecciones de GitHub. Esas comprobaciones siguen pendientes antes de
cualquier transición. No se crean ni se modifican ramas reales mediante
este procedimiento, ni se prueban credenciales o protecciones remotas.

Antecedente de organización
---------------------------

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

La autoridad G01/G02 se conserva en los documentos históricos. Para esta etapa solo se utiliza Git local con ramas independientes y commits auténticos.

La rama documental parte de fd0c16c; coord-0031 queda intacto. Los bundles se verifican desde clon independiente y se cotejan HEAD, tree y manifiesto. No se configura origin ni se autoriza publicación remota.

Fuentes: :doc:`/project-management/repository-management-detail`, :doc:`/standards/git-branches-commits-and-hooks`.
