NET-03 — Operaciones y consumidores
===================================

:Estado: AS-IS recuperado y obligaciones candidatas; sin aprobación productiva.
:Responsable: XPR-COORD-01.
:Fuente congelada: ``ecbfdcffce8c2dc768519044351fabb5b9b2e40a``.

Catálogo lógico de llamadas efectivas a ``Api_OpTask``. Los nombres de
operación no se equiparan a rutas URL fijas: la ruta procede del kit.

* MainScene (``components/29bd4.brs``): ``snToken`` y ``active``;
  registro y activación de sesión.
* HomeScreen (``components/17c82.brs``): ``columns``, ``filter``,
  ``channels``, ``itemData`` y ``search``; catálogo, filtrado,
  canales, detalle y búsqueda.
* VideoPlayer (``components/5ac93.brs``): ``slbInfo``, ``playVod``,
  ``playVodEp``, ``startPlayLive``; las dos variantes VOD se seleccionan
  dinámicamente. La ruta live incluye reintento de licencia con columna 0.
* CodecProbe (``components/Tasks/CodecProbeTask.brs``): ``ProbeOp`` consume
  ``slbInfo``, ``itemData`` y una operación VOD seleccionada dinámicamente.
  Su transporte aplica una política distinta de ``XuperTask``.

Once operaciones lógicas identificadas en la ruta principal. ``vodRows``
tiene una alternativa de ruta en el constructor; ello no acredita un
consumidor efectivo de esa operación. Los puntos de llamada exactos, incluido
el marcado de argumentos dinámicos, están en ``net-inventory.json``.
Los destinos multimedia se resuelven después de las operaciones del Portal;
no se verificó tráfico, catálogo ni derechos de acceso externos.
