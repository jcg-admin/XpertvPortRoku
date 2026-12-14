.. _xpr-quality-verification-model:

======================
Modelo de verificación
======================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Separar controles estáticos, pruebas discriminantes, regresión, recuperación y plataforma. La evidencia tiene identidad, oráculo, alcance y límites.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Control
     - Demuestra
     - No demuestra
   * - SHA-256 y Git
     - Identidad y genealogía
     - Autenticidad productiva
   * - Inventario y CIL
     - Estructura y correspondencia
     - Ejecución integral
   * - brs y CoreCLR adaptado
     - Comportamiento de rutinas con dobles
     - SceneGraph/Windows nativos
   * - Roslyn/MSBuild
     - Construcción por revisión y perfil
     - Identidad PE entre rutas ni distribución
   * - BLD07
     - Preservación local y recuperación
     - Autorización externa o cualificación funcional
   * - Sphinx/PlantUML
     - Construcción/render si se ejecutan
     - Equivalencia semántica por sí sola

QG01–QG07: :doc:`/project-management/registers/lessons-learned/xpr-ll-0001-continuous-integration-and-qualification`.
