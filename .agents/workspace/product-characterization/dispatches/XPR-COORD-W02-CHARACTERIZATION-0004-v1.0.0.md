# XPR-COORD-01 — Adjudicación de CHARACTERIZATION-0003 y corrección dirigida

**Control:** XPR-COORD-W02-CHARACTERIZATION-0004 v1.0.0
**Assignment:** XPR-W02-A0001 · **Ownership:** D01–D05.
**Referencia operativa:** coord-0035 (identidades exactas en su verification.json).
**Custodia privada oficial:** worker-02-inc-0025, HEAD 4106156fa0772f0589d29e1e4fb412376db5fdc7.

## 1. Adjudicación de lo recibido

CHARACTERIZATION-0003 se integra en la referencia operativa mediante fast-forward de cd687a23fe1b48d716776c0afc1b7767bb9fb2e5 a 1e5f858161ef07348108a94cff5f66b2b820a768 (árbol d035c703bf99b8890bca3524b90046ccd1d5761b; 346 commits, 4370 archivos). Ocho originales recibidos, siete checksums, 28 rutas y hashes pre/postimagen comprobados por Coordinación; el diff aplica y revierte exactamente y el bundle se recupera. Git Gate y 7 regresiones de Gate PASS. No se certifica revisión humana ni ejecución net48.

| Componente | Disposición |
|---|---|
| Selección/publicación/consumo y retiro | Integrado localmente; 9 casos portable PASS reportados, no equivalencia WinForms/NTFS |
| ZIP | 13 PASS, 3 FAIL .NET 8 reportados; D04 abierta P1 |
| Suite net48 | 73 compilados, 73 NOT_RUN (reporte del Worker, no reejecutado por Coordinación) |
| Bridge D02 | Seams y 6 casos integrados; respuesta obsoleta, concurrencia y proceso nativo pendientes |
| D03-F01-SPIKE | Reserva histórica, no activada |
| D05 | Cola de retiro en memoria; cierre, identidad de archivo y recuperación pendientes |
| Custodia y publicación | Inc-0025 sin modificación; sin promoción, sin BLD07, sin OTA |

Disposición: **INTEGRATED_LOCAL_WITH_OPEN_FUNCTIONAL_FAILURES**. Los tres FAIL no se convierten en NOT_RUN ni PASS. El verificador general de Coordinación no distinguió categorías nuevas contra coord-0034, pero no reemplaza el runtime ni las pruebas específicas.

## 2. Nueva ejecución autorizada, prioridad P1

1. Conserva los originales de CHARACTERIZATION-0003 y los 16 fixtures ZIP con sus hashes; guarda cualquier avance no publicado. Recupera coord-0035 en una rama candidata independiente, sin cambiar custodia privada. Usa el SDK 8.0.428, Roslyn 4.11.0 y net48 1.0.3 ya recibidos; recupera herramientas exactas si faltan.
2. Reproduce los tres RED: trailing, concatenated y truncated-eob. Corrige la admisión productiva D04 en XuperTvInstaller.cs: demostrar terminación válida de cada flujo raw DEFLATE (bloque final y EOB cuando aplique), consumo completo hasta el último byte comprimido y rechazo de datos posteriores, concatenación y final prematuro; no exijas padding arbitrariamente nulo. Evalúa una solución compatible con C# 5/net48, con justificación y límites de tiempo/memoria. Mantén las restricciones Archive/Expanded/Entries/Member/Ratio/Manifest, CRC, SHA-256, versionado y ausencia de raíz OTA; no aceptes un archivo sólo por CRC/tamaño. Agrega contraejemplos positivos de bloques almacenados, fijos, dinámicos y finales válidos, truncamientos y límites. Reejecuta los 16 fixtures intactos más los nuevos; registra RED anterior, GREEN real y casos pendientes. No cambies las expectativas para convertir fallas en PASS.
3. D02: caracteriza y corrige, cuando el contrato local lo permita, respuesta exitosa tardía con SID de sesión sustituida. Demuestra que A no sustituye ni retira B, que STOP de A no altera B y que HLS no entrega contenido del propietario anterior. No sostengas procLock durante I/O de transporte; si se requiere cambio de protocolo coordina primero con W01, dejando contraprueba reproducible. Añade seams mínimos del productor/reloj y pruebas de cancelación, vencimiento y liberación; no inicies FFmpeg real en esta etapa.
4. D05: caracteriza fallas de retiro, reintento, selección manual/intercalada, cierre y reutilización externa de rutas. No declares recuperación duradera mientras sólo exista cola en memoria. Si una garantía exige cambios arquitectónicos, entrega propuesta y caso discriminante, sin bloquear D04.
5. Ejecuta portable tras cada corrección, conserva los nueve casos previos y el repertorio net48; recompila net48 reproduciblemente. Ejecuta los casos compilados únicamente si consigues Windows/.NET Framework 4.8 aislado y compatible; si no, mantén NOT_RUN y continúa pruebas independientes. No repitas ILSpy ni adquieras SDK de nuevo sin necesidad. No actives el spike D03 reservado ni ejecutes EXE distribuidos.

## 3. Entrega obligatoria

Publica en Library/Roku/workers/worker-02/deliveries/CHARACTERIZATION-0004/. Incluye informe RST, case_results.json, hashes de los fixtures intactos y de los nuevos, logs RED/GREEN y compilaciones, binario de pruebas (no reemplaza los distribuidos), Documentation Impact, diff, bundle Git comprobado desde su padre y delivery-verification.json con identidades pre/postimagen y checksums.sha256. Incluye explícitamente cambios pendientes, límites de runtime, estado de D02/D04/D05 y enlace de carpeta tras recuperación independiente de los archivos. Si una secuencia está bloqueada, publica el avance de las demás en la misma interacción. No generes inc-0026 oficial.

Aplica XPR-COORD-LOCAL-ENGINEERING-0001 y estándar de código; commits locales con identidades y Tim Pope, Git Gate y revisión semántica. No OTA, push remoto, cambio BLD07, despliegue físico, promoción ni operación de externos. No es una retransmisión de CHARACTERIZATION-0003.
