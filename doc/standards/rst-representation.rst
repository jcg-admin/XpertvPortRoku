.. _xpr-standards-rst-representation:

==================
Representación RST
==================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Propuesta de convención: título y etiqueta estables, metadatos de responsabilidad y vigencia, referencias Sphinx, listas y list-table. PlantUML es fuente; SVG debe proceder de render verificado. No presentar una imagen histórica como versión nueva. :doc:`/engineering/documentation-strategy`.

La presente vista propone consolidación documental; las obligaciones existentes citadas conservan su autoridad.

Nomenclatura y localización
---------------------------

Los registros individuales emplean ``<id>-<nombre-descriptivo>.rst``, en
minúsculas, inglés y kebab-case. El identificador interno y la etiqueta
persistente no dependen de la ruta. Se conserva el título en español de
México. Los catálogos e índices conservan nombres semánticos. Git y el
registro de conocimiento permiten recuperar revisiones anteriores.
Los diagramas PlantUML evolucionan en su ruta canónica; se identifica
su versión y perspectiva y se regenera SVG únicamente con un render real.
No se presenta un SVG desactualizado como representación de la fuente nueva.


Nota de cualificación XPR-TSK-ASIS-Q03-02
-----------------------------------------

El archivo .puml y sus marcadores no prueban render. Se requieren herramienta exacta, dos ejecuciones independientes, SVG/XML válido, diagnóstico y revisión de legibilidad.

Referencia: ``XPR-TSK-ASIS-Q03-02``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.
