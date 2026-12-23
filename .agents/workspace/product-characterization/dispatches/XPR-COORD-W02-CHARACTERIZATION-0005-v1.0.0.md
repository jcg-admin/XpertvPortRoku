# XPR-COORD-01 — Corrección de retiro seguro y correlación Desktop

**Control:** XPR-COORD-W02-CHARACTERIZATION-0005 v1.0.0
**Assignment:** XPR-W02-A0001
**Ownership:** D01–D05
**Custodia privada reconocida:** worker-02-inc-0025
**Precedente:** CHARACTERIZATION-0004
**Referencia operativa:** coord-0036.

Recupera Library/Roku/project-checkpoints/coord-0036/ mediante restore.sh en un destino nuevo; verifica checksums, HEAD, árbol y fsck contra reference.json. Mantén las genealogías privadas separadas. La integración local no es promoción institucional.

## Adjudicación

INTEGRATED_LOCAL_WITH_OPEN_RESOURCE_FAILURE_AND_NATIVE_PENDING. HEAD entregado fe0f2358a082e5e602ac4fe86d4671dafd2c65ab. D04: tres fallas corregidas (42 controles PASS); D02: avances integrados, cualificación incompleta. 70 PASS / 1 FAIL / 42 NOT_RUN portable; 113 compiladas net48 y 113 NOT_RUN nativas.

## Ejecución dirigida

1. Prioridad D05: reproduce el FAIL de archivo sustituto en la ruta de retiro; preserva el archivo ajeno. Diseña y materializa retiro basado en identidad real del objeto/handle, no sólo ruta ni hash, con revalidación y fallo cerrado cuando no se pueda probar identidad. Evita carrera entre comprobación y borrado; usa primitivas nativas apropiadas donde existan. No elimines por ruta una sustitución externa. Si se requiere Windows, desarrolla y compila la ruta nativa y deja su ejecución NOT_RUN; no presentes un sustituto portable como identidad NTFS.
2. Prueba reemplazo entre fallo y reintento, renombre/reuso, ausencia, acceso denegado, bloqueo, repetición e interrupción/reinicio. Diseña recuperación durable mínima (persistencia atómica, idempotencia, evidencia de objeto original, no retirar huérfanos ambiguos). Conserva el RED, no debilites aserciones. Ejecuta los casos posibles en directorios temporales aislados.
3. D02: usa las fuentes Roku integradas. Caracteriza reemplazo A/B, plazo vencido, respuesta/segmentos tardíos, propietario cambiado durante escritura, STOP, y teardown. No sostengas procLock durante transporte bloqueante. Delimita cuerpo ya iniciado de respuesta todavía no emitida, evita prometer revocación retroactiva; entrega matriz compartida con W01.
4. Preserva 113 casos, incluye nuevos casos discriminantes, ejecuta suite portable con fixtures verificados, compila net48 desde fuentes integradas y verifica identidad de compilaciones. Ejecuta nativo sólo en Windows/.NET Framework 4.8 aislado, si existe; de lo contrario registra exactamente NOT_RUN. Preserva D03-F01-SPIKE en reserva, sin OTA.
5. Publica en Library/Roku/workers/worker-02/deliveries/CHARACTERIZATION-0005/ con prioridad de publicación de D05 y el contrato D02. No repitas D04 sin necesidad; ejecuta su regresión.

## Autoridad y entrega

Aplica XPR-COORD-LOCAL-ENGINEERING-0001 y XPR-PROJECT-CODE-QUALITY-0001. Conserva Assignment y Ownership. Se autorizan recuperación, modificación justificada, compilación, pruebas aisladas y commits locales (cuatro variables de identidad, Tim Pope y Git Gate). No se autoriza push, OTA, despliegue físico, promoción institucional ni cambios BLD07. Si un requisito no existe, registra el impedimento exacto y continúa las actividades independientes. No repitas handover ni declares un checkpoint privado oficial.

Publica primero los avances existentes no entregados y luego resultados efectivos de esta instrucción, sin duplicar commits ya integrados. Entrega informe RST, resultados individuales PASS/FAIL/NOT_RUN, logs, Documentation Impact, diff y bundle Git recuperable cuando haya cambios (padre, HEAD, árbol, pre/postimágenes), checksums.sha256 y verificación byte a byte desde Library. No respondas sólo con un plan.
