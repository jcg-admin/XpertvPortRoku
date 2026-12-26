C06: origen de segmentos, errores Live y observación
====================================================

XPR-TSK-ASIS-C06-01 · XPR-PBI-ASIS-C06 · XPR-REQ-TOBE-ROKU-AUTONOMY

Los casos ejecutan ManifestProxy y el callback real de VideoPlayer en
el perfil fuente reconstruido de 0005. Los cambios son overlays de
ingeniería comprobados juntos, no cambios al ZIP distribuido.

* Segmentos HLS: la ventana de loopback devolvía referencias relativas
  sin resolver. La prueba distingue origen primario, alterno y un
  segmento absoluto que ya funcionaba. Se conserva la autoridad de cada
  segmento al cambiar de origen y no se copia el query del manifiesto.
  Una referencia que no se puede resolver no cambia la ventana vigente.
  RED 4 PASS/5 FAIL, GREEN 9 PASS. Alcance: URI de segmentos resolubles
  respecto al origen solicitado; no acredita redirecciones, etiquetas
  de medios con URI embebida ni transporte en Roku.
* Estado Live: no consumir el siguiente origen por un error encolado
  si el nodo vigente ya no informa ese estado. El error vigente aún
  consume el alterno y conserva sus cabeceras. RED 6 PASS/2 FAIL, GREEN
  8 PASS. No discrimina eventos viejos cuyo estado coincide ni prueba
  que este defecto causó la interrupción física.
* Monitor offline: las marcas LAB de cambio de intento u ocultamiento
  separan las ventanas de posición cuando se observan en tiempo de
  recepción. 73 pruebas del ejecutor offline. No presupone marcas en
  el perfil productivo ni cambia el veredicto físico.
* Desktop: el validador local del arnés ACL deja en REVIEW JSON con
  claves repetidas incluso en objetos anidados. Dos mutaciones fallaban
  antes; las 8 pruebas portables pasan. No se reemitió el kit de
  Dirección ni se ejecutó Windows. Se conserva la comparación estricta
  y la discrepancia nativa auto_inherited permanece en REVIEW.

Compilador BrighterScript 0.73.9 sin diagnósticos; ver
parallel-source-replay.json para los blobs y resultados. Se preservan
los controles HLS 35/35 y la comparación Live/VOD 15/15 como poblaciones
separadas. 0005 sigue vigente sin transferir resultados de laboratorio;
continúan abiertos la continuidad audiovisual física, VOD, Home y
autonomía. No se ejecutó BLD07, OTA, instalación ni publicación remota.

Verificación adicional del transporte de segmentos
---------------------------------------------------

Con dos servidores HTTP de loopback en puertos distintos, la referencia
anterior se resolvió al proxy y produjo HTTP 404. Con la corrección,
llegó al origen con el query propio del segmento y devolvió HTTP 200
con los bytes exactos del TS sintético previsto. Consulta
live-segment-origin-http.json. Python sirve y solicita por HTTP; la
playlist es salida de BrightScript productivo.

Una URI sin extensión declarada con EXTINF no se interpretaba como un
segmento. Con secuencia explícita se verificaron tres regresiones:
preservar la URI opaca, respetar mayúsculas y conservar el número de
segmentos admitidos. Antes del overlay opaco fallaban las tres;
combinado 12/12, sin cambiar el perfil distribuido.
