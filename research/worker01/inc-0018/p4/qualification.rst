RKU-04-P4: frontera de notificación
==================================

Se ejecutó ServeClient con tres caminos de retorno discriminantes. El
sucesor válido retorna tras aceptar 188 bytes; el fallo del segundo envío
retorna invalid tras aceptar 188; el fin normal retorna invalid tras
aceptar 564. Los tres consumen 564 bytes, cierran el upstream y conservan
el inventario observable y el campo error vacío. El valor sendFailed es
verdadero en los primeros dos casos y falso en el tercero.

La inspección del archivo productivo identifica dos asignaciones directas
a m.top.error: url_no_http y bind_failed, previas al servicio de clientes.
La ausencia de una asignación en los caminos ensayados no implica ausencia
de otros mecanismos nativos de notificación. No se ejecutó RunTsProxy
completo ni SceneGraph, y no se afirma entrega por red. Se mantiene como
caracterización, sin RED productivo ni cambio unilateral de interfaz.

El primer control de identidad detectó la sustitución histórica de
roByteArray por arreglo en StreamAndPatch; se explicitó y verificó esa
única transformación de la rutina. ServeClient y las demás rutinas
indicadas en source.json se incorporaron sin cambios.
