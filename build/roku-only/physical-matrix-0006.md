# Roku-only 0006 (2.0.56): cualificación de C06

Candidato productivo completo; no incluye LAB, Bridge, FFmpeg, Installer
ni herramientas del monitor. No activa OTA. No sustituye la evidencia de
0005 ni transfiere aprobaciones. Todos los criterios físicos de 0006
inician en NOT_RUN.

- Construcción Git: `4461f37f3e20b7ef3779315a1ab74ec24ca538c5`.
- SHA-256: `7d69b86a8c9c05b3f614fc5fede616d5ba8973588c89743668ebca637a988a95`.
- 69 miembros; dos construcciones idénticas y CRC correcto.

Desde el repositorio con el registro del candidato:

    $zip = "C:\Ruta\XuperTV-Roku-only-candidate-0006.zip"
    Get-FileHash $zip -Algorithm SHA256
    py -3 -B .\tests\roku\native\run_native.py verify --archive "$zip" --version 2.0.56

Dirección decide cuándo instalar manualmente en Development Application
Installer; confirme el hash antes de cambiar el slot. Conserve 0005 para
reversión. No borre el registro, los ajustes ni las credenciales. No
publique URLs, nombres de canales, IDs, contenido audiovisual ni IP.
Los casos vigentes RO-01 a RO-18 mantienen sus criterios originales;
priorice estos recorridos:

| Recorrido | Evidencia requerida |
|---|---|
| Arranque, sesión y catálogo | Catálogos visibles. En Vivo, cambiar rápido a otra categoría y volver; la grilla no recibe resultados de la anterior. Registrar reutilización de sesión por separado de renovación. |
| Live | Primer cuadro y audio para un canal de control y uno antes fallido. Si arranca, observar 90 s, anotar cortes y cambio manual entre ambos. Clasificar inicio, continuidad y recuperación por separado. |
| Live HLS variante o diseño especial | Con fuente autorizada de tipo conocido, contrastar TS simple con fMP4 o byte ranges si está disponible. No inferir tipo, codec ni causa del fallo a partir de pantalla negra. |
| VOD películas y series | Probar AVC compatible y, por separado, variante incompatible. Registrar imagen/audio, pausa, reanudación, avance y vuelta a Live. Si no hay variante que pueda confirmarse, no declarar ausencia universal. |
| Subtítulos y audio | Cue breve conocido en VOD, sincronización, vuelta atrás y desactivación; verificar salida audible y pista elegida por separado. |
| Home | Anotar si la ficha permanece, si el paquete sigue instalado y qué ruta reabre. Si ECP responde 403, dejar ese dato como no disponible, no como desinstalación. |
| Autonomía | Sesión, catálogo y contenido compatible con PC apagada y Bridge ausente; después cambio de red/IP y recuperación. El instalador y los servidores controlados no son dependencias del canal. |

No se exige repetir Windows 0007 ni D05 ACL. C06 permanece abierta hasta
adjudicación física; la verificación del ZIP no califica la reproducción.
