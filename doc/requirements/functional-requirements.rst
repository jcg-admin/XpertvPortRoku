.. _xpr-requirements-functional-requirements:

==================================
Requisitos funcionales recuperados
==================================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Identificadores REC son candidatos de especificación para trazabilidad, no requisitos aprobados ni sustitutos de contratos históricos.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - ID
     - Comportamiento recuperado
     - Origen y verificación
   * - REC-01
     - Conservar página pendiente ante error de catálogo
     - :doc:`/analysis/catalog`; F-01
   * - REC-02
     - Recuperar consulta vigente al renovar sesión
     - :doc:`/analysis/catalog`; F-02
   * - REC-03
     - Distinguir inventario desconocido, vacío y conocido
     - :doc:`/architecture/ts-proxy`; T06/T07 candidato
   * - REC-04
     - No publicar resultado de rango contradictorio
     - :doc:`/architecture/duration`; H04/H12/H13 candidato
   * - REC-05
     - Preservar propietario sucesor ante admisión antigua
     - :doc:`/architecture/session-race`; F04 candidato
   * - REC-06
     - Rechazar actualización sin autoridad vigente
     - :doc:`/architecture/desktop-delta`; D04 candidato

SK05, AT03, AT04 y AS01–AS03 son caracterizaciones que requieren adjudicar expectativas; no se presentan como nuevos requisitos aprobados.

Requisito arquitectónico autorizado del TO-BE
=============================================

**XPR-REQ-TOBE-ROKU-AUTONOMY**: el canal autentica, consulta el catálogo y
reproduce contenido compatible mediante la red disponible en el Roku.
Durante la reproducción no requiere computadora externa, IP privada
fija, Bridge, FFmpeg ni Installer. El registro estructurado
roku-operational-autonomy.json conserva la decisión, sus cinco criterios
y los vínculos con C05 y C06. La autorización no constituye aceptación.
