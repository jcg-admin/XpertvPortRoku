Sesiones de Bridge y eventos tardíos de Video
==============================================

XPR-WORKER-01 · Entrega para XPR-COORD-01 · 19 de diciembre de 2026

**Resultado local**. En el candidato corregido pasaron 352 aserciones.
En la misma batería, antes del cambio, fallaron diez. La recepción
de esta entrega y su adjudicación siguen a cargo de Coordinación.

* Assignment ``XPR-W01-A0001``.
* Control ``XPR-COORD-W01-CHARACTERIZATION-0001-EXECUTION-0001`` v1.0.0.
* Referencia operativa ``coord-0035``, HEAD
  ``e73efb1dc4d87b8eb6061d74c65daca12dbc5cbd``.
* Padre de la ampliación ``957acef6422309f20f23deb05338116d93d93707``.
  Los 12 archivos de esa entrega se recuperaron de Library y coincidieron
  byte por byte. Se conservaron en su directorio original.
* Rama candidata ``roku-playback-ownership``. La custodia privada
  ``worker-01-inc-0026`` se mantiene separada.

Qué se reprodujo
------------------

A inicia video. B sustituye a A sin cambiar de servidor ni de generación.
El reproductor dirige el STOP de A al SID anterior y descarta su respuesta
tardía. Sin embargo, el mismo nodo Video todavía puede suministrar un
aviso de A mientras B espera. Antes de la corrección, ``playing`` cambiaba
la carga de B a reproducción y apagaba el indicador de espera.
``finished`` podía terminar esa carga.

En el segundo recorrido, ``RunBridgeTask`` recibe una respuesta HTTP 503
sintética para B y entrega ``http_503`` junto con la generación 17. El
consumidor rechaza los éxitos en cola de A y B. Aun así, ``buffering``
y ``playing`` podían sustituir el estado ``nocodec`` y la falla de VOD.
Una tercera secuencia aisló el caso STOP después del rechazo, sin avisos
intermedios.

La corrección se limita a ``OnVideoState`` en
``components/5ac93.brs``, líneas 1855 a 1865 del commit GREEN. En VOD se
descartan avisos mientras el Task de sesión está pendiente. Si VOD ya
falló, se protege el rechazo del puente y el caso sin contenido después
de STOP. Se mantiene la protección anterior de la cancelación. Al llegar
una URL válida se aceptan los avisos de la sesión nueva. También pasa el
reintento posterior a una falla. No se cambió el protocolo Desktop.

Comparación con pruebas congeladas
-----------------------------------

============================  =======  =========  =========  ======
Área                          Previas  Añadidas   PASS RED   GREEN
============================  =======  =========  =========  ======
R01-08 HLS y estados               66         25         91      91
R02-08 Bridge y propietario       102         33        125     135
R05-08 audio y códecs             106         20        126     126
Total                             274         78        342     352
============================  =======  =========  =========  ======

Las 274 aserciones anteriores preservaron sus valores, expectativas y
veredictos en ambas ejecuciones. Se verificaron las 19 históricas de
TsAudioProxy y las 12 de ManifestProxy, incluidos los nombres y las
huellas de las bitácoras de referencia. Cada fila de caso representa una
aserción. Las repeticiones instrumentadas no aumentan el total.

* **R01-08**. ``AccumulateAndBuild`` y ``FetchManifest`` usaron el
  XML real de ManifestProxy y el script ``Tasks/68d2f.brs``. La
  transferencia de red se sustituyó en memoria. Se contrastaron los
  tres intentos, el cambio al origen alterno con una secuencia menor,
  las cabeceras propias de cada origen, la repetición de la lista y
  la conservación de la ventana ante indisponibilidad de ambos orígenes.
  El regreso al primario dejó una segunda discontinuidad.
* **R02-08**. ``Tasks/BridgeTask.brs`` procesa dos éxitos y un rechazo
  bajo control del transporte. El reproductor recibe por JSON las salidas
  de ``RunBridgeTask``. Intervienen ``TryStartVodViaBridge``,
  ``OnBridgeSessionResult``, ``OnVideoState`` y ``OnControlChanged``.
  Sólo el reintento adapta explícitamente la generación de una copia del
  éxito. Se observaron el SID, la URL, el dueño, el indicador de espera,
  el estado publicado y el número de solicitudes de reproducción.
* **R05-08**. ``ScanAndPatchChunk`` de ``Tasks/TsAudioProxy.brs``
  descartó una PMT huérfana, un PID ajeno y una entrada incompleta.
  Una PAT con CRC alterado no adquirió el programa. La tabla válida
  preservó el PID 263 en el ordinal 1. ``Tasks/CodecProbeTask.brs``
  reconoció la firma MPEG-2 desplazada tres bytes y distinguió entre
  reconocimiento del formato y capacidad inyectada. Se incluyeron
  controles de PMT truncada, PID distinto y alineación incorrecta.

