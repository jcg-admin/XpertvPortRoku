.. _xpr-analysis-behavior-models:

=========================
Modelos de comportamiento
=========================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Se separan estados del dominio, vigencia de una ejecución, observaciones y resultados de verificación. Una respuesta HTTP satisfactoria no prueba propiedad ni entrega.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Concepto
     - Transición o condición
     - Evidencia y frontera
   * - Sesión de acceso
     - Validación local → renovación o error
     - :doc:`/analysis/catalog`; validez remota no demostrada
   * - Intento de reproducción
     - Solicitud → reproducción, fallback o cancelación
     - :doc:`/architecture/player-integration`; SK05/AT04 caracterizaciones
   * - Inventario
     - Desconocido → observado vacío/una/múltiples pistas
     - :doc:`/architecture/ts-proxy`; T06/T07 candidatos
   * - Propiedad del productor
     - Activo → retirado o sustituido
     - :doc:`/architecture/session-race`; F04 candidato
   * - Actualización
     - Seleccionada → verificada o rechazada → publicación condicionada
     - :doc:`/architecture/desktop-delta`; inc-0015 solo reportado

Los estados exactos de implementación y los escenarios de excepción se describen en arquitectura y requisitos. No se inventan transiciones para completar un modelo.
