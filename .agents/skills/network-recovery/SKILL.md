---
name: network-recovery
description: Diagnosticar pérdida y recuperación de conectividad Roku, resultados tardíos y reintentos de Portal o catálogo; distinguir estado de enlace, transporte y aplicación.
---

# Recuperación de red en Roku

- Empieza por identificar la capa observada y su dueño. El valor de
  `roDeviceInfo.GetInternetStatus()` en Ajustes es un estado guardado;
  no comprueba una IP nueva, DNS, HTTP, Portal, CDN ni reproducción.
  No conviertas ese valor en orden de renovar sesión.
- Sigue un intento hasta su final. `PortalRequestTask.brs` asigna un
  puerto privado a cada intento; `PortalRetrySchedule.brs` compara el
  nodo del temporizador y consume su dueño antes de iniciar otro.
  Si un puerto pasa a compartirse, verifica la identidad de origen
  con un solo plazo para el intento. No reinicies el plazo por cada
  evento ajeno.
- Para discriminar la falla, compara un intento tardío o duplicado
  frente al actual, o una lectura con Ajustes oculto frente a una
  reapertura. Usa dobles de nodo, reloj y transporte; no consultes
  proveedores ni expongas destinos privados, tokens o credenciales.

## Controles existentes

Desde la raíz y con Node 22.16.0 y `BRS` apuntando a brs 0.45.0:

```sh
node build/roku-only/node/run_settings_connection.mjs "$BRS" \
  xupertv-roku/components/SettingsScreen.brs reopened
node build/roku-only/node/run_portal_retry_rearm.mjs "$BRS" \
  xupertv-roku/components/MainScene.brs duplicates
```

El primer control es de presentación y lectura del estado guardado;
el segundo es de propiedad y duplicación del temporizador. Ninguno
acredita cambio de red o continuidad audiovisual nativa. Para una
ejecución física autorizada, consulta `tests/roku/native/README.md`
y conserva separados dispositivo, campaña y observación.
