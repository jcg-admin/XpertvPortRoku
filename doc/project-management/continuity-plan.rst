.. _xpr-project-management-continuity-plan:

===================
Plan de continuidad
===================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Recuperar desde el último checkpoint autorizado, conservar los candidatos y los manifiestos, verificar identidad antes de reutilizar. No reconstruir un bundle ausente a partir de su manifiesto.

La revisión activa es coord-0031. El candidato consolidado contiene los incrementos disponibles de los tres frentes, pero W02 inc-0015 solo tiene documentos de control. Los avances documentales se conservan en una rama separada.

Procedimientos históricos: :doc:`/project-management/recovery-detail`, :doc:`/quality/recovery-verification`. Las interrupciones no justifican reiniciar la genealogía.
