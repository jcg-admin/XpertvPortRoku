# XPR-LL-0001 — Continuous Integration and Qualification

**Proyecto:** XpertvPortRoku  
**Versión:** 0.1.0  
**Fecha:** 2026-12-12  
**Estado:** propuesta de lección aprendida para revisión de Dirección; no es una instrucción operativa ni una autoridad aprobada.  
**Ámbito:** organización Manager–Worker, gestión de configuración, integración continua y cualificación.

## 1. Propósito

Adoptar preventivamente la experiencia de TTQA para que el avance local de los Workers de XpertvPortRoku se convierta en avance global verificable. Mantener la producción distribuida, pero hacer de la integración y cualificación actividades continuas desde el primer incremento. No imponer una sincronización global que detenga actividades independientes.

## 2. Fuentes y trazabilidad

| Fuente | Identidad o localizador |
|---|---|
| XPR-WORKER-01 — Roku Engineering Ejecución operativa 1.0.0.md | SHA-256 `652796fc47c55c9dd21a946306dd86011f4144a2976f43b1c909cb6577078cfc`; secciones 3–13 |
| Análisis de la transición hacia la integración y cualificación de TTQA.md | SHA-256 `07fdc1bdb397efda08c92869128765a54b81f955be813f447a9b86f04a9e7d19`; secciones 5–11 |
| Shared Baseline `xpr-base-0001` | Git `1c03939ffd9e06398843fd80c1218ef7a98b277f`; archivo original `Library/Roku/XpertvPortRoku.7z` |
| `coord-0001` | Informe de coordinación inicial y expediente preservado; no constituye un nuevo estado canónico de software |
| `worker-01-inc-0001` | Git `92bef37282efdd8d28056841572206a8687f32d5`; Delta SHA-256 `1f647f31436e5bf935d2b9e0b514d70e2d56077ce4b6e39f2118c11558f3cb25` |

Los datos de TTQA corresponden al momento del análisis adjunto, no a una medición del estado actual. Los resultados de otros Workers de XPR no se infieren a partir de esta entrega. Las recomendaciones siguientes son propuestas de Dirección.

## 3. Situación observada en TTQA

El modelo distribuido permitió producir provisionalmente 514/514 páginas. En el corte analizado, 366/514 estaban integradas canónicamente (71.21%), 447/782 grupos de corrección AT-0001 habían sido recibidos (57.16%) y ninguna página estaba aceptada definitivamente. Estas poblaciones son distintas: no deben agregarse ni presentarse como una única métrica de calidad.

La producción no era ya el único problema. La integración de 148 páginas pendientes, las correcciones globales y los destinos documentales activos condicionaban la cualificación funcional. Una nueva asignación local sobre productos antiguos podía aumentar el trabajo realizado sin resolver las dependencias reales.

Lección: separar producción, recepción, integración y aceptación; proporcionar a los Workers revisiones activas de sus insumos antes de asignarles trabajo dependiente. No detener las actividades independientes ni esperar toda la evaluación final para integrar provisionalmente productos que superen sus controles aplicables.

## 4. Evidencia temprana en XpertvPortRoku

Worker-01 entregó un incremento recuperable, cinco responsabilidades parcialmente verificadas y ninguna terminada. El commit contiene 22 archivos nuevos y cinco modificados, sin eliminaciones; 4,857 inserciones y una eliminación. `flow_inventory.json` contiene 3,806 líneas añadidas y 172 declaraciones inventariadas; la cobertura estructural no equivale a cobertura funcional. Solo se modificó un archivo de código productivo: `XuperTV Roku vmanguangua fixed/components/5ac93.brs`. Los otros cuatro archivos existentes modificados son documentos RST.

Se inspeccionaron el commit, el Result Contract, los productos estructurados y los arneses. Se reprodujeron los ocho controles de `research/worker01/test_contracts.py` usando los mismos bytes de prueba y los archivos fuente de cada revisión, en directorios temporales separados. La base obtuvo siete éxitos y un fallo; el candidato obtuvo ocho éxitos. La prueba discriminante `test_stop_requires_sid_in_player` comprueba una expresión regular y una asignación textual; no es una prueba de ejecución del callback. Los modelos HLS y de cambio de entidad representan contraejemplos independientes, no una ejecución del algoritmo BrightScript. El arnés `research/worker01/bridge_runtime.py` conserva el callback real y simula efectos de SceneGraph; el informe registra un intento bloqueado por ausencia de brs. No acredita el runtime físico.

### 4.1. Disposiciones técnicas

