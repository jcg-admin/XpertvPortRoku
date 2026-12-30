.. _xpr-analysis-system-context:

====================
Contexto del sistema
====================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Perspectiva del problema: el usuario solicita contenidos y reproducción; los servicios externos proveen datos y medios. El operador prepara el canal y el puente opcional. No se describen llamadas internas en este modelo.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Frontera
     - Intercambio observable
     - Fuente
   * - Usuario / canal
     - Selección, navegación, reproducción y cancelación
     - :doc:`/architecture/flows-detail`
   * - Canal / portal
     - Sesión y catálogo
     - :doc:`/architecture/network`
   * - Canal / origen
     - Listas, medios y resultados de transporte
     - :doc:`/architecture/media`
   * - Canal / puente opcional
     - Solicitud de reproducción y entrega HLS
     - :doc:`/architecture/upstream`
   * - Operador / instalación
     - Selección de paquete y destino
     - :doc:`/requirements/installer-contracts`

No se acredita un túnel genérico ni acceso a servicios reales. La vista de componentes existente se conserva en :doc:`/project-management/succession/baseline`.

Fuente PlantUML candidata: ``diagrams/system-context.puml``. Render pendiente; no se declara SVG generado.

Frontera actual del canal (Modelo B)
-----------------------------------

En ``bb6163d95589e973b64990cfd47fb166c1a6cde4``, el código anfitrión
vive en ``xupertv-app/src``; ``BootstrapScene`` carga una
``ComponentLibrary`` desde ``pkg:/lib/xupertv-lib.zip`` y activa
``LibraryRoot``, cuyo código pertenece a ``xupertv-lib/src``.
Anfitrión y biblioteca son una frontera de composición dentro de un
solo canal instalable; la biblioteca no es un servicio remoto.

El Portal y los orígenes de medios permanecen fuera de esa frontera.
Bridge es complementario para rutas no nativas, no una dependencia
del recorrido autónomo compatible. El motor experimental de
``research/media`` se evalúa en Linux y no integra el canal ni
sustituye la capacidad de decodificación observada en Roku.

El modelo plano de desarrollo conserva una entrada MainScene para
reproducción sintética de escenarios; no demuestra la carga local de
ComponentLibrary en el dispositivo. El modelo histórico anterior y su
diagrama se conservan como evidencia, no como descripción exclusiva
del producto vigente.
