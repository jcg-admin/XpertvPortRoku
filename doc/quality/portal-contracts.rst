NET-08 — Contratos de comunicación simulada
===========================================

:Estado: AS-IS recuperado y obligaciones candidatas; sin aprobación productiva.
:Responsable: XPR-COORD-01.
:Fuente congelada: ``ecbfdcffce8c2dc768519044351fabb5b9b2e40a``.

22/22 contratos satisfactorios de caracterización aislada en brs 0.45.0.
El programa ``portal-contracts.py`` extrae rutinas de la revisión fijada;
``portal-results.json`` registra fuentes, locadores, huellas y sustituciones.
``portal-expected.json`` conserva oráculos, ``portal-lab.brs`` el programa
resultante y ``portal-execution.*`` la evidencia de ejecución. No es un
servidor real: los dobles reemplazan transporte, registry, kit, criptografía
según alcance, espera y señalización. No se ejecutan conexiones externas.

.. list-table:: Población comprobada
   :header-rows: 1
   :widths: 26 74

   * - Identificadores
     - Alcance
   * - NET08-01–08
     - Fallback, sustitución por kit, preferencia, orden, deduplicación,
       rutas alternativas, ausencia de operación y ruta base.
   * - NET08-09–11
     - Condición local de sesión y coincidencia de marcador.
   * - NET08-12–17
     - HTTP 200 lexical, JSON malformado, guardado de preferencia, seis
       timeouts, failover, ausencia de destinos y rechazo HTTP.
   * - NET08-18–22
     - Señal de renovación permitida o denegada por doble, decodificación
       simulada, contenido vacío y predicado LicenseGone.

Se caracteriza el comportamiento recuperado, no se afirma conformidad de
cada comportamiento con un requisito. Los errores de parseo provocados
por fixtures malformados son intencionales. Pendientes: prueba de servidor
local completo si se autoriza, TLS/DNS, callbacks nativos, renovación
completa, cambio de kit, CodecProbe y OTA. No se acredita seguridad integral
ni disponibilidad de dominios externos.

Evolución 0.2.0 — Poblaciones independientes
--------------------------------------------

Se preservan los 22 contratos históricos. La nueva población comprende
E01–E31 (configuración, transporte, renovación y OTA) y E32–E38 (sonda e
imágenes), 38/38 observaciones con rutinas recuperadas y dobles. M01–M16
son contratos de un modelo abstracto independiente, no pruebas adicionales
del código productivo. Se conserva cada población, oráculo, fuente extraída,
programa, salida bruta y resultado; ``.agents/workspace/portal-api/runs/coord-portal-evolution``.
Los resultados satisfactorios confirman caracterizaciones, incluyendo
comportamientos indeseables; no implican conformidad productiva.
No se ejecutó red externa, OTA real, cifrado real ni SceneGraph nativo.