| ID según contrato de Dirección | Resultado | Disposición propuesta |
|---|---|---|
| R01 — HLS Restart Characterization | Modelo de observaciones iguales para historias distintas. No se cambió el ensamblador. | Preservar evidencia; buscar señales de identidad o definir una política explícita y limitada; ejecutar regresión de implementación. No convertir descenso de secuencia en identidad inequívoca. |
| R02 — Pending SID and Session Cancellation | Guarda en `OnControlChanged` que evita llamar a `StopPcBridge` sin SID. RED–GREEN estático reproducido. | Recibir el cambio como candidato; probar callback real en arnés; conciliar contrato de solicitud, host, sesión y cancelación con Desktop; verificar cliente y servidor combinados. |
| R03 — TsAudioProxy and Resource Lifecycle | Guardas inspeccionadas y fixture independiente MPEG-TS de 61 paquetes y dos pistas AAC, 11,468 bytes, según informe. | Conservar pruebas de fixture como tales; cualificar I/O parcial, listener, reemplazo de cliente, DNS/Connect, STOP, cierre y backpressure; separar casos que requieren Roku OS. |
| R04 — VodDurTask and Temporary Resource Management | Contraejemplo de muestras de entidades distintas con igual tamaño y PID; estimación aparente de 90 segundos. | Caracterizar validadores HTTP, If-Range y 200/206, límites, incertidumbre, discontinuidad y temporales; no asumir que existe ETag fuerte ni cambiar algoritmo sin prueba. |
| R05 — Audio Selection and Playback State | Guardas de nodo/generación inspeccionadas; incertidumbre de identidad de eventos nativos. | Probar sustitución de contenido y selección manual; conservar pendientes de scheduling, continuidad audible y sincronización audiovisual. |

R02 evidencia la diferencia esencial: cancelar localmente una tarea no demuestra que el servidor retire al productor remoto. El protocolo vigente puede admitir una solicitud antes de que el cliente reciba el SID; una respuesta tardía ignorada por el cliente no equivale a liberación del recurso. Es necesario acordar identidad de solicitud y cancelación idempotente, alcance por host y cliente, asociación atómica a la sesión, expiración y compatibilidad con consumidores históricos. El diseño específico deberá surgir del análisis conjunto, no se da por implementado en esta lección.

## 5. Causa y riesgo

La causa organizacional es la separación de entornos de ejecución y responsabilidades con interfaces compartidas. El código y las evidencias se transfieren mediante Deltas; un cambio entregado no aparece automáticamente en los demás chats. La falta de herramientas bloquea pruebas en varios ambientes, no solamente en el Worker que reporta el bloqueo. También existen dos identidades contractuales bajo un mismo Assignment ID para Worker-01 y Worker-02, debido a asignaciones iniciales emitidas por Dirección y Coordinación. No se trata de un defecto atribuible exclusivamente al Worker.

En XPR aún no se demuestra un atraso global de la magnitud de TTQA. Sí existe el riesgo de acumular implementaciones locales, arneses pendientes y documentación sobre revisiones diferentes. Producir más Deltas no elimina una dependencia de interfaz, plataforma o toolchain.

## 6. Modelo recomendado

**Continuous Integration and Qualification sobre una Hierarchical Manager–Worker Architecture.** La distribución por componentes se conserva para Ownership; la planificación operativa se realiza por capacidades funcionales, dependencias, preguntas técnicas y criterios de cierre verificables.

| Modelo centrado en producción | Modelo continuo propuesto |
|---|---|
| Línea base histórica común | Origen inmutable y revisiones integradas activas |
| Asignaciones por componente | Asignaciones por capacidad y dependencia con Ownership explícito |
| Deltas locales | Deltas recibidos, conciliados, integrados y cualificados |
| Pruebas locales | Quality Gates sobre revisión y artefactos exactos |
| Integración al terminar asignaciones | Integración incremental cuando existan productos integrables |
| Preparación de herramientas por chat sin coordinación | Procedimientos reproducibles compartidos, aprovisionados y verificados por cada chat |
| Informes independientes de flujos | Contratos de interfaz y trazabilidad global conciliados |

Cada chat inicia recuperando el archivo original `Library/Roku/XpertvPortRoku.7z`. Ese archivo no se sobrescribe. Las revisiones integradas posteriores se recuperan aplicando los Deltas o bundles autorizados a la cadena de padres. No es necesario extraer nuevamente el original cuando el árbol local y su identidad son comprobables. Los Workers conservan sus commits locales y no reescriben incrementos entregados; sincronizan las dependencias vigentes antes de iniciar nuevas tareas que las consuman. El coordinador publica una referencia activa con checkpoint, commit, autoridad y manifiesto; el hecho de publicar esa referencia no acredita automáticamente aceptación, N5 o release.

## 7. Responsabilidades y secuencia operativa

- Dirección: evaluar evidencia, adjudicar prioridades y aprobar cambios metodológicos y contratos compartidos. Evitar asignaciones duplicadas; utilizar identidades distintas para revisiones y enmiendas.
- Coordinador: mantener registro de revisiones activas, contratos auténticos y dependencias; verificar recepción y reconstrucción; adjudicar Ownership; coordinar pruebas cruzadas y publicar el estado integrado recuperable. No esperar los tres Deltas si una entrega es integrable de manera independiente.
- Worker-01: preservar inc-0001; preparar reverificación de R02 con el runtime cualificado y continuar R01, R03, R04 y R05 donde existan insumos; no volver a inventariar las 172 rutinas por rutina.
- Worker-02: resolver con Worker-01 el contrato de cancelación de solicitudes antes de SID y validar sus consecuencias sobre sesiones, FFmpeg y recursos. Preservar sus responsabilidades L5/L6 y el avance real ya efectuado; no emitir otro contrato incompatible.
- Worker-03: identificar procedimientos de aprovisionamiento reproducible para brs 0.45.0, BrighterScript 0.73.9, Python 3.12 y dependencias documentales conforme a locks; estudiar recuperación offline permitida y probar en un entorno independiente. La instalación en un chat no acredita instalación en otros. Mantener sus asignaciones de construcción y regresión.

