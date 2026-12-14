Integración continua y cualificación entre Workers
==================================================

:Versión: 0.1.1
:Identificador: XPR-LL-0001


XPR-LL-0001, versión inicial 0.1.0, adaptación de TTQA. Dirección autorizó la
aplicación operativa mediante XPR-COORD-01 1.1.0. El original se conserva
sin modificar en ``.agents/workspace/connection-lifecycle/runs/coord-0003/``; SHA-256:
``c73ef0e76d856acb7aa56587c731a63c656a2e253097659b802efe58233e7a04``.

Mantener la arquitectura Manager–Worker, los checkpoints locales y el
procesamiento continuo de lotes; recibir e integrar sin esperar todas las
entregas. Registrar origen histórico, padre local y revisión integrada
como identidades distintas. La recepción no equivale a aceptación.

Quality Gates complementarios
-----------------------------

* QG01: recepción contractual y preservación del original.
* QG02: recuperación Git, modos, contenido y Ownership.
* QG03: comportamiento local con pruebas discriminantes por nivel.
* QG04: integración real de las interfaces compartidas.
* QG05: regresión de la combinación y actualización de documentación.
* QG06: integración recuperable con genealogía y manifiesto.
* QG07: cualificación por artefacto y plataforma; conservar L, N y CC.

Los modelos Python, transporte local, inspección estática y los runtimes
nativos son evidencia distinta. No promover candidatos por un merge limpio.
X01 permanece pendiente de pruebas combinadas del cliente y puente real;
X02 bloquea el aprovisionamiento. La aplicación de la lección aún no está
completamente demostrada mientras no se ejecute una dependencia real
sobre la revisión combinada. El estado provisional no sustituye la base
histórica ni autoriza publicación de código o artefactos de distribución.
