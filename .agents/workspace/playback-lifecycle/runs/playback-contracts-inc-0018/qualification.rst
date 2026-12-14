Sustitución durante el envío parcial (RKU-04-P3)
================================================

Padre: ``cca24c246f7980c19be9d64c715532a2c3b07893``.
Se reutiliza el arnés de transporte acreditado, sin repetir P1 o P2.
Se incorporan las rutinas vigentes ValidProxyRequest y PendingProxyClient.
La lectura de cabeceras, la aceptación y el envío son dobles explícitos.
La disponibilidad del cliente sucesor se inyecta tras el primer envío
parcial de 188 bytes. El mismo bloque de 564 bytes alimenta ambos casos.

* P3-valid: 564 consumidos, 188 aceptados; retorna sucesor, inventario
  presente, petición pendiente válida y sendFailed verdadero.
* P3-retired: 564 consumidos y aceptados, candidato cerrado, ningún
  sucesor retornado, petición pendiente vacía y sendFailed falso.

El valor sendFailed no distingue por sí solo una sustitución válida de
un error: el retorno del sucesor es otra dimensión del resultado.
No se acredita que el consumidor haya recibido una notificación de error
ni que los bytes hayan llegado por red. No se modifica producción.

Siguiente operación RKU-04: correlación entre retiro, retorno y error
observado por el consumidor. No se modifica BLD07 ni su autoridad.