Prioridades propuestas: (1) recibir y conciliar inc-0001 y contratos con el coordinador; (2) resolver el toolchain bloqueante de forma reproducible; (3) adjudicar y ensayar el contrato Roku–Bridge; (4) ejecutar regresiones sobre revisión combinada y publicar un incremento integrado cuando sus gates aplicables estén satisfechos; (5) distribuir siguientes lotes con dependencias activas. Las actividades independientes pueden ejecutarse en paralelo. No asignar automáticamente un número de checkpoint ni declarar que un Worker ha terminado.

## 8. Quality Gates propuestos

| Gate | Control | Evidencia mínima |
|---|---|---|
| QG01 — Intake | Integridad, rutas, identidades de contrato, autoridad, padre y manifiesto; preservación del original. | SHA-256, inventario y estado de recepción. |
| QG02 — Recovery and Ownership | Bundle, preimágenes, postimágenes, árbol, modos, alcance y conciliación de tres vías. | Revisión Git reconstruida y disposición de todos los cambios. |
| QG03 — Local Behavior | Prueba discriminante en el nivel apropiado; no equiparar inspección estática a ejecución. | RED/GREEN, arnés y resultados por revisión. |
| QG04 — Interface Integration | Contratos compartidos, sesiones, estados y recursos; compatibilidad. | Casos cliente/servidor ejecutados sobre la combinación exacta, con fallas y cancelaciones. |
| QG05 — Integrated Regression | Regresiones focalizadas y generales aplicables; documentación, dependencias y evidencias actualizadas. | Registro de comandos, revisiones, versiones, códigos de salida y bloqueos. |
| QG06 — Recoverable Integration | Estado integrado y recuperable; identidad de padre, commit, manifiesto y reconstrucción independiente. | Delta del coordinador, registro de revisiones activas y resultado de recuperación. |
| QG07 — Qualification | Builds reproducibles, pruebas controladas, plataforma nativa y dispositivo físico cuando procedan. | Nivel N y alcance de cada artefacto; limitaciones y pruebas pendientes. |

QG01–QG07 son una propuesta complementaria, no una renumeración de los criterios CC, niveles L o niveles N existentes. Los controles deben trazarse a esos mecanismos. Un cambio no verificado puede conservarse como candidato separado; una actualización exclusivamente de evidencia puede integrarse sin promover el código pendiente si los contratos de sus productos lo permiten. No aceptar automáticamente una implementación ni un build por superar un control de recepción. Las pruebas independientes deberán conservar su procedencia y alcance; quien conoce diagnósticos previos no se presenta como evaluador ciego.

## 9. Indicadores de avance y eficacia

Registrar por revisión y población: Deltas recibidos/verificados/integrados, cambios de código pendientes, dependencias abiertas y antigüedad, cobertura de pruebas ejecutables, contratos L5/L6 preservados o promovidos, builds reproducidos, nivel N y tiempo entre recepción e integración. Separar inventario estructural, prueba estática, modelo, simulación, ejecución integrada y ejecución física. No sumar resultados históricos con ejecuciones actuales. No establecer metas de tiempo o límites de WIP arbitrarios antes de contar con mediciones.

La lección se considerará efectivamente aplicada cuando al menos una dependencia real entre Workers se concilie, se pruebe sobre revisiones combinadas y se distribuya un estado integrado recuperable; y cuando los siguientes Assignments utilicen las dependencias activas sin perder las identidades históricas. Esta condición verifica la aplicación del método, no el cierre integral del producto.

## 10. Disposición y limitaciones

Propuesta para revisión de Dirección: incorporar esta lección al registro de lecciones aprendidas de XpertvPortRoku y utilizarla para orientar la siguiente instrucción al coordinador. No sustituir `coord-0001`, la instrucción complementaria 1.0.1 ni los contratos históricos. La transición debe conciliarse con cualquier avance posterior del coordinador y Workers antes de emitir otro Assignment.

Se verificaron los controles estáticos y modelos indicados en la sección 4. No se ejecutó brs, BrighterScript, el callback real, Windows Forms, ni Roku OS; no se reconstruyeron los candidatos de distribución, no se ejecutaron regresiones integrales, no se integraron commits y no se efectuaron cambios en GitHub. El análisis no confirma el estado actual de Worker-02, Worker-03 o `coord-0002`. El documento no constituye aceptación funcional ni autorización de publicación remota.
