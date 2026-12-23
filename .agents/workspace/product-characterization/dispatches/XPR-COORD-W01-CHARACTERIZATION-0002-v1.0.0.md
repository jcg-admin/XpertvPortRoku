# XPR-COORD-01 — Correlación de sesiones Roku con Desktop

**Control:** XPR-COORD-W01-CHARACTERIZATION-0002 v1.0.0
**Assignment:** XPR-W01-A0001
**Ownership:** R01–R05; R03/R04 reservadas
**Custodia privada reconocida:** worker-01-inc-0026
**Precedente:** CHARACTERIZATION-0001-EXECUTION-0001
**Referencia operativa:** coord-0036.

Recupera Library/Roku/project-checkpoints/coord-0036/ mediante restore.sh en un destino nuevo; verifica checksums, HEAD, árbol y fsck contra reference.json. Mantén las genealogías privadas separadas. La integración local no es promoción institucional.

## Adjudicación

INTEGRATED_LOCAL_CHARACTERIZATION_REPRODUCED. HEAD entregado eeff970cc62aa9134d4f416ade1135fcfe906dac; 352/352 GREEN y 342/352 RED reproducidos. La entrega anterior de 274 forma parte de esta genealogía. Siete propuestas documentales integradas. Perfil diagnóstico Node 24.24.0/npm 11.21.3; exacto pendiente; no Roku físico.

## Ejecución dirigida

1. Trabaja desde coord-0036; conserva las 11 suites y las 352 aserciones. Coordina el contrato existente con XuperTvBridge de Worker-02, sin modificar Desktop.
2. Prioriza casos discriminantes de eventos obsoletos después de instalar la URL nueva, SID ausente o distinto, respuesta lista duplicada, solicitud cancelada, STOP seguido de sustitución, expiración y entrega HLS tardía. Comprueba que un inventario de pistas de un propietario anterior no cambia la pista vigente. Identifica los límites reales del evento SceneGraph (si no transporta identidad, no inventarla).
3. Construye una matriz de secuencias compartidas con los casos D02: A inicia, B sustituye, A responde tarde, B recibe respuesta/segmento, STOP y evento tardío. Usa las fuentes reales y fronteras controladas, registra SID, generación, propietario, estado y efecto. Prueba rechazo, no adopción y preservación del propietario válido; delimita lo simulado frente a extremo a extremo.
4. Corrige las fallas reproducidas dentro de R01/R02/R05 con RED/GREEN y sin cambios unilaterales al protocolo. Ejecuta la regresión de 352 aserciones y BrighterScript. Usa Node 22.16.0/npm 10.9.2 cuando W03 provea el perfil exacto, sin bloquear el diagnóstico disponible.
5. Publica en Library/Roku/workers/worker-01/deliveries/CHARACTERIZATION-0002/; incluye matriz de correlación D02 y pendientes físicos.

## Autoridad y entrega

Aplica XPR-COORD-LOCAL-ENGINEERING-0001 y XPR-PROJECT-CODE-QUALITY-0001. Conserva Assignment y Ownership. Se autorizan recuperación, modificación justificada, compilación, pruebas aisladas y commits locales (cuatro variables de identidad, Tim Pope y Git Gate). No se autoriza push, OTA, despliegue físico, promoción institucional ni cambios BLD07. Si un requisito no existe, registra el impedimento exacto y continúa las actividades independientes. No repitas handover ni declares un checkpoint privado oficial.

Publica primero los avances existentes no entregados y luego resultados efectivos de esta instrucción, sin duplicar commits ya integrados. Entrega informe RST, resultados individuales PASS/FAIL/NOT_RUN, logs, Documentation Impact, diff y bundle Git recuperable cuando haya cambios (padre, HEAD, árbol, pre/postimágenes), checksums.sha256 y verificación byte a byte desde Library. No respondas sólo con un plan.
