Continuidad de Roku Engineering y respuestas de sesión
======================================================

**Resultado para XPR-COORD-01**. Las 274 aserciones pasaron en el
intérprete sobre el candidato corregido. Al ejecutar las mismas pruebas
sobre el canal anterior fallaron 13. La diferencia incluye la segunda
reproducción que provocaba una respuesta terminal duplicada. Una
respuesta del propietario sustituido ya se descartaba en ambos casos.

* Assignment ``XPR-W01-A0001``. Control ``XPR-COORD-HANDOVER-W01-0002``.
* Despacho ``XPR-COORD-W01-CHARACTERIZATION-0001`` y su ejecución
  ``XPR-COORD-W01-CHARACTERIZATION-0001-EXECUTION-0001``, ambos v1.0.0.
* Corte de entrega del 18 de diciembre de 2026. Estado ``awaiting_review``.
  El veredicto privado sigue en ``CUSTODY_ACCEPTED_WITH_CONDITIONS``.
* Alcance de este complemento. Se incorporaron 24 aserciones de entrega
  de sesiones, tres de audio y un ejecutor que informa errores aun cuando
  brs termina con código cero. El canal conserva las correcciones del
  candidato recibido, sin otras modificaciones productivas.

Comparación controlada
-----------------------

Cada renglón cuenta comparaciones escalares de una ejecución. Las etapas
comparten casos. La última incluye las 31 aserciones históricas, 216 del
primer candidato y 27 de este complemento.

===============================  ======  ======  ======
Etapa                            Total    PASS    FAIL
===============================  ======  ======  ======
Recuperada sobre coord-0033         240     239       1
Candidato anterior en RED           247     236      11
Candidato anterior en GREEN         247     247       0
Ampliación con canal anterior       274     261      13
Ampliación con canal corregido      274     274       0
===============================  ======  ======  ======

El resultado original de 240 aserciones conserva observaciones que se
convirtieron después en criterios de regresión. No se suman las fallas de
las tres etapas. Los 247 casos recibidos conservaron etiqueta, expectativa,
valor y resultado entre cada etapa y su ampliación correspondiente.
La comparación final mantiene idénticos todos los archivos de prueba.

============================  ========  ==========  ========
Suite                         Alcance   PASS RED    PASS FIN
============================  ========  ==========  ========
audio                         R05-08            19        19
manifest                      R01-08            12        12
manifest_window               R01-08            23        23
playback_transitions          R01-08            29        31
bridge_transport              R02-08            32        32
session_ownership             R02-08            39        46
session_delivery              R02-08            22        24
audio_ownership               R05-08            39        39
track_selection               R05-08            22        22
codec_capabilities            R05-08            16        16
audio_language_priority       R05-08             8        10
============================  ========  ==========  ========

R02-08. Respuestas tardías y propiedad
---------------------------------------

La secuencia se basa en ``tests/desktop/SessionSequenceCharacterization.cs``,
líneas 116–148 de coord-0035. Se reutilizó el orden de respuestas observado
por Desktop. No se ejecutó ese servicio ni se cambió el protocolo.

1. ``RunBridgeTask`` procesa dos respuestas HTTP 200 sintéticas y produce
   dos resultados. Se transportan por JSON sin recalcular el SID. El
   servidor es ``service.invalid`` y ambas generaciones valen 17.
2. ``TryStartVodViaBridge`` crea A y después B. El control de A cambia a
   ``STOP``. Si A responde mientras B espera, el reproductor conserva B,
   mantiene visible la espera y no inicia el video.
3. En otra ejecución primero responde B. El SID ``current`` y su URL
   sobreviven a la respuesta tardía de A con SID ``previous``. Un aviso
   duplicado en cola del propio B elevaba el contador de reproducción
   de uno a dos. El candidato lo mantiene en uno y libera el propietario.
4. El STOP se dirige a ``current``. Una nueva respuesta tardía no recupera
   la sesión ni el control de reproducción. Los tiempos de espera de
   sesión y de parada ejercen una llamada a ``AsyncCancel`` cada uno.

La prueba cruza las salidas de ``components/Tasks/BridgeTask.brs`` con
``components/5ac93.brs``. Los puntos de entrada en este último son
``TryStartVodViaBridge`` (790), ``OnBridgeSessionResult`` (827),
``StopPcBridge`` (855) y ``OnControlChanged`` (2025). El cambio recibido
consume una respuesta terminal después de verificar nodo y generación.
Preserva host y SID para el cierre dirigido. En las suites de propiedad
y entrega se corrigieron siete y dos aserciones respectivamente.

R01-08. Listas y reproducción
------------------------------