Controles de causalidad
-------------------------

Se eliminó una sola condición en cada copia desechable del anfitrión de
``session_delivery``. Las 54 expectativas permanecieron iguales.

* Sin la comprobación de solicitud pendiente reaparecieron tres fallas.
* Sin proteger el rechazo de Bridge reaparecieron cinco.
* Sin proteger el contenido retirado reaparecieron tres.

La aserción ``Failure survives stop`` falla en dos recorridos. La unión
de los tres conjuntos contiene las mismas diez fallas de RED. Cada copia,
línea eliminada, resultado y salida se identifica en ``verification.json``.

Evidencia y límites
---------------------

El SHA-256 del despacho es
``31930d6a3867361d0609577db0f6d17be7a9d84f4e271a630f232afc2cfbf141``.
El archivo de coord-0035 coincide con el recibo y su inventario de
4,380 rutas. Se comprobaron los 248 paquetes npm con SHA-256 y SHA-512
y los dos archivos de bloqueo. Se reutilizaron las instalaciones privadas
de ``brs 0.45.0`` y ``BrighterScript 0.73.9``. La restauración exacta
falló en ambos perfiles por Node 24.24.0 frente al 22.16.0 requerido.
Se encontró npm 11.21.3 frente al 10.9.2 requerido. Queda pendiente la
cualificación del perfil por Worker-03 y Coordinación. No hubo adquisiciones.

BrighterScript validó el canal sin crear paquete, copiar al área de
preparación o desplegar. La salida fue cero. brs devolvió cero aun
cuando diez aserciones fallaron. El ejecutor devolvió 1 en RED y 0 en
GREEN. Las 11 bitácoras de brs de cada etapa fueron idénticas a las
de su pasada instrumentada. GREEN ejerció 61 funciones y 884 líneas
distintas de inicio de instrucciones. La atribución es por suite.
Se preservaron las nueve advertencias de herencia Task por suite.

La caracterización local usa nodos del intérprete, eventos controlados,
una vista parcial y respuestas sintéticas. Siguen sin ejecutarse la
planificación nativa de Task, el transporte real, la cancelación remota,
la reproducción física, la salida audible y la validación de hardware.
La corrección no identifica por sí sola avisos del video anterior que
lleguen después de instalar la nueva URL. Siguen abiertos la recepción
de una URL sin SID, ``ready`` repetido del proxy TS y la visibilidad del
inventario anterior mientras se espera otra notificación.

``documentation_impact.json`` propone siete destinos y conserva sus
preimágenes. La auditoría del workspace repite la discrepancia previa
de postimagen. En ``doc/architecture/audio.rst`` se esperaban 7,214 bytes
y la referencia contiene 11,687. No se modificaron los documentos
compartidos, la referencia privada, R03 ni R04. ASIS-0007 sigue suspendida.
La revisión humana, la adjudicación y la promoción permanecen pendientes.

Reproducción desde Git
------------------------

* RED ``db56493ff5ac1f8e80cb2f8d28f561d3f89e8fcc``.
* GREEN ``13401af4dcfbc3466220d70611127476fc3837b3``.
* Árbol de pruebas común ``ba1ce41bc48fcb7c8e313eb73d18f93071faee8e``.

El bundle contiene la rama candidata con su historia completa. El
manifiesto externo registra HEAD, árbol, padre, cambios y SHA-256. Desde
el directorio de entrega se usan rutas absolutas. ``work`` debe apuntar
a un directorio temporal nuevo y ``tools`` a los perfiles brs y bsc.

.. code-block:: bash

    sha256sum -c checksums.sha256
    bundle="$PWD/roku-playback-ownership.bundle"
    git init -q "$work/repo"
    cd "$work/repo"
    git bundle verify "$bundle"
    git fetch --no-tags "$bundle" \
      refs/heads/roku-playback-ownership:refs/heads/roku-playback-ownership
    git switch roku-playback-ownership
    git fsck --full --strict
    python3 -B .agents/tools/git_gate.py e73efb1..HEAD
    export tools
    results="$work/green" bash tests/roku/replay_sessions.sh
    coverage=on results="$work/hits" bash tests/roku/replay_sessions.sh
    git worktree add --detach "$work/red-tree" db56493
    cd "$work/red-tree"
    results="$work/red" bash tests/roku/replay_sessions.sh

El último comando reproduce deliberadamente la salida 1. Los archivos
``case_results.json``, ``run_logs.json`` y ``source_coverage.json``
permiten cotejar cada resultado. ``video_state.diff`` aísla la corrección,
``playback_ownership.diff`` incluye las pruebas nuevas frente al padre y
``coord_channel.diff`` contiene los cambios de canal y pruebas frente a
coord-0035 sin los expedientes de ejecución.
