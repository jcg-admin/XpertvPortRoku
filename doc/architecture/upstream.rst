Integración y propiedad de flujos
===================================

La revisión de wastrike en hgarpersonal-ops/XpertvPortRoku se integró por
selección de fuentes en integrate-05. Las entradas de Git fueron
8656d3bb872afe61fb414027eef11d229d849767 (ancestro),
9f85e2c8405b5632a595e0c3146fb6f9da3b4cff (local) y
3c40d67900dc63969b6144611c33dfb6d30b9a0f (D). Hay 29 y 1 commits
exclusivos respectivamente. Se conservaron los objetos externos fuera
de la historia de main. Para repetir el contraste en un clon completo::

   git fetch https://github.com/hgarpersonal-ops/XpertvPortRoku.git 3c40d67900dc63969b6144611c33dfb6d30b9a0f
   python3 -B .agents/tools/upstream_review.py | cmp - research/runs/exec05/upstream.json
   python3 -B .agents/tools/legacy_stop.py | cmp - research/runs/exec05/legacy.log

El JSON contiene las tres identidades de blob por ruta, ausencias, conflictos
y estadísticas de las 19 rutas (+2307, −255). Los conflictos textuales se
limitaron a 5ac93 y los dos fuentes C#. La resolución preservó los siguientes
contratos incluso en rutas que Git podía combinar automáticamente.

.. image:: diagrams/upstream.svg
   :alt: Límites entre el canal, el origen y los procesos del PC

Decisiones y recorrido
------------------------

* Inicio. 29bd4 inicia PlayStartupIntro con Timer de 0,5 s hasta
  OnIntroTimeout. Se acepta el arranque silencioso de D y se conserva
  intro.mp3 como recurso histórico. HomeScreen.xml y b540f incorporan
  la paleta y los controles. 17c82 actualiza el reloj desde OnClockTick
  con FormatClock12h de d29a3. En brs 0.45.0 Right("05", 2) produjo
  "0". Se anteponen dos ceros para conservar ambas cifras. El ensayo
  home_contracts cubre los 1440 minutos sin atribuir el defecto a Roku.
* Navegación. El foco del menú y las tarjetas de 17c82 preceden a
  LoadVodPage. OnVodPageResp entrega el lote y OnVodPageError atiende
  el fallo. Se conservan la renovación de sesión y el estado OTA.
  Para itemData, v4a32 de 72ab4 sustituye el tipo cero de la plantilla
  compacta y escapa el texto. Cuatro entradas simuladas cubren ausencia,
  vacío, operación ajena y caracteres especiales. Queda por confirmar
  la forma de cada plantilla de servicio. Véase :doc:`/analysis/catalog`.
* VideoPlayer.xml y 5ac93 adaptan progreso, audio y calidad. El usuario
  elige variante o pista y LaunchVodStream entrega contenido a Video.
  Cada par XML y BRS de :doc:`/architecture/ts-proxy` y :doc:`/architecture/duration` se valida al
  empaquetar. Un fallo del proxy permite volver al origen y una duración
  inválida no sustituye la vigente. Se cancelan las tareas al retirar
  el contenido. La generación y el nodo limitan las entregas tardías
  según :doc:`/architecture/player-integration`.
* Puente. Se conserva XuperTvBridge.cs local tras contrastar la fuente
  D con B en :doc:`/architecture/desktop-delta`. Seis pistas, vencimiento y cancelación
  siguen bajo prueba. No se adopta audioCount basado sólo en el sondeo.
  El dueño de la sesión retira el flujo, tuberías y proceso al cambiar de
  reproducción. Véanse :doc:`/architecture/bridge-flow`, :doc:`/architecture/pipes` y :doc:`/architecture/session-race`.
* Instalación. Se conserva XuperTvInstaller.cs con selección explícita,
  respaldo integrado y versión leída del recurso. Fijar 49 como en D
  describiría mal el candidato 50. Los dos ZIP y ambos EXE externos
  quedan como referencias separadas en :doc:`/engineering/external-reconciliation`. Las aperturas,
  errores y cierres simulados se documentan en :doc:`/architecture/installer-flow`.
* Publicación. Se excluye el cambio de publicar_ota.py, incluido el
  tratamiento de PermissionError que permitiría anunciar éxito parcial.
  La simulación de sync_and_push usa sólo la función de blob fijado con
  dobles de rutas, copias y procesos. En una ruta personal fija ejecutaría
  pull con rebase, copiaría tres artefactos omitiendo v3, reemplazaría
  cuatro directorios y ejecutaría add -A antes de mirar el estado. Podría
  incluir cambios ajenos. El caso limpio termina sin commit, el sucio
  llega a push y los errores en pull o commit impiden la fase siguiente.
  Se mantiene construcción aislada, validación por manifiesto y selección
  explícita. La distribución requiere autorización aparte.

Sesiones y cierre
-------------------

En D, StopPcBridge vuelve a consultar la configuración y omite el SID.
Al invertir dos entregas, legacy_stop reprodujo la URL vieja y dirigió
la parada al host cambiado. El integrado mantuvo la URL nueva y envió
s1 al productor. BridgeTask agrega X-XuperTV-Sid sólo si está disponible.
OnControlChanged puede detener una petición aún sin respuesta porque
bridgeUsed se activa antes de recibir el SID. Es un consumidor efectivo
del contrato global además de D. En el puente, /stop sin SID retira la
sesión activa. El ensayo session_stop observa 200 y EOF. Un SID vencido
recibe 409 y conserva al productor. Una evolución compatible requeriría
negociar cancelación por identificador de petición previo a la respuesta
y conservar la ruta antigua para clientes anteriores.

Los blobs de ManifestProxy y BridgeTask se mantienen. D no añade
identidad de productor HLS. El UUID de la ruta TS distingue tareas,
sin resolver el reinicio de una lista en el mismo origen. Se preservan
las 46 ventanas de :doc:`/analysis/epochs-detail` y el rechazo de siete eventos retirados.
Sigue pendiente una señal inequívoca del productor antes de rebobinar.

El catálogo :doc:`/architecture/transports` registra 428 operaciones estáticas en 135
funciones. Una escucha espera clientes y una conexión persistente
puede seguir atendiendo una sesión. El proxy TS interpreta HTTP y cambia
la PMT. El puente retransmite una salida de FFmpeg. Ninguno de esos
hechos demuestra un túnel transparente o una fuga. Para declarar un
recurso huérfano falta observarlo tras retirar propietario y finalizar
el cierre. En Roku se debe correlacionar generación, socket, temporales
y tiempo de cierre. En PC se suman proceso, descriptores e hilos.
