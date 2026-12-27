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

Antecedente de organización
---------------------------

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

La autoridad G01/G02 se conserva en los documentos históricos. Para esta etapa solo se utiliza Git local con ramas independientes y commits auténticos.

La rama documental parte de fd0c16c; coord-0031 queda intacto. Los bundles se verifican desde clon independiente y se cotejan HEAD, tree y manifiesto. No se configura origin ni se autoriza publicación remota.

Fuentes: :doc:`/project-management/repository-management-detail`, :doc:`/standards/git-branches-commits-and-hooks`.
