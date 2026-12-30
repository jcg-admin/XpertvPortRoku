.. _xpr-requirements-business-requirements:

==================================
Requisitos de negocio recuperables
==================================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Los objetivos O1–O3 tienen autoridad técnica en :doc:`/business/objectives-detail`. No se han identificado requisitos de negocio aprobados independientes ni validación de interesados.

Se preservan las necesidades inferidas en :doc:`/business/stakeholders-and-needs`. No se convierte una función de la fuente en requisito comercial por inferencia.

Necesidad de operación autorizada
---------------------------------

La decisión de Dirección sobre autonomía se conserva como requisito
arquitectónico TO-BE, no como requisito comercial nuevo:
``XPR-REQ-TOBE-ROKU-AUTONOMY`` en
:doc:`/requirements/functional-requirements`. Se vincula a O1 y los
casos UC-01 y UC-02 ya existentes. El criterio observable incluye
catálogo, reproducción compatible, avance y audio sin dependencia
Desktop; no promete reproducción universal en un dispositivo HD.

La implementación del Modelo B y sus controles CI contribuyen a O2
y O3; su admisión no acredita esos resultados de operación. La
validación de interesados y la aceptación del producto se mantienen
separadas.
