Ampliación de caracterización Roku
=================================

:Agente: XPR-WORKER-01
:Assignment: XPR-W01-A0001
:Control: XPR-COORD-W01-CHARACTERIZATION-0001 v1.0.0
:Precedente: ASIS-0007; R01-08, R02-08, R05-08

Conserva las 31 aserciones históricas (19 TsAudioProxy, 12 ManifestProxy).
Reproduce las suites tests/roku/ sobre la fuente real con brs 0.45.0 y
valida el canal con BrighterScript 0.73.9; no despliegues ni empaquetes.
Amplía casos discriminantes de ManifestProxy/VideoPlayer para transiciones
HLS, discontinuidades, duplicados y estados; BridgeTask para SID,
correlación, respuestas tardías y cancelación; TsAudioProxy/CodecProbeTask
para capacidades, selección de pistas y cambio de propietario. Localiza
scripts mediante XML real, identifica funciones y aserciones por revisión.
Usa seams mínimos sólo donde sean necesarios y demuestra preservación de
comportamiento; no reproduzcas el algoritmo en Python ni crees sustitutos
SceneGraph presentados como resultados físicos. Separa casos interpretables,
compilables y dependientes de un Roku físico. R03/R04 permanecen en
Coordinación. Conserva las remisiones y destinos históricos.

Autoridad y custodia
--------------------

Aplica XPR-COORD-LOCAL-ENGINEERING-0001 y el estándar de código vigente.
Conserva Assignment, Ownership y genealogía privada; no sustituyas el
padre ni mezcles automáticamente el repositorio común. Recupera la
referencia operativa de Coordinación desde Library/Roku/project-checkpoints/
coord-0033/ y verifica su SHA-256, HEAD, árbol y manifiesto antes de usarla.
Si falta el padre privado, preserva lo recuperado y reporta la condición;
continúa las tareas independientes desde una referencia separada verificada.
No hay aprobación de publicación BLD07, OTA, push ni operación sobre
servicios o dispositivos ajenos. Entrega evidencias, cambios, comandos,
resultados por caso, limitaciones, disposición documental y custodia Git
recuperable; conserva fuentes originales y no inventes ejecuciones.
