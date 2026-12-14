X03 — Propuestas explícitas de cambios reservados
================================================

Destinatario: XPR-COORD-01. No aplicar este documento como parche automático.
Las preimágenes completas (modo, blob y SHA-256) están en
intake-preimages.json; cotejadas con el manifiesto de xpr-integrated-0004.
No se modificaron los archivos reservados ni se autoriza un nuevo binding.

P01 — source/19d6e.brs (preimagen 1ed7ae87c44c881be147e6c7a473203b6c2d2c0d079c27b2d77de71e0f7ff44b)
-------------------------------------------------------------------------------------------------------

* PcBridge_DefaultHost: conservar valor legado, no usar como fallback de v1.
* PcBridge_LoadHost: conservar representación histórica para consumidores
  legacy; exponer mediante contrato adjudicado una configuración separada
  que distinga disabled, legacy unqualified y HTTPS candidate/enrolled.
  No inferir autenticación de la presencia de un esquema o un ping exitoso.
* PcBridge_SaveHost: hoy borra ambos esquemas y agrega puerto 8787 a
  valores sin dos puntos. Cambiar la persistencia del endpoint nuevo para
  preservar scheme, host y puerto explícito; validar autoridad canónica
  antes de guardar. No aceptar userinfo, rutas de API, query o fragmento
  como origen del Bridge. No convertir automáticamente registros bare-host
  ni puerto HTTPS. Rechazar entrada inválida sin alterar configuración previa.
  Mantener off como desactivación; invalidar contexto enrolled cuando cambia
  origen/instancia y nunca transferir credenciales al destino sucesor.
* No incorporar tokens a pc_bridge_host, texto de UI, URL o logs. La custodia
  y revocación necesitan decisión X03, no un campo inventado en Registry.
* Criterios: round trip HTTPS, off, legacy, cambio de puerto/host, IPv6
  conforme a política aprobada, error sin sobrescritura, ausencia de
  downgrade y de credencial reenviada. Probar migración y compatibilidad.

P02 — components/41e70.brs (preimagen 9bce865042b93da29a0f50ba71366d348c771aaa55735774f4a6a28c049c2d36)
---------------------------------------------------------------------------------------------------------

* OpenBridgeDialog: separar destino candidato HTTPS de configuración
  legacy, informar estado de confianza/enrollment sin mostrar secretos.
* OnBridgeDlgButton: actualmente guarda antes de comprobar. Para v1,
  validar y mantener entrada como candidata; publicar estado enrolled
  solo tras identidad de servidor, canal protegido y autorización aprobados.
  Desactivar retira ping y enrollment/credenciales según política X03.
* TestBridgeConnection: capturar origen y generación de prueba antes de
  despacho, retirar observador previo y mantener identidad de tarea.
  Conservar comprobación legacy como diagnóstico, no activación X01.
* OnBridgePingResult: actualmente lee res.ok y luego PcBridge_LoadHost()
  para mostrar el estado, sin validar nodo ni origen. Rechazar eventos de
  m.bridgePingTask retirada, generación anterior, host o instancia distintos.
  Mostrar únicamente el origen capturado y probado. Un ping legacy no
  acredita capacidad v1. Nunca atribuir éxito de A a B tras cambio de host.
* Criterios: entregar A tras seleccionar B, después de off, tras error de B;
  preservar B/desactivado. Positivo: evento vigente de mismo nodo/origen.
  Probar certificado CA no confiable, nombre distinto, redirección HTTP u
  otro origen, credencial revocada y epoch incorrecto; no enviar v1 ni
  credenciales en esos casos. Observar las solicitudes recibidas por un
  servidor sintético autorizado. Los tests de Video/HLS requieren además
  evidencia de manifiestos, segmentos y redirecciones nativas.

Dependencias de implementación
-----------------------------

W01 mantiene BridgeTask/Player; W02 servidor y autorización. Coordinación
conserva las dos rutas reservadas. Definir persistencia y API de enrollment,
compatibilidad y validación del destino antes de editar. Las propuestas
son requisitos de cambio con puntos de edición y criterios, no código
compilado. Ninguna modificación productiva fue aplicada.
