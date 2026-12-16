# XPR-COORD-01 — Ejecución y entrega dirigidas de Roku Engineering

**Control:** XPR-COORD-W01-CHARACTERIZATION-0001-EXECUTION-0001 v1.0.0
**Assignment:** XPR-W01-A0001 · **Ownership:** R01–R05; R03/R04 reservadas a Coordinación.
**Precedente:** XPR-COORD-W01-CHARACTERIZATION-0001 v1.0.0.
**Custodia reconocida:** worker-01-inc-0026, HEAD 2a4656c9a9a21fd1edae55604398c134247327e0.
**Referencia operativa:** coord-0035 (identidades exactas en su verification.json).

## 1. Disposición

No se recibió una entrega material posterior a la transferencia para adjudicar CHARACTERIZATION-0001; la carpeta de entrega está vacía. Este control ordena concluir y publicar el trabajo real, no repetir la transferencia, ni reiniciar las tareas AS-IS suspendidas. Si ya tienes cambios o resultados locales, presérvalos y publícalos primero, identificando el padre original. No pierdas trabajo por cambiar de checkpoint. Si no comenzaste, restaura coord-0035 por separado, desde Library/Roku/project-checkpoints/coord-0035/, verificando SHA-256, restore.sh, HEAD, árbol, manifiesto y fsck. La genealogía privada no se mezcla automáticamente con la referencia común.

## 2. Ejecución en el mismo turno

1. Recupera y activa los perfiles originales Node 22.16.0/npm 10.9.2/brs 0.45.0/BrighterScript 0.73.9. Reutiliza los originales de Library/Roku/ y su recibo npm; no adquieras otras versiones.
2. Ejecuta los 19 casos TsAudioProxy y 12 ManifestProxy existentes sobre las fuentes reales; verifica aserciones individuales, resumen y códigos de salida. Valida el canal con BrighterScript sin empaquetar ni desplegar.
3. Implementa y ejecuta pruebas discriminantes de ManifestProxy/VideoPlayer (transiciones HLS, discontinuidades, duplicados, estados), BridgeTask (SID, correlación, respuesta tardía, cancelación, sustitución del propietario) y TsAudioProxy/CodecProbeTask (capacidades, selección de pista y pérdida de propietario). Localiza las funciones mediante los XML reales. Prioriza el contraejemplo de respuesta tardía de Bridge observado como obligación Desktop: el consumidor Roku no debe adoptar una respuesta perteneciente a una solicitud o propietario anterior. No cambies el protocolo Desktop unilateralmente.
4. Corrige las fallas locales reproducidas y justificadas dentro de R01/R02/R05; usa seams mínimos y conserva el caso RED y GREEN. No reemplaces el algoritmo BrightScript con simulaciones Python ni declares que una prueba de escritorio demuestra Roku físico. R03/R04 no se transfieren.
5. Si un requisito falta, sigue con los otros casos. Si no puedes recuperar una dependencia exacta, publica resultados parciales más la identidad precisa y error del requisito; no detengas todo ni inventes resultados.

## 3. Entrega obligatoria

Publica en Library/Roku/workers/worker-01/deliveries/CHARACTERIZATION-0001/ (crea una subcarpeta execution-0001 si hay una entrega previa que preservar). Entrega: informe RST, case_results.json con caso, fuente/revisión, esperado, observado, PASS/FAIL/NOT_RUN, runtime y límites; bitácoras reales; Documentation Impact; diff y bundle Git recuperable con padre, HEAD, árbol, pre/postimágenes y checksums.sha256. Si no hubo cambios, entrega resultados reales y su referencia, sin fabricar un commit. Verifica byte a byte los originales publicados desde Library y proporciona el enlace de la carpeta. No declares inc-0027 oficial ni cierre R01–R05.

## 4. Autoridad

Aplica XPR-COORD-LOCAL-ENGINEERING-0001 y XPR-PROJECT-CODE-QUALITY-0001. Desarrollo y pruebas locales autorizados dentro del Assignment, commits locales con las cuatro variables de identidad, Tim Pope y Git Gate. Sin push, OTA, publicación BLD07, despliegue físico, intervención de terceros ni promoción. No se solicita un plan; se ordena ejecutar y entregar. La revisión humana sigue pendiente.
