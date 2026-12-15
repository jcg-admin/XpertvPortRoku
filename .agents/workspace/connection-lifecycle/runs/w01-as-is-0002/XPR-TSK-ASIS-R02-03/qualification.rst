Continuidad residual AS-IS: R02
===============================

Control ``XPR-COORD-W01-ASIS-0002``, tarea ``XPR-TSK-ASIS-R02-03``.

Las guardas de nodo/generación no cubren por sí solas identidad de operación, destino capturado, propiedad remota ni vigencia del evento playing. El retiro sin SID constituye un caso distinto de stop explícito. D02 se conserva contra su revisión privada; no se extrapola su C#.

.. list-table:: Matriz de evidencia y oráculos residuales
   :header-rows: 1
   :widths: 20 30 25 25

   * - Transición / evidencia
     - Observación conservada
     - Oráculo propuesto
     - Evidencia adicional
   * - Resultado positivo tardío (BR-01, BR-02, D02-F01, D02-F03, D02-F05, SEM-01, SEM-04)
     - B1 rechaza nodo o generación ajenos; B2 admite positivo posterior a error vigente; Desktop documenta HTTP 200 retenido y lectura antes/después de comprobación SID.
     - Registrar operación, propietario, generación, identidad del resultado y efecto admitido; separar llegada HTTP de callback y PlayUrl.
     - Dobles con cola de resultado positiva retenida, retiro A, B vigente o retirado; sin HTTP. No decidir deduplicación.
   * - Host cambiado después de captura (BR-01, BR-03, D02-F01, D02-F02, SEM-01, SEM-02)
     - TryStartVodViaBridge captura host; resultado vigente copia bridgeHost del nodo; StopPcBridge toma bridgeSessionHost o carga configuración si vacío.
     - Contrastar host capturado H1, configuración H2, destino del stop con SID conocido y sin host capturado.
     - Arnés con dos valores sintéticos H1/H2 y registro de destino sin red; no unificar SID entre hosts.
   * - Retiro antes de conocer SID (BR-03, BR-06, D02-F01, D02-F02, D02-F04, D02-F06, SEM-05)
     - RetireVodSelection solicita STOP local y sólo StopPcBridge si SID no vacío; Desktop caracteriza stop sin SID como potencial retiro del propietario vigente, no identidad.
     - Contabilizar STOP, llamada remota solicitada (cero en retiro sin SID), retiro local, confirmación remota separada.
     - Dobles de Task y registro de invocación; finalización remota requiere otro medio. No enviar stop sin SID como solución.
   * - Playing ajeno después de fallback (BR-04, BR-05, BR-06, D02-F03, SEM-01, SEM-02, SEM-04, SEM-05)
     - B3: positivo retirado no aumenta lanzamientos (2); playing ajeno inyectado consume seek 31; S1/S2 distinguen timer retirado.
     - Separar seek transferido, pendiente, escritura y confirmación; comprobar nodo que origina evento y efecto sobre video actual.
     - Propuesta: propietario nuevo, evento retenido y seek centinela, registrar escritura; no repetir B3 ni afirmar scheduler nativo.

Experimentos nuevos sólo propuestos, no ejecutados: host/retirada sin SID con dobles sin red, cola causal de resultados; B3 ya caracteriza la inyección playing.

Los resultados son conciliación documental; no constituyen aceptación ni cualificación nativa.
