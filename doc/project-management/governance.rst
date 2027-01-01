.. _xpr-project-management-governance:

========================
Gobernanza y autoridades
========================

:Estado: Continuidad operativa vigente; no constituye aprobación de producto.
:Base histórica del corte de organización: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Las reglas Git existentes se preservan en :doc:`/standards/governance-detail` y :doc:`/project-management/repository-management-detail`. La antigua sesión XPR-COORD-01-continuity restringía push, PR y escrituras remotas. Esa restricción se conserva como antecedente; la operación Git y PR actual se limita a los carriles, revisiones y destinos adjudicados por Dirección, conforme a :doc:`/engineering/ci-cd`. No concede autorización general ni activa el publicador protegido.

Separar recepción técnica, integración local, autorización independiente y promoción. No convertir un SHA-256 calculado localmente en autorización. Los registros históricos permanecen recuperables. Véase :doc:`/standards/workspace-evolution-detail`.

Continuidad operativa vigente
-----------------------------

Dirección mantiene autorizada la ejecución dentro del alcance aprobado.
Después de cada entrega, conservar el corte y su evidencia; evaluar la
totalidad de requisitos en la RTM existente, adjudicar las brechas, ordenar
el backlog y despachar de inmediato los trabajos independientes. Integrar,
revisar y verificar cada incremento antes de construir el siguiente. Un
LAB es un punto de control, no el cierre del proyecto.

Priorizar P0 funcionales y refactorizaciones demostrables. Separar
propiedad de archivos y revisión independiente; cuando falte un recurso,
registrar el impedimento y continuar los demás frentes. Usar los perfiles y
registros existentes, sin un segundo tablero ni autorizaciones rutinarias.
Las revisiones efectivas y sus OID se documentan en
:doc:`execution-register` y :doc:`/requirements/traceability`.

La trazabilidad distingue los estados siguientes sin reinterpretar los
registros históricos ni cambiar automáticamente sus decisiones:

.. list-table:: Estados de cumplimiento
   :header-rows: 1
   :widths: 28 65

   * - Estado
     - Significado
   * - PENDING
     - Falta implementación.
   * - IN_PROGRESS
     - Trabajo activo con responsable.
   * - PARTIALLY_IMPLEMENTED
     - Sólo una parte del criterio está implementada.
   * - IMPLEMENTED
     - Implementación terminada, pendiente de verificar.
   * - TECHNICALLY_VERIFIED
     - Controles técnicos del corte exacto satisfactorios.
   * - PHYSICAL_QUALIFICATION_PENDING
     - Falta comprobación en dispositivo físico.
   * - PHYSICALLY_QUALIFIED
     - Evidencia física satisfactoria del corte identificado.
   * - ACCEPTED
     - Aceptación específica otorgada por la autoridad competente.
   * - BLOCKED
     - Impedimento concreto, limitado a las tareas dependientes.
   * - FAILED
     - Una verificación identificada incumplió el criterio.

Compilar, construir, publicar Git, integrar, instalar, cualificar, aceptar
y liberar son decisiones distintas. Conservar G01/G02, ascendencia,
revisión y controles de promoción. Los bundles son contingencia cuando el
transporte autenticado no está disponible; ninguna evidencia local concede
instalación o liberación estable. No exponer credenciales ni capturas
privadas. Las decisiones reservadas se escalan sólo si son indispensables.
