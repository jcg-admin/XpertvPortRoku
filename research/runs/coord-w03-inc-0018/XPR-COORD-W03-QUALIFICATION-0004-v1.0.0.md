# XPR-WORKER-03 — Cualificación de custodia y consumo

- Receptor: XPR-WORKER-03
- Coordinador: XPR-COORD-01
- Assignment: XPR-W03-A0001
- Control: XPR-COORD-RECEIPT-W03-0018
- Instrucción: XPR-COORD-W03-QUALIFICATION-0004
- Versión: 1.0.0
- Padre efectivo: worker-03-inc-0018
- Siguiente checkpoint condicionado: worker-03-inc-0019

## 1. Vigencia, recuperación y autoridades

Esta instrucción consolida el alcance pendiente de QUALIFICATION-0003 y
sus adjudicaciones. Rige las actividades futuras; no reemplaza los bytes
ni inventa una identidad del despacho histórico no localizado. Conserva
el Assignment, Ownership, continuidad 1.0.0, autoridades superiores y
restricciones específicas vigentes. No exige reconstruir instrucciones
históricas para ejecutar las actividades discriminantes aquí descritas.

Padre auténtico HEAD: `e4e76cd7dadd772f972000f38165bc5741e66099`.
Git Tree: `308b11660dc8362a8dc4c464b7c385fb1e42d0d9`.
Padre anterior: `e5a868fa5af64ce2147ba1aeffdb011e46dba812`.
Delta: `Library/Roku/xpr-worker-03-inc-0018-delta.tar.xz`, 16,596 bytes,
SHA-256 `72ea7b80ec96bf1dd6e33f241c68b3a6446592015b37a83d6d4b45478778905a`.
Verificación: `Library/Roku/xpr-worker-03-inc-0018-verification.json`,
771 bytes, SHA-256
`127290b032bc93bfc86da84448efe87c1ffa20b669ebb6be660914a527e6ecd8`.
Assignment SHA-256:
`4359f97e10258e0f193bca07bede7fdb4066b2922339af0bae1faaed3238e05a`.
Autoridad XPR-AUTH-0001 SHA-256:
`18504e7ecfc69b359b990c5b1e175f2cb1b31869c8079dd70ae26684be742326`.
Referencia activa coord-0031 / xpr-integrated-0029, HEAD:
`21c9c8415432e9fa060618cd4348eec351a61644`.
Política BLD07 vigente SHA-256:
`0a0f45476d125641de0b3cc5de937b4576235b776f2c42d3ec62a77b7d36f853`.
No actives ni uses el candidato común como referencia integrada activa.

Si el ambiente pierde su árbol Git, recupera únicamente la genealogía
necesaria desde los originales disponibles y comprueba las identidades.
No repitas la recepción institucional ni los contratos anteriores por
la sola recuperación. Mantén Git local, G02 y las identidades de commit.
Está autorizado utilizar todos los mecanismos legítimamente disponibles
del ambiente; distingue limitación técnica y autorización específica.

## 2. Adjudicación de inc-0018

RECEIVED_AND_REPRODUCED_CANDIDATE_EVIDENCE. Se verificaron 16 altas,
15 entradas de evidencia, seis checksums, 81 commits, 1,040 archivos,
Assignment, autoridad, Git gate, fsck estricto y limpieza del clon.

Coordinación reprodujo primer RED 2 fallas/4 PASS, primer GREEN 6/6,
segundo RED 1 falla y GREEN acumulado 7/7. La matriz final 74/74 y
39 contratos adicionales históricos dieron 113/113 ejecuciones
satisfactorias (no contar los RED ni el GREEN intermedio en ese total).
Las suites previas no se deben reejecutar solamente
por recepción; conserva los oráculos como regresiones del nuevo candidato.

Se acepta direct-payload-custody-proposal.patch como propuesta
experimental, SHA-256
`7edc8a363b70358579baf5f833bf7891ddb76541a2b5393b7f94dc22e9607684`.
Offline_provision.py candidato resultante SHA-256:
`dfbfe6dc4e49424f517f6720217c20ef5397eadb311f06f51cab90fec361bc74`.
La instantánea compartida del inventario, su interpretación estricta,
la migración explícita de fixtures y la copia privada reverificada son
responsabilidades candidatas aceptadas. Ninguna propuesta está activada.
La revalidación posterior a la sonda no garantiza inmunidad general
frente a cambios posteriores, TOCTOU integral o reversión de efectos.
No se acredita igualdad de los fixtures del Worker con los de Coordinación.

La identidad corregida del payload sintético de la observación anterior
es `cf5a361bfd94e2a05850ce2fbe30128ba54529a4a15de41976fd56f392cf0fa9`.
No es necesario repetir ese escenario.

## 3. BLD-02 — Custodia única y continuidad del consumo (P0)

Coordinación reprodujo cuatro casos de staging con fixtures y ejecutor
simulados: directo estable (1 staging), directo con fallo de sonda (1),
CLI estable (2), CLI con fallo de sonda (2). En los cuatro casos la copia
coincidió con la huella esperada y los directorios temporales se retiraron.
Ante fallo de sonda no hubo destino ni invocación al ejecutor simulado.
En los dos controles estables hubo tres invocaciones simuladas y destino
con identidad correcta. No se ejecutaron Java, PlantUML ni instalaciones.
Consulta staging-observation.json y observe_staging.py de este despacho.

