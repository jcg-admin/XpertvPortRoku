Continuidad residual AS-IS: R03
===============================

Control ``XPR-COORD-W01-ASIS-0002``, tarea ``XPR-TSK-ASIS-R03-03``.

La responsabilidad del listener, cliente actual, sucesor y upstream no termina en el mismo instante. P4/P5/P6 permiten localizar transferencias lógicas, no finalización física. No se amplía la población sólo para aumentar cobertura nominal.

.. list-table:: Matriz de evidencia y oráculos residuales
   :header-rows: 1
   :widths: 20 30 25 25

   * - Transición / evidencia
     - Observación conservada
     - Oráculo propuesto
     - Evidencia adicional
   * - Listener (TS-01, TS-02)
     - RunTsProxy posee listener loopback; P5 cierra listener al terminar en tres trazas.
     - Registrar creación/cierre solicitado por identidad del listener, no sólo ready final.
     - Doble con contador de cierre y puerto lógico; confirmación nativa separada.
   * - Cliente atendido / sucesor (TS-01, TS-02, TS-04)
     - PendingProxyClient devuelve candidato válido o cierra rechazado; P5 sirve y cierra sucesor en camino normal, no observa cierre de sucesor con stop inyectado.
     - Registrar propietario antes/después de retorno, solicitud de cierre de cada identidad, no asumir liberación.
     - Doble de préstamo de recurso con terminales independientes: sucesor devuelto, consumidor servido, cierre solicitado. No afirmar fuga.
   * - Origen / envío parcial (TS-04, TS-06)
     - P4 consume 564 en tres escenarios, acepta 188/188/564; upstreamClosed true; sucesor distingue sustitución de fallo parcial.
     - Contadores independientes de consumo, aceptación y cierre upstream; distinguir sendFailed de motivo y retorno.
     - Doble de transporte con identificador de operación y confirmación simulada separada; nunca entrega real.
   * - PMT e inventario (TS-05, TS-06)
     - P2 consume 1128/acepta 564; segunda observación PMT precede al rechazo de envío. P1 188/0.
     - Correlacionar publicación con paquete procesado, aceptación y entrega (tres oráculos).
     - Doble con secuencia de publicación y aceptación parcial; no repetir P1/P2, prueba nueva sólo con acuse independiente.
   * - STOP y notificaciones (TS-02, TS-03)
     - P6 error vacío vigente retira Task, invalidación y PlayUrl; ready=false no. P5 error vacío en todos los caminos.
     - Registrar petición STOP, retiro de referencia, fin del bucle, cierre por identidad, observación nativa y entrega separadas.
     - Finalización y causalidad de evento requieren SceneGraph/sockets; no convertir doble en evidencia nativa.

Pruebas nuevas propuestas con dobles, sin red; obligaciones de finalización nativa conservadas como dependencia específica.

Los resultados son conciliación documental; no constituyen aceptación ni cualificación nativa.
