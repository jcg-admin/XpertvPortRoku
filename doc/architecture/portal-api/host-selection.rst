NET-04 — Selección y recuperación de servidores
===============================================

:Estado: AS-IS recuperado y obligaciones candidatas; sin aprobación productiva.
:Responsable: XPR-COORD-01.
:Fuente congelada: ``ecbfdcffce8c2dc768519044351fabb5b9b2e40a``.

El constructor ``Api_BuildPortalUrls`` (``a7f19.brs:90–134``) ordena el
preferido si pertenece a la lista, luego el host base y finalmente el
resto sin duplicados; recorre rutas y hosts generando HTTPS. Para ciertas
operaciones agrega una ruta alternativa. Agrega al final una alternativa HTTP
para el primer host/ruta. Esta descripción AS-IS no autoriza su utilización.

``XuperTask`` (``components/Tasks/9c751.brs``) ejecuta POST asíncrono con
certificados configurados. Límite de seis intentos; espera de 20 s cuando
hay una URL y 11 s por intento cuando hay varias. Un timeout cancela el
intento. El límite puede dejar hosts o rutas posteriores sin intentar.
Los 11/20 s son valores de espera de código, no tiempos máximos reales de
una operación completa. No se acredita negociación TLS ni cancelación
nativa mediante los dobles.

La condición de aceptación de transporte es HTTP 200 y texto recortado que
empieza por ``{``. El éxito en un intento posterior puede guardar la
preferencia antes de la validación semántica de ``Api_ParseOp``. NET08-12 y
NET08-13 reproducen el desacoplamiento con JSON malformado. NET08-14
reproduce el tope de seis timeouts. El parseo posterior no reanuda la lista.
No se afirma que un servidor real devuelva tales respuestas.

``ProbeOp`` aplica hasta cuatro intentos de 6500 ms, parsea JSON antes de
guardar preferencia y valida el código después. No utiliza la misma
secuencia de renovación de ``Api_ParseOp``. Es inspección estática, no
cualificación experimental de la sonda. NET-RQ-02 y NET-RQ-06 permanecen
candidatos; no se ha cambiado ninguna política de reintento.
