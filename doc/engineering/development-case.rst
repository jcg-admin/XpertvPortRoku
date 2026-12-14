.. _xpr-engineering-development-case:

==================
Caso de desarrollo
==================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

El enfoque es dirección humana y ejecución de agentes con responsabilidades persistentes. Se adapta el patrón ehangor sin importar sus requisitos. La recuperación, análisis, TDD, integración y promoción son actividades distintas.

El ciclo operativo conserva Assignment, padre local, evidencia RED/GREEN/REFACTOR o caracterización, commit, manifiesto y recuperación. LE-01 limita el bloqueo a la operación dependiente; LE-02 impide sustituir ejecución por preparación; LE-03 preserva avances interrumpidos.

Las decisiones reservadas no detienen tareas independientes. QG01–QG07 permanecen en :doc:`/project-management/registers/lessons-learned/xpr-ll-0001-continuous-integration-and-qualification`. No se establecen hitos RUP cerrados sin evidencia.
