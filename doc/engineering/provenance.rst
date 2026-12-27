Procedencia de los cuatro originales
======================================

WS17 y WS19 · ART-001 a ART-004
-------------------------------

En la base d020980, **los cinco ZIP históricos distintos tienen un árbol
de canal recuperable con las mismas rutas y bytes**. No se deduce que el
paquete se haya construido desde ese commit. El ejecutable del instalador
conservó un nombre lógico de recurso aun cuando el archivo externo de ese
nombre dejó de actualizarse.

El recorrido abarca los 42 commits alcanzables desde d020980, incluidos
los que sólo modificaron documentación. Al recuperar la base, el servidor
anunció main y work en esa misma punta, sin etiquetas. Para reproducir con
historial completo y dnfile 0.17.0 instalado como en :doc:`/engineering/assembly-detail`,
usa una copia de trabajo separada del commit
``be8bb8b59372c4b737f1e7587cbab1f64882c25f``. El ejecutor fue retirado del
árbol activo porque sólo reconstruye la revisión histórica ``d020980``.
Desde la raíz de esa copia::

   python3 .agents/tools/provenance.py > /tmp/provenance.json
   diff -u research/runs/provenance.json /tmp/provenance.json

Dos ejecuciones dieron el mismo JSON. Se comprueba además la identidad
de los cuatro originales en disco. Las entradas ZIP se leen en memoria
con comprobación CRC. No se ejecutan los EXE. Las fechas ZIP se registran
tal como figuran, sin inferir zona horaria ni orden de compilación.

.. list-table::
   :header-rows: 1

   * - ID y nombre
     - Bytes
     - Primera aparición
     - Evidencia efectiva en d020980
   * - ART-001 · XuperTV-Instalador.exe
     - 1 519 104
     - 9c0520d
     - PE administrado, ZIP integrado 2.0.49.
   * - ART-002 · XuperTV-Puente-PC.exe
     - 39 424
     - 7214d21
     - PE administrado sin ZIP. El build de canal no determina su versión.
   * - ART-003 · XuperTV-v3-fixed.zip
     - 1 473 212
     - 7214d21
     - Canal 2.0.47.
   * - ART-004 · XuperTV-vManguangua-fixed.zip
     - 1 480 538
     - 9c0520d
     - Canal 2.0.49, idéntico al recurso de ART-001.

En el JSON, history contiene fecha de commit, identificador completo y
mapa por ART del objeto Git. blobs enlaza ese objeto con tamaño y SHA-256,
primera aparición de los bytes y metadatos del formato. changes separa
altas, bajas y sustituciones. Cada versión de ZIP lleva índice de entrada,
atributos, fechas, método, tamaños, CRC, SHA-256 e identidad Git de cada
archivo descomprimido. La clave exactSourceTrees enlaza las revisiones
coincidentes. sourceSets conserva sus rutas e identidades. Los archivos
de escritorio y publicador se rastrean por separado en helpers.

Conciliación A, B y C
----------------------

* A · En 9c0520d se publicaron instalador y Manguangua 44. El primer
  árbol completo equivalente aparece después, en e5b596d. En 7214d21
  coexistieron ese árbol y una carga plana cuyos nombres base reproducen
  los 70 contenidos de v3 46. a08dae5 recuperó la jerarquía del 46.
  c7bf722 retiró v3, aunque el instalador conservó el recurso del 46.
  En 69e04d3 aparecen ambos C#, el publicador y los dos nombres del
  mismo ZIP 47. Desde entonces el código disponible permite comprobar
  el contrato de copia y el nombre de recurso. Faltan los proyectos y
  el registro de compilación originales.
* B · En 98663ea se actualizó Manguangua a 48 sin cambiar v3. En 6bcb550
  Manguangua avanzó a 49. En 8656d3b cambiaron ambos EXE sin modificar
  ningún ZIP. La igualdad de un recurso se comprobó por comparación de
  todos sus bytes con los cinco objetos de archivo, incluso si el nombre
  de distribución ya no estaba presente en esa revisión. El puente
  requiere FFmpeg en ejecución. Las dependencias y los contratos de
  ambos formularios se detallan en :doc:`/engineering/assembly-detail` y :doc:`/architecture/desktop`.
* C · El árbol d020980 conserva las cuatro referencias. Sus correcciones
  del canal son divergencias propias en archiveToSources. El instalador
  lee la versión del manifest incorporado en vez de asumir la constante
  histórica. Se mantiene un único contenido de canal por construcción.
  Si se requiere compatibilidad de nombre, copiar el mismo ZIP y verificar
  ambos hashes. No restaurar el build 47 por el nombre del recurso ni
  servir paquetes distintos como si fueran la misma versión.

