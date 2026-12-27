Perfiles de aprovisionamiento por consumidor
============================================

XPR-W03-BUILD-0025-01. Candidato AP01--AP05 sobre
xpr-integrated-0023. La instalación privada de coord-0024 y sus 248
originales Linux (176 brs, 100 bsc, 28 compartidos) se preservan. Los
archivos históricos de Node, Python, uv y .NET no cambian.

Restauración privada y activación
---------------------------------

El perfil XPR-OP-NODE22-NPM10-0001 usa Node 22.16.0/npm 10.9.2. El
recibo de coord-0024 y ambos archivos de originales se verifican antes
de restaurar. La entrada private_node_restore.py sólo reproduce dicho
recibo, selecciona un lote, copia y reverifica sus originales y llama
al mismo núcleo restore_node que offline_provision.py. No concede
admisión de custodia ni activación. Se mantiene el control independiente
de aprobación del aprovisionador normal. Se corrige el conflicto de
configuración global/usuario de npm mediante dos archivos privados
vacíos distintos. Se deshabilitan configuraciones npm heredadas,
NODE_OPTIONS y NODE_PATH durante la instalación.

El árbol instalado incluye huellas de archivos, permisos, rutas y
referencias de enlaces internos, además de package.json y el lock.
La activación requiere la identidad adjudicada del árbol completo y
la del ejecutable efectivo. El procedimiento no acredita resistencia a
un atacante concurrente que modifique la instalación privada.

La restauración se realiza en destino nuevo fuera del repositorio::

   python3 -B build/toolchain/private_node_restore.py brs \
       /ruta/originales /ruta/npm-complete-receipt.json /ruta/brs \
       --receipt-sha256 3226f4274c41777632dd83db80500984eaa54189c9384d82811865add3192b0f

Para bsc se selecciona otro destino privado. Sólo utilizar el perfil y
recibo adjudicados por Coordinación; no generar aprobaciones a partir
de las huellas calculadas por el Worker. No publicar node_modules ni
originales dentro de Git. La sesión de activación exige su propia
adjudicación; las rutas legacy se crean sólo cuando se autorizan.

Frontera de cualificación
--------------------------

Los ocho casos de licencia sin aviso nominal se investigaron sobre sus
originales. errno e isarray contienen texto MIT y copyright en README;
memory-fs identifica copyright y una referencia MIT. Los otros cinco
sólo tienen declaración y referencia de procedencia, sin texto exacto
verificado de la versión. Se requiere revisión de Dirección y no se
atribuye aprobación jurídica ni auditoría de vulnerabilidades a los
metadatos. El receptor conserva las huellas originales y el inventario
histórico de 287 distribuciones. Python 3.13 sigue sin lock operativo.
SDK y net48 son precondiciones para PE, independientes de brs/bsc.
La ejecución de brs no acredita SceneGraph nativo ni habilita X01.

Conciliación de Coordinación (coord-0027)
-----------------------------------------

La implementación se integra como mecanismo sujeto a autorización,
no como autorización de los lotes. La sonda de versión de npm también
requiere depurar NODE_OPTIONS, NODE_PATH y configuración npm heredada.
Antes de una activación Node, retirar explícitamente NODE_OPTIONS y
NODE_PATH de la sesión; el verificador rechaza ambos valores no vacíos.
No evaluar exportaciones de fixtures como autorizaciones reales.


Observación documental XPR-TSK-ASIS-D05-02
------------------------------------------

Conciliación documental candidata. Descripción acotada a la revisión privada de Desktop; no se atribuye automáticamente al baseline común ni se promueve la implementación.

Cuatro declaraciones Desktop y cinco fuentes de arnés cotejadas con native-obligations.json de inc-0017; no se construyó distribución ni se alteró clasificación N4/N5.

Revisión privada: ``d20d0d95cf3c0859026b6e542bcc14a6ad467123``.

Referencia de recepción: ``XPR-TSK-ASIS-D05-02``, incremento ``d5543471f4a00c3492477cdc50159e808310f761``. El registro ``.agents/workspace/agent-engineering/runs/coord-as-is-receipt/receipt.json`` identifica la propuesta, su preimagen, evidencia y límites. No constituye cierre funcional ni nativo.


Nota de cualificación XPR-TSK-ASIS-Q01-02
-----------------------------------------

En los dos fixtures sintéticos de inc-0019 la CLI pasa de dos copias a una, la API mantiene una y check-only cero. Son bytes lógicos observados, no benchmark ni RSS.

Referencia: ``XPR-TSK-ASIS-Q01-02``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.


Nota de cualificación XPR-TSK-ASIS-Q02-01
-----------------------------------------

Optimized (-optimize+) y diagnostic (-optimize-) conservan el mismo ZIP fijado y PE distintos; SDK 8.0.428, net48 1.0.3 y bsc 0.73.9 son las referencias históricas.

Referencia: ``XPR-TSK-ASIS-Q02-01``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.


Ambientes de ingeniería
-----------------------

Los perfiles de ``build/environments/`` delimitan entradas, resultados y
operaciones. No son autorizaciones ni reemplazan los perfiles de
herramientas por consumidor. C06, Quality Gate y BLD07 conservan su alcance.

* **Development:** adquisición explícita de insumos autorizados y trabajo
  sobre fuentes. El almacén de herramientas es privado.
* **Test:** entradas verificadas ya disponibles y comprobaciones offline.
  Los resultados identifican la revisión y el alcance; no son distribuibles.
* **Staging:** revisión offline de entradas y evidencias de admisión.
  La construcción y la instalación siguen bloqueadas.
* **Production:** construcción, promoción y entrega reservadas a Dirección.
  Seleccionar este perfil no desbloquea ninguna operación.

No se restaura desde red como consecuencia de iniciar pruebas. Para preparar
las pruebas nativas sin empaquetar Bridge, consulta :doc:`/quality/windows-verification`.