``ManifestProxy.xml`` carga ``Tasks/68d2f.brs``. Se ejercitaron
``AccumulateAndBuild`` (90), ``IngestManifest`` (142) y ``AddSeg`` (210).
El retroceso 92 a 90 con un mismo origen conserva la ventana. Un origen
sustituto introduce una discontinuidad. El control de solapamiento,
URI repetidas, saltos, etiquetas GAP y CRLF retiene 24 entradas y sirve
seis. Las listas a92 y b92 de inc-0008 coinciden aunque sus segmentos
s092 difieren. El intérprete sólo recibió el texto de las listas.

En ``VideoPlayer`` dos avisos ``playing`` después de detener VOD
cambiaban el estado a ``PLAYBACK_PLAYING``. La guarda recibida en
``OnVideoState`` (1855) mantiene ``PLAYBACK_CANCELLED`` en ambos casos.

R05-08. Selección, inventario y códecs
---------------------------------------

El caso A-02 usa una PMT con los PID 257 (und) y 263 (spa). Antes,
``American English`` recibía penalización 0 por la subcadena america
y desplazaba al PID 263. El candidato asigna 800 y conserva el PID 263
en la selección automática. La orden manual de usar la primera pista
conserva el PID 257, igual que la preferencia por ``Latin America``
frente a ``spa``. Se cotejaron el inventario y los bytes de salida.
``TsAudioProxy.brs`` contiene ``PatchPmtPacket`` (639) y
``ProxyAudioPenalty`` (804). ``AudioTokenPenalty`` (603) pertenece al
reproductor. Son dos aserciones corregidas.

La inversión de una PMT con dos pistas del mismo idioma conserva el
ordinal 1 y cambia el PID de 263 a 257. Al desaparecer ese ordinal se
elige el primero. Se verificaron PAT, CRC, solicitudes caducas y cambio
de propietario. Se compararon seis paquetes de 188 bytes con los archivos
correspondientes de inc-0007, inc-0011, inc-0012 y la muestra remultiplexada.
El comando para regenerar esta última con FFmpeg 7.1.6 es el siguiente.

.. code-block:: bash

    ffmpeg -nostdin -v error -f mpegts \
      -i research/worker01/inc-0011/audio-originals/forward.ts \
      -map 0:a -c copy -metadata:s:a:0 language=und \
      -metadata:s:a:1 language=spa -streamid 0:257 -streamid 1:263 \
      -f mpegts "$work/unknown_language.ts"

``CodecProbeTask.brs`` ejerció ``RunCodecProbe`` (5),
``DetectCodecFromBytes`` (228) y ``ParseMpegTsCodec`` (250).
Los tipos de flujo alterados y las firmas de contenedor son estímulos
de lectura. Sus resultados contrastan con capacidades inyectadas.
El reconocimiento de una firma no garantiza que el archivo sea válido
ni que un dispositivo pueda decodificarlo.

Validez de la evidencia
------------------------

Se verificaron los 248 originales npm del recibo compartido, con
``brs 0.45.0`` y ``BrighterScript 0.73.9``. El restaurador de ambos
perfiles rechazó Node 24.24.0 al requerir 22.16.0. npm disponible fue
11.21.3 y el contractual es 10.9.2. El diagnóstico se ejecutó en
directorios privados, sin adquisiciones y con los archivos de bloqueo
originales. Corresponde a Worker-03 y Coordinación resolver el perfil X02.

BrighterScript validó el canal con salida cero. Se desactivaron la creación
del paquete, la copia al área de preparación y el despliegue. brs informó
nueve advertencias de herencia Task por suite. Se conservaron esos avisos
y el mensaje de timeout deliberado. La inyección se limita al inicio
del nodo, la vista, Video, eventos, transferencia, puerto, espera y
capacidades. Los XML y scripts del canal se preservaron byte por byte
en los anfitriones temporales. No hubo OTA, acceso a servicios reales
ni uso de un dispositivo físico.

Se contrastaron las suites originales con la evidencia de Coordinación.
Las 20 bitácoras del candidato previo se reprodujeron byte por byte.
La pasada instrumentada reprodujo las 11 bitácoras de la ampliación en
cada variante. En GREEN se registraron 60 funciones y 854 líneas distintas
de inicio de instrucciones productivas. La cobertura se atribuye a cada
suite. Las comparaciones históricas acreditan igualdad sin imprimir el
valor crudo. Las demás imprimen el valor esperado y el observado.