Delta verificable
-----------------

Los ZIP usan DEFLATE y no contienen entradas explícitas de directorio.
Las transiciones 44 a 46, 46 a 47, 47 a 48 y 48 a 49 agregaron
respectivamente 2, 2, 0 y 0 entradas, modificaron 13, 9, 10 y 5 y no
eliminaron ninguna. El comparador registra el cambio por ruta y por
símbolo en consecutiveZips. La comparación directa v3ToManguangua
encuentra 10 de 72 contenidos distintos y 62 idénticos. Se identifican
31 altas y 28 cambios de bloques léxicos BrightScript o componentes XML.
El hash de cada bloque incluye comentarios y formato. No equivale a una
comparación de semántica.

Los instaladores de 6bcb550 y 8656d3b difieren en **18 bytes**. Dos
corresponden al sello COFF en posiciones 136 y 137 y 16 al identificador
de módulo CLR en 1514628–1514643. Las posiciones se obtienen del PE y
del MVID único. Al poner en cero únicamente esos dos campos en memoria,
ambas huellas SHA-256 coinciden. Esto incluye las instrucciones y el
recurso ZIP 49. No prueba idénticas condiciones de ejecución ni explica
quién recompiló. Los EXE originales declaran versión de ensamblado
0.0.0.0 y carecen de tabla de certificados Authenticode. No se halló
licencia explícita en archivos LICENSE del historial. La trazabilidad
por sí sola no acredita derechos de redistribución.


Nota de cualificación XPR-TSK-ASIS-Q02-01
-----------------------------------------

Las ocho huellas por perfil corresponden a cinco artefactos y tres documentos; SBOM y validación se verificaron como documentos. No declarar recuperados bytes de artefactos faltantes.

Referencia: ``XPR-TSK-ASIS-Q02-01``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.

Cualificación residual XPR-TSK-ASIS-Q02-03
------------------------------------------

Para la construcción histórica 9b99313eb59e4a379f64b201be2e922e60f0bf67, los diez registros de artefactos de optimized y diagnostic corresponden a cinco SHA-256 distintos. La búsqueda residual por tamaño y hash en los objetos Git disponibles, los archivos de custodia local y las ubicaciones pertinentes de Library no recuperó los bytes exactos. La ausencia en el alcance inspeccionado no implica inexistencia ni invalida los registros de compilación anteriores.

Evidencia candidata: ``.agents/workspace/roku-build-reconstruction/runs/w03-as-is-0002/XPR-TSK-ASIS-Q02-03/evidence.json``. Adjudicación pendiente.


Cualificación discriminante XPR-TSK-ASIS-Q02-04
-----------------------------------------------

La referencia Git adicional permite acotar la búsqueda a 2,531 objetos nuevos, de los cuales 1,526 son blobs. Se inspeccionaron 797 miembros y no se obtuvieron candidatos por tamaño. Las cinco identidades históricas siguen sin localizarse dentro del alcance; no se concluye inexistencia universal.

Evidencia candidata: ``.agents/workspace/roku-build-reconstruction/runs/w03-as-is-0003/XPR-TSK-ASIS-Q02-04/evidence.json``. Adjudicación pendiente.


Custodia de registros de construcción histórica
-----------------------------------------------

Se propone reubicar 12 rutas de procedencia, incluidos los cuatro registros historical-* del piloto R100. Los registros conservan sus bytes, modo y blob. Los dos perfiles históricos conservan diez registros y cinco identidades distintas sin coincidencias materiales dentro de la búsqueda ya acreditada. Los sucesores sólo concilian el inventario congelado y fixtures pequeños; no se regeneran artefactos ni se ejecutan los arneses históricos.

Evidencia candidata: ``.agents/workspace/roku-build-reconstruction/runs/w03-as-is-0004/XPR-TSK-ASIS-Q02-05/migration_inventory.json`` y ``.agents/workspace/roku-build-reconstruction/runs/w03-as-is-0004/XPR-TSK-ASIS-Q02-05/consumer_resolution.json``. Adjudicación pendiente.

Para el expediente de reconstrucción histórica reubicado, la raíz
de recuperación y la raíz del manifiesto se suministran de forma
explícita. La propuesta verifica las identidades de sus insumos
antes de cualquier importación; no ejecuta el arnés de ZIP. Los diez
registros y cinco identidades materiales no localizadas se conservan.
No se autoriza una construcción a partir de esta comprobación.
