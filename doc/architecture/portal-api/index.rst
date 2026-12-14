Portal API, External Services and Session Lifecycle
===================================================

:Estado: AS-IS recuperado y obligaciones candidatas; sin aprobación productiva.
:Responsable: XPR-COORD-01.
:Fuente congelada: ``ecbfdcffce8c2dc768519044351fabb5b9b2e40a``.

Línea NET-01–NET-09 de Coordinación. No amplía Assignments ni Ownership.
Separa el Portal de control, OTA del kit, resolución SLB, medios/CDN, imágenes,
sondas y Bridge local. Los hosts del fallback no constituyen un inventario
operativo completo. Ninguna conexión externa fue efectuada.

.. toctree::
   :maxdepth: 1

   external-destinations
   configuration
   host-selection
   ota-session
   diagrams

Vistas relacionadas: :doc:`/analysis/portal-operations`,
:doc:`/analysis/portal-session`, :doc:`/requirements/portal-trust`,
:doc:`/quality/portal-contracts`. Se preservan :doc:`/architecture/network`,
:doc:`/architecture/ota` y :doc:`/architecture/transports` como antecedentes.
El inventario verificable y la matriz de control se encuentran en
``.agents/workspace/portal-api/runs/coord-portal-consolidation/``. Las decisiones institucionales
sobre seguridad, protocolos, restauración y autorización siguen reservadas.

Evolución 0.2.0
----------------

Las siete obligaciones de evolución pertenecen a XPR-COORD-01.
Se amplían las caracterizaciones de NET-02/04/05/06/07/08 y la procedencia
NET-01, con NET-09 actualizado en fuente. La matriz de control versionada
se conserva en ``.agents/workspace/portal-api/runs/coord-portal-evolution``. No hay despachos
nuevos, cambios de producto ni nueva autoridad; las obligaciones
SEM-01–SEM-05 se concilian en versión 0.3.0 y permanecen abiertas.
