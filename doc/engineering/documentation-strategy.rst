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

La clasificación de secciones requiere revisión por contenido antes de
dividir un RST. El inventario vigente se consulta por destino efectivo.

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

Disposición documental vigente
------------------------------

La estructura modular es la referencia de consulta del candidato. Las
referencias operativas apuntan a los destinos efectivos. No se mantienen
raíces alternativas, alias ni copias de documentos trasladados.
La gestión del proyecto reside exclusivamente en ``doc/project-management/``,
incluidos la planificación adaptativa y sus registros estructurados.
La operación de agentes permanece en ``.agents/``.

La :doc:`matriz de disposición <document-disposition>` identifica los
archivos actuales y la :doc:`vista de transición <document-transition>`
explica el estado de la reorganización. Git conserva las revisiones previas;
los registros de procedencia y custodia fijados a esas revisiones no son
referencias de navegación ni autoridades actuales. La conciliación de
BLD07 candidata no autoriza promoción institucional.


Nota de cualificación XPR-TSK-ASIS-Q03-02
-----------------------------------------

La cualificación Sphinx/PlantUML permanece materialmente bloqueada: 29 wheels y un JAR exacto no llegaron en el kit de procedimientos. Conservar las poblaciones de 13 y 33 fuentes separadas.

Referencia: ``XPR-TSK-ASIS-Q03-02``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.

Cualificación residual XPR-TSK-ASIS-Q03-03
------------------------------------------

Se conciliaron las 30 entradas X02 prioritarias y 29 ruedas con uv.lock. Se conservan separadas 13 fuentes PlantUML históricas, 33 candidatas anteriores y los tres archivos PlantUML incluidos en el contexto actualizado. No se declara identidad actual de las restantes fuentes sin comprobación. Continúan pendientes transferencia material, licencia, autoridad de ejecución, renders y construcción Sphinx.

Evidencia candidata: ``.agents/workspace/workspace-integrity/runs/w03-as-is-0002/XPR-TSK-ASIS-Q03-03/evidence.json``. Adjudicación pendiente.


Cualificación discriminante XPR-TSK-ASIS-Q03-04
-----------------------------------------------

Se verificaron las 33 fuentes PlantUML actuales contra el contexto y Git de Coordinación; ocho difieren de ASIS-0001, todas conservan un delimitador inicial y final. Separar 13 fixtures históricos de las poblaciones candidatas. Recepción exacta, licencia y autoridad de operación siguen siendo precondiciones de render y Sphinx.

Evidencia candidata: ``.agents/workspace/workspace-integrity/runs/w03-as-is-0003/XPR-TSK-ASIS-Q03-04/evidence.json``. Adjudicación pendiente.
