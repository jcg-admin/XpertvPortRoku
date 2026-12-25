NET-01 — Destinos externos y procedencia
========================================

:Estado: AS-IS recuperado y obligaciones candidatas; sin aprobación productiva.
:Responsable: XPR-COORD-01.
:Fuente congelada: ``ecbfdcffce8c2dc768519044351fabb5b9b2e40a``.

Los diez literales de ``source/a7f19.brs:18–35`` (``Api_PortalHosts``)
son servidores alternativos del Portal, no identificadores de contenido.
Se usan solamente cuando el kit activo no aporta una lista no vacía.

* edastu.udigkkrc.com
* brkhzs.udigkkrc.com
* mptec.dhkrxuzcy.com
* ftmrmy.jdfey0cd.com
* fuxok.nguvmqhpk.com
* eajmnp.hcgv1dt8.com
* hinumz.a878kkoyc.com
* krdwvd.swcaw7qx.com
* osuhk.m3x8o50te.com
* oogoy.f30c96w8.com

La identidad de un nombre no demuestra propiedad, disponibilidad, legitimidad,
ubicación, operador ni equivalencia de servicios. No se consultó DNS ni se
contactaron estos destinos. ``Api_BuildPortalUrls`` agrega el host base del
kit, aun cuando no forme parte de la lista. Por tanto, la población efectiva
puede diferir de los diez literales.

Otras familias de destinos
--------------------------

* OTA: ``OtaKitTask.brs`` toma por defecto contenido y manifest de
  ``raw.githubusercontent.com``; el kit puede definir ``otaUrl`` y
  ``manifestUrl``. Esto no constituye autorización de actualización.
* SLB y medios: las operaciones Portal resuelven información de distribución;
  los destinos CDN, imágenes y multimedia proceden de datos de respuesta y
  configuración. No se confunden con servidores Portal ni se enumeran como
  población fija.
* Bridge local: ``source/19d6e.brs`` define el endpoint LAN predeterminado y
  selección persistente. Es una frontera independiente; no se usó la red LAN.
* CodecProbe: consumidor alternativo del Portal y de recursos de medios.

``net-inventory.json`` conserva SHA-256, tamaños, revisión y locadores de las
fuentes, llamadas y literal fallback. No contiene claves ni valores de sesión.
Quedan pendientes inventario efectivo por kit, procedencia de URLs dinámicas,
política de destinos y cualificación nativa autorizada.

Evolución 0.2.0 — Procedencia de destinos dinámicos
---------------------------------------------------

La matriz ``destination-provenance.json`` localiza 11 rutinas de Portal,
sonda, OTA, imágenes y medios por revisión, SHA-256 y rango de líneas.
No transforma esas referencias en una lista autorizada de destinos.
En E36–E38, las alternativas de imágenes se construyen con hosts aprendidos
para rutas públicas; el esquema original se conserva y se eliminan
repeticiones. Fuera de esa clase de ruta no se observó sustitución de host.
Los destinos derivados de SLB/medios permanecen bajo trazabilidad estática.
No se acredita origen auténtico, TLS, DNS, acceso legítimo ni entrega.
