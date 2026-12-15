# XPR-COORD-01 — Caracterización de concurrencia, admisión y retiro Desktop

**Agente receptor:** XPR-WORKER-02 — Desktop Engineering
**Assignment de Coordinación:** `XPR-COORD-A0001`
**Assignment vigente:** `XPR-W02-A0001`
**Ownership:** D01–D05
**Control operativo:** `XPR-COORD-W02-CHARACTERIZATION-0003`
**Versión:** 1.0.0
**Control precedente:** `XPR-COORD-W02-CHARACTERIZATION-0002` v1.0.0 (entrega y continuación)
**Referencia operativa común:** `coord-0034`, identificada exactamente en `reference.json`
**Referencia institucional:** `coord-0031`, sin promoción
**Último checkpoint privado oficial:** `worker-02-inc-0025`

## 1. Adjudicación de ambas entregas

Coordinación recibió [CHARACTERIZATION-0002](https://chatgpt.com/library/d/6b2196f5dc0c8191be76fc632919210e) y su [continuación](https://chatgpt.com/library/d/6b21a09bcfa881918acf182dd9883bcf), recuperó los doce originales y verificó diez checksums. Ambos bundles se reconstruyeron desde coord-0033; los dos diffs aplicaron y revirtieron a sus árboles exactos. Se incorporó el candidato acumulativo mediante avance rápido a la línea operativa local, sin reescribir los dos commits del Worker. Los 31 archivos nuevos y seis modificaciones del candidato respecto de coord-0033 se conservan. El expediente `coord-reception.json` registra qué comprobaciones reprodujo Coordinación y cuáles se conservan como evidencias recibidas.

**Disposición:** `INTEGRATED_LOCAL_WITH_FUNCTIONAL_QUALIFICATION_PENDING`.

| Elemento | Disposición |
|---|---|
| Custodia de ambas entregas y genealogía candidata | Verificada |
| Decompilación C# e IL de los dos originales | Evidencia recibida; no repetir salvo hipótesis discriminante |
| No equivalencia de EXE distribuidos y fuentes actuales | Se conserva como conclusión estática |
| 16 fixtures ZIP privados | Identidades y disponibilidad reportadas por Worker; preservar, no volver a adquirir sin necesidad |
| D01 CaseRunner y clasificación FAIL/NOT_RUN | Nueve casos de arnés reproducidos en .NET 8 Linux |
| D02 y D03 extracciones de predicados y argumentos | Admitidas en ingeniería local; no acreditan secuencias productivas |
| D04 revalidación posterior a escritura provisional | Admitida como cambio local candidato; no garantiza atomicidad ni revalidación al consumir |
| D05 limpieza de provisionales | Pruebas compiladas; pendientes de ejecución nativa |
| Compilación acumulativa | Dos compilaciones independientes idénticas al original reportado |
| Cierre D01–D05 | No acreditado |
| Reconocimiento de inc-0026, promoción, publicación BLD07 | No autorizados |

Coordinación no repitió las seis operaciones ILSpy ni la recuperación de la genealogía privada y de los fixtures; los originales entregados se conservaron. No se ejecutaron los EXE distribuidos. Se mantiene `SUPERSEDED_BY_PRODUCT_CHARACTERIZATION_OUTPUTS_UNAVAILABLE` para los productos auxiliares perdidos de ASIS-0008. No repitas la elaboración de los 60 expedientes reservados ni las 33 propuestas de retirada; su decisión permanece en Coordinación. D04 fail-closed, D03-F01-SPIKE, G02, X02 y BLD07 conservan sus ámbitos.

## 2. Estado de partida y evidencia de ejecución

| Referencia | HEAD | Git Tree |
|---|---|---|
| coord-0033 | `f8b3c90a35957b892f70711ec002574de5b1b935` | `12cb955ef90cefd030488992d0ad8ba773dc3bed` |
| Primera entrega | `2408b20923969f48554849855109b2daeb2a0e4c` | `df02b427be2603d29fc2a4fcdddc8a44e1654b0b` |
| Continuación acumulativa | `f0cdf3550ed4941bf91ed1d2f23a104004c8565d` | `4230aa74fb24727fff419572430e1587b503f129` |
| Custodia privada oficial | `4106156fa0772f0589d29e1e4fb412376db5fdc7` | `f98ef93a9883c237b8d466cdea86f4e8156eb724` |
| Rama privada de transferencia | `e22360edf8e82e8a3baf9a22e8001a75ccc31a01` | `9fd46236a9fed7b2c23a3c7a9cd45be63b058417` |

La continuación contiene dos commits acumulados sobre coord-0033, 343 commits alcanzables y 4,332 archivos antes de registrar la recepción. `reference.json` identifica el checkpoint posterior de Coordinación; incluye los dos commits y las evidencias de adjudicación. Verifica que el candidato acumulativo sea ancestro de la referencia antes de usarla. Si conservas trabajo adicional verificable, no lo sobrescribas; registra sus identidades y trabaja en una rama aislada. Nunca sustituyas ni fusiones automáticamente la genealogía privada.

Toolchain recuperado: .NET SDK 8.0.428, Roslyn 4.11.0, net48 1.0.3, ILSpy 9.1.0.7988. La compilación independiente de Coordinación reprodujo `DesktopCharacterization.exe`, 109,568 bytes, SHA-256 `4ae4c843dd441e6dab151b468c3e13126ef71d533827f7894de110908b8442dc`. Dos compilaciones sin advertencias, igualdad binaria exacta con el hash reportado. Se conservaron los 57 casos del candidato: 48 productivos y nueve del arnés; todos NOT_RUN en net48. Los nueve casos del arnés pasaron en .NET 8 Linux; no se contabilizan como ejecución productiva. Las siete regresiones Git Gate pasaron. Los 31 casos Roku son PASS históricos ajenos a esta recepción. Las nueve incidencias históricas de custodia siguen bajo Coordinación; no se volvieron a ejecutar las 126 pruebas metodológicas completas en esta recepción.

Fuentes de partida productivas del candidato acumulativo:

- Bridge: `a9abb3101f0396441a0e34d0f1c9ae68fa7a545bb661da23038572f470f4132b`.
- Installer: `3d5bafc056f12a883d69e44c0ab0f088e411ba283fe8dd2e4d02c1a7ba483c26`.

Recupera `checksums.sha256`, verifica los originales del despacho y las identidades de `reference.json`. Reutiliza las herramientas ya verificadas, los 16 ZIP sintéticos privados y las fuentes/evidencias versionadas. Si el repositorio local íntegro y los originales existen, no los restaures. No repitas la preparación del SDK ni la decompilación. La transferencia integral original y el despacho consolidado precedente están en [CHARACTERIZATION-0002](https://chatgpt.com/library/d/6b21917f5bfc8191a91208782598ad69); constituyen antecedentes, no una nueva asignación. Los estados posteriores de este despacho prevalecen en su alcance.

## 3. Autoridad vigente y orientación

Aplica [XPR-COORD-LOCAL-ENGINEERING-0001 v1.0.0](https://chatgpt.com/library/d/6b21037a1fac8191a9fcbd61cd87d723). Continúan autorizados la ingeniería inversa, cambios locales justificados, compilación y ejecución controlada de pruebas sobre las implementaciones reales dentro de tu Ownership. No solicites una aprobación por cada modificación comprendida en este alcance. Se conserva el objetivo Roku-only mediante Developer Mode: Bridge e Installer son AS-IS para caracterizar y extraer conocimiento verificable, no nuevos productos objetivo. No se amplía la autoridad para publicar, activar OTA real, ejecutar EXE distribuidos, acceder a servicios/dispositivos ajenos, modificar BLD07 o realizar push remoto. Utiliza medios y paquetes sintéticos o propios, dependencias controladas y red aislada cuando se necesite comprobar transporte local. No contactes proveedores ni servicios externos. X02 sigue bajo Coordinación y Worker-03; reporta una necesidad concreta de runtime o herramienta, sin repetir aprovisionamiento general.

## 4. Execution Backlog dirigido

No se crean identificadores nuevos de tareas solamente para ocupar unidades. Conserva los identificadores D01-09, D02-09 y D03-09 y las obligaciones D04/D05. Prioriza resultados sobre secuencias productivas reales; no otra ronda de predicados aislados, inventarios o pruebas duplicadas sin hipótesis. Los bloques de concurrencia y admisión pueden progresar en ramas de laboratorio independientes si no comparten cambios de fuente; concilia los cambios comunes antes de integrar.

| Prioridad | Unidad | Actividad | Criterio de evidencia |
|---|---|---|---|
| P0 | D02 | Intercalados de sesión, cancelación y respuesta tardía | Invocar rutas productivas y controlar dependencias; observar propietario y efectos reales |
| P0 | D04/D05 | Procedencia, publicación, consumo y retiro de paquetes | Contrato de identidad y propiedad, escenarios negativos, puntos de decisión verificables, fail-closed |
| P0 transversal | D01 | Cualificar ejecución de casos existentes y nuevas regresiones discriminantes | Resultado por caso y runtime; no confundir arnés, compilación y producto |
| P1 condicionado | D04 | DEFLATE estricta | Contrastar método real con los contraejemplos; propuesta/corrección justificada, sin aprobar límites experimentales |
| Preservación | D03 | Audio y argumentos FFmpeg | Mantener evidencia y regresiones necesarias; D03-F01-SPIKE reservado |

### 4.1. D02-09 — Secuencias productivas de sesión y respuesta

Trabaja sobre `HandleSession`, `CanStart`, `LaunchTranscode`, `HandleHlsFile` y `KillActiveStream`, no sobre una reproducción paralela de su algoritmo. Los predicados y generadores extraídos ya fueron compilados; preserva sus contratos. Establece el mínimo seam necesario para controlar la frontera de procesos, reloj, E/S de archivos y respuesta sin duplicar el coordinador real. Usa señales/barreras deterministas en vez de esperas arbitrarias cuando sea viable. Documenta los puntos de observación y las transiciones bajo `procLock`; no mantengas el bloqueo durante operaciones de red potencialmente lentas.

Prioriza: propietario A reemplazado por B antes de una respuesta tardía; STOP con SID antiguo; cancelación antes de que el productor quede disponible; vencimiento entre la última comprobación y el envío; cambio de SID/directorio durante HLS; fallas de terminación y limpieza que no deben afectar al sucesor. Distingue el requisito de contrato (por ejemplo, respuesta obsoleta observable frente a recursos del propietario vigente), la expectativa, la falla reproducida y la corrección. No declares resuelta la ventana de concurrencia por añadir otra comprobación no atómica. No atribuyas al seam resultados del transporte o proceso que se sustituyeron. Si se requiere un cambio de protocolo o una decisión transversal Roku, conserva la evidencia y remite la obligación a Coordinación.

### 4.2. D04/D05 — Procedencia, publicación, consumo y retiro de Installer

El candidato incluye `RevalidateProvisional` y `DiscardProvisional`, invocados después de guardar el archivo y antes de retirar el precedente. No se acepta esta comprobación como atomicidad. Caracteriza el flujo completo `CurrentUpdate`, `PostPackage`, `GetPackageBytes`, `RetireDownload` y las transiciones de selección. Identifica cómo la fuente distingue un paquete manual, embebido y descargado, y qué evidencia de identidad/autoridad debe conservar cada uno. No extiendas artificialmente la autoridad de actualización a paquetes manuales ni conviertas un archivo descargado en manual para eludir revalidación.

Establece el punto de publicación y su relación con la época de solicitud, selección y autoridad. Diseña pruebas que reproduzcan una solicitud vencida antes y después de la escritura, sustitución de selección, contenido reemplazado antes de consumir, autoridad ausente o modificada, eliminación fallida por recurso retenido y recuperación posterior. Verifica los efectos sobre el paquete anterior y el propietario actual. Debe distinguirse un retiro efectivo de un intento fallido: conservar evidencia de un recurso pendiente y evitar eliminar el paquete del sucesor. Una ruta registrada para diagnóstico no demuestra liberación. Prioriza invocar los métodos productivos y coordinar dependencias reales; las modificaciones mínimas están autorizadas cuando tengan justificación y prueba discriminante. No declares garantía de atomicidad si existe un intervalo no cubierto.

Conserva los controles `HasUpdateAuthority`, `VerifyUpdateIdentity`, `ValidateUpdatePackage`, límites, CRC y disposición fail-closed. Mantén los 16 casos originales y las expectativas de rechazo de `trailing.zip`, `concatenated.zip` y `truncated-eob.zip`. Si se dispone de runtime compatible, ejercita el método productivo real con esos contraejemplos. No incorpores automáticamente el prototipo DEFLATE ni adoptes presupuestos experimentales como límites aprobados. Cualquier propuesta nueva debe identificar la brecha exacta, límites de recursos y contraejemplos, preservar los casos válidos y las condiciones de rechazo. Si la corrección requiere una decisión reservada, entrega una propuesta separada y continúa los contratos de publicación y recursos independientes.

### 4.3. D01-09 — Ejecución y suficiencia de las pruebas

Preserva los 57 casos acumulados, incluidos los 16 casos ZIP y los nueve del arnés. No vuelvas a desarrollar CaseRunner salvo falla nueva reproducida. Prioriza la ejecución de los 48 casos productivos existentes en un entorno aislado y compatible Windows/.NET Framework 4.8; identifica sistema, arquitectura, runtime, dependencias, identidades de binario y fixtures, comando, resultados individuales y efectos. La disponibilidad de .NET 8 Linux no acredita net48, WinForms o STA. Mono/Wine no constituyen equivalencia nativa por defecto. Si es viable ejecutar una frontera real independiente en otro runtime, registra la fuente y las referencias enlazadas, equivalencia y limitación de la prueba; no simules WinForms ni sustituyas el algoritmo productivo.

Si falta Windows compatible, entrega un procedimiento mínimo reproducible y el inventario exacto de recursos que Dirección debe aportar para ejecutar la suite (sin adquirir herramientas ya recibidas). Conserva NOT_RUN por cada caso afectado y continúa con diseño, adaptación, compilación y pruebas independientes ejecutables. Ejecuta nuevamente la regresión del arnés cuando cambie el ejecutor. No atribuyas PASS productivo a una compilación ni a resultados del arnés. FAIL prevalece sobre NOT_RUN.

### 4.4. D03-09 — Preservación y dependencias

No se asigna otra investigación de audio ni de generación de argumentos ya compilados por la continuación. Conserva las pruebas y el comportamiento de `BuildTranscodeArguments` y `BuildVideoEncoderArguments` al modificar secuencias de sesión. D03-F01: AMF detectado/reportado frente a libx264 solicitado; encoder efectivo no acreditado, SPIKE reservado. No ejecutes FFmpeg con el propósito de resolver la reserva ni alteres la política de selección sin decisión específica. Únicamente añade regresiones necesarias por cambios reales o hipótesis discriminante, sin desplazar las prioridades P0.

## 5. Criterios de aceptación, estándares y entrega

Aplica `XPR-PROJECT-CODE-QUALITY-0001` v1.0.0, nombres técnicos descriptivos en inglés, convenciones C# y de otros lenguajes aplicables, documentación metodológica en español de México, RST y PlantUML en los documentos existentes según Documentation Impact. Usa Clean Code, SOLID, DRY, KISS y YAGNI según evidencia; no crees un framework adicional ni nuevos modelos Python sustitutivos. Mantén AUT-01–07, SEM-05, N01–N08 y reservas históricas en su ámbito no modificado. No retires archivos de referencia ni los EXE/ZIP originales.

Entrega: disposición individual de las actividades; hipótesis y contraejemplos; trazabilidad a métodos productivos y dependencias controladas; secuencias/intercalados y efectos observados; identidades pre/post; cambios y regresiones; resultados individuales PASS/FAIL/NOT_RUN por runtime; comandos y compilaciones; Documentation Impact y registros operativos aplicables; obligaciones nativas y decisiones reservadas concretas. Reutiliza los workspaces existentes por finalidad técnica, no crees `research/worker02/`. Preserva las evidencias originales de ILSpy con sus bytes, sin extender la excepción de espacios finales a fuentes escritas.

Conserva las cuatro variables explícitas GIT_AUTHOR_NAME, GIT_AUTHOR_EMAIL, GIT_COMMITTER_NAME, GIT_COMMITTER_EMAIL, autor Nestor Monroy, committer jcg-admin y estilo Tim Pope. Verifica Git Gate, git fsck estricto, recuperación independiente, pre/postimágenes, manifiestos y reversibilidad de los cambios. Publica los productos necesarios en `Library/Roku/workers/worker-02/deliveries/CHARACTERIZATION-0003/`, junto con checksums. Recupera los originales publicados y compara bytes. Conserva el padre común y la genealogía privada separada; no reconozcas inc-0026 ni promociones automáticamente un checkpoint privado o institucional.

No esperes la conclusión de Worker-01, Worker-03 ni la disponibilidad de todo el entorno para las actividades independientes. Si una condición es imposible en este entorno, entrega su obligación específica y conserva el trabajo material. No se establece STOP general, ni se aceptan resultados basados exclusivamente en planes. La aceptación funcional corresponde a Coordinación/Dirección.
