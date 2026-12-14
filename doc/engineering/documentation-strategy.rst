.. _xpr-documentation-strategy:

=====================
Estrategia documental
=====================

:Estado: propuesta de Coordinación, no adjudicada.
:Base activa: ``coord-0031`` / ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Fuente del inventario candidato: ``510cd22fbec4db40d01f155efb8811b284abccc0``.
:Responsabilidad: separar productos de trabajo, autoridades y evidencia;
   preparar la transición documental sin perder los originales.

Principios
----------

La organización toma como referencia la rama ``develop`` de ehangor,
no sus requisitos ni sus decisiones de producto. La ingeniería inversa
alimenta análisis, requisitos recuperados, arquitectura, ingeniería y
calidad. No crea una segunda autoridad narrativa para todos los flujos.
Un producto de trabajo puede ser una sección, modelo, contrato o vista;
no equivale necesariamente a un archivo.

Las áreas candidatas son ``business``, ``product``, ``analysis``,
``requirements``, ``architecture``, ``engineering``,
``project-management``, ``quality``, ``knowledge-base`` y ``standards``.
Se materializan solo con contenido y responsabilidad justificados.
No se inventan objetivos comerciales, necesidades de usuarios, requisitos
aprobados, decisiones o diagramas para llenar directorios.

La autoridad del comportamiento original, su reconstrucción, el AS-IS
integrado, la corrección candidata y el objetivo aprobado son perspectivas
distintas. La perspectiva no determina el nivel de evidencia. Una prueba
con dobles no equivale a HTTP nativo, SceneGraph integral o Windows/STA.

Método de transición
--------------------

1. Fijar la población y las dos identidades Git, activa y candidata.
2. Inventariar responsabilidades, localizadores, referencias, fuentes
   PlantUML, SVG y registros BLD07; conservar los datos medidos.
3. Proponer disposición de cada archivo, y separar secciones cuando
   contengan responsabilidades diferentes. Las rutas de destino son
   candidatas, no una orden de traslado.
4. Definir y revisar la autoridad y el contrato de cada producto de
   trabajo; no aprobar requisitos recuperados por inferencia.
5. Preparar un lote reversible con preimágenes, destinos, referencias,
   etiquetas persistentes y criterios de preservación semántica.
6. Cualificar el lote mediante el lector RST, enlaces, navegación,
   PlantUML/SVG, construcción Sphinx y trazabilidad. No dar por pasada
   una comprobación que no se ejecutó.
7. Conciliar identidades activas y registros históricos con BLD07;
   someter la política exacta a autorización independiente.
8. Integrar únicamente el lote adjudicado y conservar recuperación Git.

La :doc:`matriz de disposición <document-disposition>` tiene una fila
por cada archivo de la población congelada. La clasificación de secciones
es preliminar y requiere revisión por contenido antes de dividir un RST.
No se modifican las rutas de origen ni los diagramas en esta etapa.

Referencias metodológicas examinadas
-------------------------------------

* `ehangor: estrategia documental <https://github.com/NestorMonroy/ehangor/blob/develop/doc/engineering/documentation-strategy.rst>`_.
* `ehangor: modelo de productos de trabajo <https://github.com/NestorMonroy/ehangor/blob/develop/doc/knowledge-base/methodology/work-product-model.rst>`_.
* `ehangor: modelos de comportamiento <https://github.com/NestorMonroy/ehangor/blob/develop/doc/analysis/behavior-models.rst>`_.
* `ehangor: clasificación arquitectónica <https://github.com/NestorMonroy/ehangor/blob/develop/doc/architecture/architecture-classification.rst>`_.
* `ehangor: matriz de disposición <https://github.com/NestorMonroy/ehangor/blob/develop/doc/engineering/document-disposition.csv>`_.

Los logs de Library VM-a753-log-20261127T162210.txt,
VM-a753-log-20261128T151116.txt, VM-a753-log-20261128T191120.txt y
VM-a753-log-20261129T142310.txt sustentan el enfoque de inventario,
autoridades, disposición y verificación por etapas. No se importan sus
productos como requisitos de XpertvPortRoku.

Primera transición materializada
--------------------------------

La matriz anterior conserva la población congelada y sus identidades.
La organización de diez áreas se materializa en una rama candidata.
Tres documentos se trasladan preservando bytes; el resto permanece en
sus rutas históricas mientras existan consumidores o registros.
La disposición efectiva del lote se registra en
``research/runs/coord-doc-structure/structure-transition.json`` y en
:doc:`document-transition`. No se confunde la ejecución de la transición
local con la aprobación de BLD07.

Segunda transición materializada
---------------------------------

La disposición anterior describe la etapa anterior, no una prohibición
vigente de trasladar o actualizar. Las raíces ``doc/channel/`` y
``doc/project_manager/`` se retiran del árbol local candidato. Las fuentes
se conservan por responsabilidad y se mantiene una correspondencia exacta
de rutas para recuperación Git y recepción de deltas de los Workers.
La matriz congelada de 83 archivos conserva su alcance original. El nuevo
registro ``research/runs/coord-activity-control/migration-map.json``
identifica las reubicaciones; la separación semántica por sección continúa.