Evalúa una única responsabilidad propietaria de staging común a CLI y
API directa. La prioridad es conservar las precondiciones y la identidad
del contenido, no eliminar copias a cualquier costo. Mide número de
stages y bytes copiados con fixtures sintéticos acotados; distingue costo
de tiempo, disco temporal, memoria y verificaciones. Formula un contrato
explícito de vida útil y limpieza del staging. Preserva los oráculos que
exigen que un original inadmisible no alcance el consumidor. Si migras un
fixture o punto de instrumentación, conserva el oráculo y registra su
equivalencia; no debilites pruebas para obtener GREEN.

Cualifica, mediante nuevas hipótesis discriminantes, las rutas CLI,
check-only y provision directa. No conviertas _provision_staged en una
API autónoma de admisión ni en una autorización por convención de nombre.
Evalúa precondiciones del llamador, contexto de autoridad, identidad de
lote, instantánea, artefactos y destino. Evita aceptar una ruta de staging
como confiable únicamente porque fue proporcionada por un llamador.
Distingue originales, copia verificada, destino parcial, consumo real y
finalización. Caracteriza fallas después de crear el destino y antes de
terminar la operación; no atribuyas reversión general a la limpieza de
un directorio temporal. No repitas hipótesis de mutación ya resueltas
sin una frontera nueva. Todas las pruebas nuevas serán sintéticas, con
los ejecutores reales reemplazados por dobles cuando corresponda.

Las alternativas se conservarán en laboratorio candidato y como parches.
No actives cambios de receptor, aprovisionador, native_activation ni
interfaces comunes; no ejecutes herramientas originales sin autoridad
específica aplicable. Conserva el contrato histórico y los oráculos de
identidad, licencia, pertenencia, disponibilidad, ascendencia y host.

## 4. BLD-01 — Composición de operaciones (P0)

Se aceptan las cinco fronteras de operación ya reproducidas. Conserva
las cinco decisiones de uso interno, redistribución, utilización del host,
instalación normal y activación compartida como independientes. La CLI
check-only no concede instalación ni activación; verificar una identidad
no constituye autorización. El campo operation sigue siendo candidato,
no forma parte de la autoridad institucional. Cualifica la composición
entre el nuevo propietario de staging y los consumidores efectivos:
identidad de operación, aprobación, inventario, lote, payload y efecto.
No amplíes las autorizaciones mediante una interfaz de bajo nivel.

## 5. BLD-03 y BLD-04 — Transferencia bajo Coordinación

Se mantienen 250/287 recepciones históricas; 37 originales faltantes,
incluidos 29 python_docs y un JAR PlantUML prioritarios, y seis avisos
exactos pendientes. No repitas intentos DNS o enumeraciones generales sin
nueva capacidad o hipótesis efectiva. La autorización de adquisición
XPR-COORD-W03-ACQUISITION-0001 permanece vigente. Coordinación conserva
la responsabilidad de transferencia externa de los 30 originales exactos.
El kit xpr-x02-docs-acquisition-kit.zip (10,573 bytes, SHA-256
`12b6fd98b12282e98283255fde4216b3a139a22ffe0145eb910704a096471c25`)
contiene procedimientos, no originales. No sustituye su recepción.

Al comunicarse recepción material, verifica las identidades nuevas,
procedencia, tamaños, SHA-256 y avisos de licencia, y custodia recuperable.
No infieras aprobación jurídica de la recepción. Conserva el perfil
histórico, Sphinx 8.2.3, Furo 2025.9.25, Docutils 0.21.2 y PlantUML
1.2025.4; conserva las 13 fuentes PlantUML exactas. Continúa cualificación
privada sólo con medios y autoridad específica suficientes, incluyendo
validez XML/SVG, versión, fuente y reproducción. No declares render o
construcción Sphinx por inspección estática. No concedas instalación
normal, activación compartida o redistribución. La dependencia externa
BLD-04 no suspende BLD-01 ni BLD-02; mantén BLD-03 independiente.

## 6. Persistencia de instrucciones y resultados

La indisponibilidad de QUALIFICATION-0003 se reconoce como una aplicación
adicional de XPR-LL-0004. Recupera el archivo íntegro de este despacho,
verifica el SHA-256 comunicado por Coordinación y conserva una copia
exacta en custodia recuperable junto con los documentos de autoridad.
Identifica instrucción histórica, continuidad efectiva y complemento en
checkpoint, manifiesto y Result Contract. Registra ruta persistente,
tamaño y SHA-256 del despacho. No inventes un hash de los bytes históricos
no localizados. Si un texto nuevo es indisponible, recupera sus originales
antes de aplicar disposiciones no confirmadas; continúa las actividades
independientes inequívocamente autorizadas.

Genera inc-0019 sólo por avance técnico efectivo y verificable. Persiste
fuentes, poblaciones, resultados, manifiestos y genealogía exactos; usa
bundles diferenciales cuando el padre auténtico sea recuperable. Verifica
recuperación posterior desde Library o la custodia aplicable. No confundas
SHA-256 o inventario con los bytes. No se certifica exclusividad de acceso
porque las herramientas no permiten auditoría exhaustiva de ACL. No
compartas archivos sin autorización específica. No eludas BLD07.

## 7. Límites y criterio de salida

Aplica TDD, Learning by Doing, Continuous Execution Loop, LE-01, LE-02,
LE-03 y XPR-LL-0004. Conserva Q01-Q03, Assignment y Ownership. X01 sigue
deshabilitada, X02 abierta P0, X03 y W03-C5-04 abiertas. No modifiques
políticas, autoridades comunes, origin, fuentes productivas ni referencia
integrada. Sin push, OTA real, distribución, N4 integral, N5 o promoción.
No finalices con sólo un inventario o un plan. Comunica resultados, límites,
identidades y evidencias nuevas a Coordinación, sin atribuir al laboratorio
sintético efectos reales no demostrados.