Los métodos retomados fueron el aislamiento entre casos de Maestro
0.72.0, la inicialización parcial del reproductor y el orden de trabajos
de Playlet 0.48.11, y los dobles de tareas de dd-sdk-roku 1.7.0. Se
consultaron ``BaseTestSuite.spec.bs``, ``VideoPlayerDevSeam.spec.bs``,
``JobSystem.spec.bs`` y ``Test__WriterTask.bs`` sin agregar dependencias.

Decisiones pendientes e impacto documental
-------------------------------------------

* Durante una selección activa un aviso ajeno todavía puede consumir la
  búsqueda pendiente de 31 segundos y publicar la generación en vivo.
  La identidad temporal del mismo nodo Video requiere observación nativa.
* Dos avisos ``ready`` del proxy TS vuelven a iniciar reproducción en el
  doble. El inventario anterior puede permanecer visible mientras se
  espera el siguiente. Falta decidir la política de recuperación.
* El cliente sigue aceptando una URL válida sin SID y omite el STOP sin
  destino. Verificar en conjunto el contrato de Desktop y la liberación
  remota. No se acredita cancelación real del servidor.
* ``documentation_impact.json`` propone texto con ocho destinos y sus
  preimágenes. La auditoría del workspace falla desde coord-0033 por
  una postimagen distinta. Para ``doc/architecture/audio.rst`` el registro
  espera 7,214 bytes y la referencia contiene 11,687. La divergencia se
  conserva en coord-0035 y en el candidato, sin editar el registro.
* ASIS-0007 sigue suspendida. Se preservan SEM-01 a SEM-05, seis renombres
  R100, 80 remisiones, cinco adaptaciones suspendidas y seis decisiones.
  R03 y R04 siguen bajo Coordinación. No se decide la promoción BLD07,
  el cierre funcional ni un nuevo incremento oficial.

Custodia y reproducción
------------------------

Se recuperó por separado ``worker-01-inc-0026``, con 12 ramas, 90 commits,
1,598 archivos y HEAD ``2a4656c9a9a21fd1edae55604398c134247327e0``.
Su árbol es ``e13d147b579e686a653dfb255fbca861f4835210``. No se fusionó.
El original de coord-0033 recuperó 341 commits y 4,301 archivos.
La rama previa ``6fce888873bfd11a54e6a45fe823a393cd89a7c8`` conserva
el resultado inicial. La ejecución posterior usa el despacho expreso
sobre coord-0035, con 347 commits y 4,380 archivos.

* Base común ``e73efb1dc4d87b8eb6061d74c65daca12dbc5cbd``.
* Canal RED ``720bd083210c048a7116cb1fb6ab4300e8fd121b``.
* Corrección recibida ``4fcb8a4e725fe03dbfbb6d044d9b80f8c57a4e21``.
* Padre de este complemento ``b379a77d3df52bda565f1ab2d109d271fa554d9c``.
* Pruebas congeladas ``ad2c69994d190a8aa7f283f0e36d7253df3a6844``.

El bundle incremental incluye el candidato recibido y el complemento.
Requiere sólo el repositorio restaurado de coord-0035. El diff aísla
los cuatro archivos de prueba de este complemento. La revisión final,
los árboles y las preimágenes y postimágenes están en
``execution_manifest.json``. Para recuperar desde el directorio de entrega
se definen ``checkpoint`` como ruta absoluta al directorio extraído de
coord-0035, ``tools`` como raíz de los perfiles brs y bsc y ``work``
como directorio temporal privado nuevo. Se requieren rutas absolutas.

.. code-block:: bash

    sha256sum -c checksums.sha256
    bundle="$PWD/roku-session-replay.bundle"
    bash "$checkpoint/restore.sh" "$work/repo"
    cd "$work/repo"
    git bundle verify "$bundle"
    git fetch --no-tags "$bundle" \
      refs/heads/roku-session-replay:refs/heads/roku-session-replay
    git switch roku-session-replay
    git fsck --full --strict
    python3 -B .agents/tools/git_gate.py e73efb1..HEAD
    export tools
    results="$work/green" bash tests/roku/replay_sessions.sh
    coverage=on results="$work/hits" bash tests/roku/replay_sessions.sh
    git worktree add --detach "$work/before" HEAD
    cd "$work/before"
    git restore --worktree --source=720bd08 -- "XuperTV Roku vmanguangua fixed"
    results="$work/red" bash tests/roku/replay_sessions.sh

El último comando debe devolver 1 por las 13 aserciones fallidas. Los
dos anteriores de GREEN deben devolver 0. Se usa un árbol desechable
para la comparación. Los registros ``case_results.json``, ``run_logs.json``,
``source_coverage.json`` y ``verification.json`` contienen los valores,
las salidas originales con SHA-256, la ejecución por archivo y los
controles de calidad. La revisión humana sigue pendiente.
