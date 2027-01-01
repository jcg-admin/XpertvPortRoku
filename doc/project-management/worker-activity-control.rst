.. _xpr-worker-activity-control:

========================
Control de los Workers
========================

:Versión: 1.0.0
:Estado: instantánea histórica de Coordinación; actividades identificadas,
         no despachadas en el corte registrado.
:Responsabilidad: controlar recepción, dependencias y concurrencia sin modificar Assignment.

Fuente estructurada: ``research/runs/coord-activity-control/worker-control.json``.
En esta instantánea la revisión activa era coord-0031 y no se observaba
ejecución remota de los Workers. Una incorporación candidata no equivalía
a integración activa. Las fronteras siguientes conservan el backlog de
aquel corte; no son instrucciones ni restricciones del despacho vigente.

Consulta :doc:`agent-coordination` y :doc:`governance` para la asignación
actual por roles y ownership. El backlog operativo se mantiene en
`modular-refinement.json <planning/backlog/modular-refinement.json>`_ y
los despachos y resultados por corte en :doc:`execution-register`.
Esta instantánea no sustituye dichos registros ni modifica los
Assignments originales.

XPR-WORKER-01
-------------

Assignment ``XPR-W01-A0001``; unidades R01, R02, R03, R04, R05.
Última entrega reportada: inc-0016; incorporada al candidato: inc-0016.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - ID
     - Prioridad
     - Frontera
     - Criterio
     - Dependencia
   * - RKU-01
     - P0
     - SK05: procedencia del evento playing y restauración de intención
     - Contrato discriminante sobre intento y seek; no imponer nueva interfaz
     - Adjudicación si cambia interfaz o política
   * - RKU-02
     - P0
     - AT03/AT04: coherencia de campos e idempotencia ready
     - Caracterización de combinaciones y duplicados; distinguir alcanzabilidad nativa
     - Adjudicación de contrato transversal
   * - RKU-03
     - P1
     - AS01–AS03: continuidad de selección
     - Identidad de pista vs ordinal/PID y sustitución de productor
     - No cambiar política sin adjudicación
   * - RKU-04
     - P1
     - AT05/T10: procesamiento vs entrega
     - Evidencia delimitada de transporte; no declarar entrega nativa
     - Roku físico no autorizado

XPR-WORKER-02
-------------

Assignment ``XPR-W02-A0001``; unidades D01, D02, D03, D04, D05.
Última entrega reportada: inc-0015; incorporada al candidato: inc-0014.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - ID
     - Prioridad
     - Frontera
     - Criterio
     - Dependencia
   * - DSK-01
     - P0
     - D04: custodia inc-0015 y retiro de provisional
     - Delta auténtico, siete identidades C# y dos transiciones
     - Publicación retenida; revisión de Dirección
   * - DSK-02
     - P0
     - A03: consumo exacto DEFLATE net48
     - Oráculo independiente y fixtures válidos/invalidos
     - No adoptar alternativa que rechaza streams válidos
   * - DSK-03
     - P1
     - A02: respuesta legacy retenida
     - Contrato de observación de SID y propiedad sin cambiar sucesor
     - Adjudicar vigencia de respuesta
   * - DSK-04
     - P1
     - A04/A05: construcción y STA
     - Identidades y controles portables; PE/Channel.zip/Windows sujetos a autoridad
     - Construcción de distribución y Windows no autorizados

XPR-WORKER-03
-------------

Assignment ``XPR-W03-A0001``; unidades Q01, Q02, Q03.
Última entrega reportada: inc-0013; incorporada al candidato: inc-0013.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - ID
     - Prioridad
     - Frontera
     - Criterio
     - Dependencia
   * - BLD-01
     - P0
     - AP01–AP05: duplicados y permisos por operación
     - Candidato y oráculos separados; no instalar
     - Esquema de permisos pendiente de Dirección
   * - BLD-02
     - P0
     - A03/A06: TOCTOU y receptor X02
     - Cualificar candidato de tres fuentes; pruebas discriminantes nuevas
     - Parche no activado
   * - BLD-03
     - P1
     - A04/A05: seis avisos y 37 distribuciones
     - Inventario de originales y licencias; no inferir aprobación
     - Adquisiciones/redistribución según autoridad
   * - BLD-04
     - P1
     - Sphinx/Furo/PlantUML
     - Cualificación de herramientas y render reproducible
     - Dependencias X02; no instalar sin autoridad

Coordinación y concurrencia en el corte histórico
-------------------------------------------------

* Cada Worker conserva su padre local y su Ownership original. Las nuevas
  rutas documentales se registran como correspondencias, no como una
  ampliación de permisos ni una orden de cambio de base.
* Coordinación recibe el delta contra su padre auténtico; valida rutas,
  preimágenes y postimágenes antes de conciliar cambios documentales.
* Las modificaciones de una ruta antigua se aplican por conciliación de
  tres vías sobre su destino, preservando el delta original. Un conflicto
  de significado o de código no se resuelve con sustitución silenciosa.
* Las autoridades compartidas, los índices, los diagramas transversales y
  la política BLD07 se reservan a Coordinación y a Dirección según alcance.
* En esa etapa no se enviaban instrucciones. La espera de una adjudicación
  no paralizaba otras actividades independientes.
