.. _xpr-architecture-target-architecture-and-evolution:

==================================
Evolución arquitectónica candidata
==================================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

No existe una nueva arquitectura objetivo aprobada en esta actividad. Se documentan diferencias cualificadas o reportadas y su disposición.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Cambio
     - Perspectiva
     - Resultado y límite
   * - T06/T07
     - Candidato W01 inc-0015
     - Primera PMT válida publica cero/una/múltiples pistas; T10 no acredita entrega
   * - H04/H12/H13
     - Candidato W01 inc-0015
     - Rechaza ETag contradictorios visibles; H11 no recupera colapsos
   * - SK/AT/AS
     - Caracterización W01 inc-0016
     - 58 observaciones; no cambia políticas ni interfaces
   * - D04/F04
     - Candidato W02 inc-0014
     - Validación de paquete con autoridad de prueba y control de época legacy
   * - D04 adicional
     - Reportado W02 inc-0015
     - Limpieza de provisional; fuente no recibida
   * - AP/X02
     - Candidato experimental W03 inc-0013
     - Parche de tres fuentes no aplicado; esquema de permisos pendiente

Se conservan las fuentes y pruebas originales. Dirección debe adjudicar cualquier objetivo, integración o promoción. Véase :doc:`/quality/qualification-register`.

Fuentes PlantUML candidatas: ``diagrams/ts-inventory-candidate.puml`` y ``diagrams/legacy-admission-candidate.puml``. Render pendiente; no sustituyen las figuras históricas.

Fuentes PlantUML pendientes de render: ``diagrams/etag-candidate.puml``, ``diagrams/update-admission-candidate.puml``.

Las cuatro correcciones implementadas se describen además en los flujos
versionados de :doc:`current-flows-persistence-and-operations`; no se
clasifican como objetivos futuros no implementados.
