.. _xpr-knowledge-base-methodology-modular-knowledge:

==============================
Modelo de conocimiento modular
==============================

:Estado: candidato documental; sin promoción institucional.

La unidad de conocimiento no equivale a un archivo. Es un fragmento semántico recuperable, con identidad estable, responsabilidad y fuente verificable. Los documentos breves pueden ser una unidad; los extensos se dividen inicialmente por encabezados, sin truncar una sección. Los cortes son candidatos estructurales: no acreditan independencia semántica ni completitud de ingeniería.

Identidades y revisiones
-------------------------

* ``XPR-DOC-NNNN`` identifica un documento; ``XPR-KU-NNNNN`` una unidad.
* Las identidades de gestión ``XPR-LL``, ``XPR-LA``, ``XPR-ISS``, ``XPR-RSK``, ``XPR-ASM``, ``XPR-CHG``, ``XPR-DEC`` y ``XPR-ACT`` son independientes de las anteriores. Conservar XPR-LL-0001 y los alias LE-01 a LE-03.
* Un cambio de ruta o localizador exige una reasignación explícita del registro; no genera un ID nuevo por sí mismo. Una sustitución de significado requiere una nueva unidad y relación SUPERSEDES, sin reciclar IDs.
* La identidad de versión es commit, ruta, intervalo de líneas, SHA-256 del documento y SHA-256 del fragmento. Los objetos históricos se recuperan con Git. Un hash identifica bytes, no autoridad ni significado.

Recuperación para personas e IA
-------------------------------

Sphinx organiza la navegación. El catálogo JSON conserva metadatos, no otra copia de la narrativa. El mecanismo ``.agents/tools/knowledge_index.py`` permite localizar por ID o búsqueda léxica y extraer la unidad exacta del blob Git, además de sus estados y vínculos declarados. El consumo debe verificar la huella; los resultados se restringen a la revisión indicada. No se acredita un sistema RAG vectorial, un modelo de embeddings ni calidad de respuestas generadas.

Gobernanza
----------

El índice se genera sobre una revisión congelada, no sobre un checkout parcialmente editado. Una nueva edición no sustituye silenciosamente la versión anterior; se verifica y reconcilia el registro de IDs. Las unidades largas o mixtas quedan pendientes de refinamiento. Las vistas derivadas no son autoridades adicionales. Las aplicaciones se enlazan a las lecciones y a evidencias identificadas. Véanse :doc:`/project-management/registers/index` y :doc:`/knowledge-base/methodology/state-model`.

Aplicación de conocimiento entre proyectos
------------------------------------------

La comunicación de Dirección sobre TTQA-GM-01 describe la recuperación de
2,631 archivos desde checkpoint-0006 y 2,630 entradas verificadas, con
la causa de ausencia del directorio desconocida. Es evidencia reportada
de otro proyecto, no una ejecución XPR. Se utiliza como fundamento de
la separación entre lección y aplicación; no se importa su numeración,
la nomenclatura ``docs/project_management/`` ni su estado de aprobación.
No se declara conformidad con NASA LLIS ni se reproduce su esquema como
obligación del proyecto.

Consultas reproducibles
------------------------

Desde el repositorio recuperado:

.. code-block:: console

   python -B .agents/tools/knowledge_index.py check
   python -B .agents/tools/knowledge_index.py get XPR-LA-0003
   python -B .agents/tools/knowledge_index.py get LE-03
   python -B .agents/tools/knowledge_index.py search "recuperación incremental"

La consulta de una aplicación devuelve el registro y los localizadores de
sus unidades; una consulta por XPR-KU recupera el texto exacto y sus
relaciones. El índice distingue navegación, vista generada, registro y
narrativa. Las vistas no son una segunda autoridad. La regeneración del
índice nunca asigna nuevos identificadores automáticamente.
