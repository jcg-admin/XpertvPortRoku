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

Verificación de PR no equivale a admisión
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

En la receta de PR, el delta del autor se compara contra un ancestro
común único del destino y del commit exacto en revisión. Un resultado
conforme no confirma que se pueda mover el destino. La prueba
``test_public_verification.py`` conserva ambos resultados en el mismo
repositorio temporal: el delta de una rama divergente pasa como
revisión; intentar avance rápido sobre ese destino falla y conserva su
SHA y el árbol limpio. La comprobación real de integración sigue
exigiendo que la punta exacta del destino sea ancestro del candidato.
Si cambia el destino, vuelve a fijar su SHA y a comprobar el intervalo;
no reutilices el resultado de PR como permiso o resultado de merge.
Véase :doc:`/engineering/bundle-integration`.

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

Comprobación de un checkout anterior a los atributos LF
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

La apariencia de un árbol limpio no acredita que Git pueda ejecutar sus
hooks. En Linux, un clon local con ``core.autocrlf=true`` avanzó sin
divergencia de ``315666c03533a88a9604335c5cd3285081dba5cc`` a
``89fd0cc01579ef407ed8b3064a856cd7399282f4``. El objeto de
``commit-msg`` no cambió y su copia anterior quedó en CRLF. La salida
``i/lf w/crlf attr/text eol=lf`` coexistió con un estado limpio, pero
Git no pudo iniciar el hook. Ni el avance rápido ni forzar el checkout
desde el índice sobre el archivo presente corrigieron ese ensayo.

Antes de habilitar los hooks, prepara una copia nueva sin tocar la
copia de trabajo antigua. Fija las variables ``repositorio`` con un
origen local, ``destino`` con una ruta nueva y ``revision`` con el
SHA completo aprobado::

   git clone --no-checkout --local --config core.autocrlf=true \
       "$repositorio" "$destino"
   git -C "$destino" checkout --detach "$revision"
   git -C "$destino" ls-files --eol -- .githooks
   git -C "$destino" ls-files -s -- .githooks

Los cinco hooks deben conservar LF en índice y disco y modo Git
``100755``. En el clon descartable, la ejecución explícita de
``commit-msg`` con las identidades de ensayo válidas aceptó un mensaje
conforme y rechazó un mensaje incompleto. HEAD y árbol permanecieron
sin cambios y ``git fsck --strict --no-dangling`` fue satisfactorio.
No modifica atributos ni normaliza otros archivos. Repetir en Git Bash
antes de atribuirle cualificación Windows o activar la transición.

Antecedente de organización
---------------------------

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

La autoridad G01/G02 se conserva en los documentos históricos. Para esta etapa solo se utiliza Git local con ramas independientes y commits auténticos.

La rama documental parte de fd0c16c; coord-0031 queda intacto. Los bundles se verifican desde clon independiente y se cotejan HEAD, tree y manifiesto. No se configura origin ni se autoriza publicación remota.

Fuentes: :doc:`/project-management/repository-management-detail`, :doc:`/standards/git-branches-commits-and-hooks`.

Recepción puntual de los 31 bundles de dot
-----------------------------------------

:Origen: ``623890ec70dc2dcf604168230b5af1a7daca46a6``.
:Destino de recepción: ``03651b0db21764c326aec194922f2dd3ca3c9a27``.
:Corte publicado por Dirección: ``46e136d836b2ce5bd3f2caeda090f8d4e64839a7``.

La autorización de recepción contempla exclusivamente la creación de
``xpr-dot-delivery`` con el SHA exacto recuperado y de
``xpr-integration-03651b0d`` con ambos historiales como ancestros. El hook
G02 conserva la validación de identidades, sintaxis, rutas, integridad
y ascendencia, así como el destino autorizado ``origin``. Las dos altas
se realizan desde el worktree limpio de integración. No se autorizan
actualizaciones posteriores, eliminación de las ramas, force push,
publicación en upstream ni modificaciones directas de ``main`` o de la
rama de coordinación.

El único movimiento histórico restringido admitido es el blob público
``0287422ff5d0e6bc2367ac11dc099f4ef4b364d1``, de
``xupertv-roku/installer/publicar_ota.py`` a
``xupertv-lib/src/installer/publicar_ota.py``, en
``78fe1d7c14107924c8fd68511683a0ae87b3f7c3`` o en la arista del
merge de los cortes exactos de Dirección y dot. La admisión exige alta
y baja emparejadas, modo y contenido idénticos, sin retorno al nombre
anterior. No autoriza modificación, ejecución ni publicación OTA.

La recepción no acredita una construcción productiva, un release,
instalación ni pruebas físicas. La promoción posterior conserva sus
propios criterios y autorizaciones.


Flujo portable de desarrollo y entrega
--------------------------------------

Se implementó la receta de transición descrita en
:doc:`/engineering/ci-cd`. Conserva el corte de recepción publicado
``98a92972d45d6b61147c30afd58fcdc67669dd9d`` como ancestro fijo.
La creación y actualización de develop, test y ramas de encargo
se realizan exclusivamente con la entrada explícita de flujo, G02
y avance rápido; test exige CI alojada exitosa del SHA de develop.
El resto de destinos, incluyendo main y el upstream del fork, no se
habilitan por esta implementación. No se han creado ramas remotas
con la receta; la activación, revisión de permisos y ejecución
Git Bash/Actions del nuevo corte siguen pendientes.
