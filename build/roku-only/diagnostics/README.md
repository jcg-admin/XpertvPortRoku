# Diagnóstico nativo y Quality Gate de Roku-only

La referencia física sigue siendo Roku-only 0006 (2.0.56). El módulo
se compone exclusivamente como árbol de fuentes para verificación. No
se entrega ZIP ni perfil LAB y no se solicita otra prueba física.
El acta de Dirección de 0006 es parcial y no otorga aceptación C06.

## Uso previsto del módulo

En Ajustes → **Diagnóstico de conexión y reproducción**, el resumen
distingue red, autenticación, renovación, catálogo y reproducción. El
detalle muestra eventos relativos al reloj del dispositivo, estado y
posición, buffering, errores numéricos, descargas y la capacidad que
Roku declara para los formatos consultados. No asegura capacidad de
una fuente cuyo perfil no se ha identificado. Actualizar vuelve a
leer el estado en memoria; no solicita tráfico.

- Red: [ifDeviceInfo](https://developer.roku.com/dev/docs/ifdeviceinfo)
  y [roDeviceInfoEvent](https://developer.roku.com/dev/docs/rodeviceinfoevent)
  con eventos del sistema. El estado de Internet es el cacheado por
  Roku: no mide pérdida ICMP, no identifica al ISP y no llama a
  ForceInternetStatusCheck. Sólo se conserva tipo de enlace y estado.
- HTTP: se mide el intento existente hasta el evento, el error o la
  cancelación por timeout; la política discrepa entre transporte,
  timeout, HTTP y autorización sin cambiar el número de solicitudes.
  Una política de reintento para lecturas idempotentes se prueba con
  HTTP real; **no** se aplica al POST de Portal ni agrega red al panel.
- [Video](https://developer.roku.com/dev/docs/video): posición y estado
  provienen del nodo activo; se usan datos tipados de buffering y
  descarga, no URL, secuencias de proveedor ni cabeceras. Se reaprovecha
  la observación LAB, sin módulos RTA, ECP ni consola.
  El límite es una muestra de progreso cada 500 ms; las transiciones de
  estado son inmediatas. Un evento tardío del mismo nodo y con el mismo
  estado no puede atribuirse inequívocamente a una fuente. El estado
  efectivo de audio/video no sustituye audio audible o imagen continua.
- El historial es local, sólo en memoria y limitado a 32 transiciones.
  No incluye registros del dispositivo, almacenamiento, claves,
  identificadores de cuenta, IP, SSID, destinos ni texto de error libre.
  El reloj de sistema permite ordenar eventos entre hilos; el reloj del
  intento no corresponde al de recepción de consola ni al ICMP externo.

## Reproducción local

Desde la raíz, con brs 0.45.0 y BrighterScript 0.73.9:

```sh
python -B build/roku-only/run_diagnostics_profile.py "$(command -v brs)" "$(command -v bsc)"
python -B build/roku-only/hls/run_http_transient.py --checkout "$PWD" --brs "$(command -v brs)"
python -B -m unittest discover -s build/roku-only -p test_qualification_gate.py
```

El primer comando comprueba los blobs de 0006, los overlays y la
compilación de las fuentes, con pruebas de SceneGraph de modelo. El
segundo usa servidor y transferencias TCP/HTTP reales en loopback:
latencia, timeout, cuerpo truncado, 408, 503, 503 persistente y 403. No
simula éxito en dispositivo ni califica el rendimiento de roUrlTransfer.

## Control de liberación

Fuente: `build/roku-only/qualification_gate.json`, vinculada a la
disposición de Dirección del 26 de diciembre de 2026, 12:33 CST.
Enfoque: BABOK v3 5.4/5.5 y 10.1; PMBOK 8 4.5.4 y 2.1.6.7.

- **Entrada:** conservar 0006 y sus resultados; delimitar el problema
  funcional, criterios y revisión exacta.
- **Salida local:** comportamiento productivo reproducible RED/GREEN,
  integración multimedia real positiva y negativa y fuentes recuperables.
  Compilar, ampliar pruebas unitarias u observar más no autoriza liberar.
- **Aceptación:** Dirección adjudica alcance, evidencia exacta y cada
  acción de liberación por separado. Sin autorización se bloquean ZIP,
  LAB y solicitud física. La ejecución en equipo sigue siendo otro gate.

Reservado a hardware: navegación real de Ajustes, eventos y coste
de SceneGraph en Roku OS, enlace durante reproducción, decodificación y
salida audiovisual, cambios de canal, VOD compatible y autonomía con
computadora apagada y entre redes. La pérdida y latencia ICMP reportadas
son contexto externo, no un diagnóstico de Video ni del proveedor.
