Actualización OTA y vigencia de la sesión
=========================================

WS12 y WS08 · N-01 reproducido y corregido en escritorio. El informe
:doc:`/architecture/network` conserva el comportamiento anterior. La prueba cubre la
decisión que recibe la pantalla de diagnóstico. Queda por confirmar su
presentación física en Roku.

Contrato de la tarea y la escena
--------------------------------

En ``components/Tasks/OtaKitTask.brs`, ``RunOtaCheck`` publica los campos de
resultado antes de ``done``. La escena recibe el aviso en ``OnOtaDone``
de ``components/29bd4.brs``. El dato que consume ``Fill`` al mostrar el
diagnóstico en ``components/03fa1.brs`` es ``otaInfo``.

.. list-table::
   :header-rows: 1

   * - Resultado del kit
     - Estado de la tarea
     - Mensaje verificado
     - Efecto
   * - Respuesta vacía
     - ``error_red``
     - sin red
     - Conserva preferencia del portal.
   * - Rechazo al analizar o guardar
     - ``kit_invalido``
     - kit rechazado
     - Sin alta ni cambio de preferencia.
   * - Mismo contenido
     - ``ok_al_dia``
     - al dia
     - Sin alta incluso con renovación forzada.
   * - Cambio guardado
     - ``ok_actualizado``
     - actualizado v3 en la prueba
     - Borra la preferencia y evalúa renovar.

Antes de la corrección, la escena suponía que el kit estaba al día si
no había cambio y el error no era de red. La tarea sí distinguía el
rechazo. Se corrigió el consumidor para reservar el éxito sin cambios a
``ok_al_dia`` y dejar un mensaje neutro ante estados desconocidos. Cambiar
el contrato de la tarea habría mezclado la causa del rechazo con el
texto de la interfaz. El anuncio de una compilación más reciente se
agrega de manera independiente, incluso cuando se rechazó el kit.

Reproducción y evidencia
------------------------

Desde la raíz, con el historial disponible y brs 0.45.0 instalado según
:doc:`/quality/recovery-verification`, ejecutar::

   python3 -B .agents/tools/ota.py

``research/runs/ota.log`` registra tres discrepancias en 69f16db y cero en
el árbol corregido. El programa exige reproducir únicamente esas tres
discrepancias históricas y falla si el árbol actual tiene alguna.
Ejecuta las funciones originales de ambas revisiones en directorios
temporales. El manifiesto local es sintético, con compilación 49. Las
columnas de cada diferencia son estado, texto y secuencia de tiempos de
espera solicitados en milisegundos, limpiezas de preferencia y altas.

* Siete escenarios de kit por tres manifiestos (ausente, 49 y 50)
  verifican 21 combinaciones. Se incluyen cambio de versión de sesión,
  renovación forzada y alta ya en curso.
* Tres escenarios adicionales ejecutan ``v4a26`` con registro vacío,
  versión anterior y versión vigente. Se esperan falso, falso y verdadero.
* Los dobles sustituyen transporte, persistencia, alta, configuración y
  limpieza del portal. Se invoca el consumidor en secuencia. La prueba
  no mide latencia, durabilidad ni el despacho paralelo de SceneGraph.

Procedencia y recuperación tras interrupciones
----------------------------------------------

La siguiente matriz proviene de lectura estática. Las referencias K
corresponden a ``source/72ab4.brs`` y O a ``components/Tasks/OtaKitTask.brs``.

.. list-table::
   :header-rows: 1

   * - Fase
     - Comportamiento del código
     - Comprobación pendiente en Roku aislado
   * - Adquisición, O:5–24 y 51–86
     - Kit y manifiesto usan URL independientes. Los valores de fábrica
       apuntan a GitHub Raw de otro propietario. El kit activo puede
       sustituirlos. Cada GET requiere 200 y cancela al vencer su espera.
     - Registrar únicamente origen lógico y resultado. Cortar la segunda
       descarga y verificar que se mantiene la decisión del kit.
   * - Compatibilidad, K:18–27 y 64–75
     - Requiere contenido interpretable con operaciones y clave. El piso
       de versión es el paquete incluido. La decisión de cambio compara
       contenido con el kit activo. Una descarga con versión intermedia
       puede sustituir otra superior a la del paquete.
     - Acordar si se admite retroceso. Probar versiones inferior, igual e
       intermedia con datos propios antes de modificar esa regla.
   * - Escritura, K:15–17, 35–46 y 76–90
     - Prueba primero almacenamiento de caché y luego temporal. Relee y
       compara el contenido antes de registrar ruta y generación. Esto
       verifica la copia local. La procedencia del archivo requiere
       evidencia independiente.
     - Interrumpir entre escritura y registro. Revisar tras reinicio qué
       versión se selecciona. No asumir que la escritura es atómica.
   * - Lectura, K:47–63 y 101–127
     - Reutiliza la caché en memoria si coincide la generación. Al releer,
       si el archivo registrado desapareció o no sirve, vuelve al paquete
       válido y limpia la preferencia. Sin ninguno válido devuelve
       ``invalid``.
     - Simular pérdida del temporal entre ejecuciones y comprobar la
       selección desde el paquete antes de reintentar la descarga.

Sesión, expiración y concurrencia
---------------------------------

* K:131–153 guarda la sesión en el registro y la lee al arrancar. La
  comprobación local exige usuario y versión coincidente. No mide una
  fecha de vencimiento. En ``components/29bd4.brs``, la acción ``wipe``
  elimina el estado local e inicia otra alta. No se acredita una
  revocación remota al cerrar.
* ``Api_ParseOp`` en ``source/a7f19.brs`` y K:236–257 disparan
  ``sessionStale`` para los códigos de renovación. Otros errores de
  aplicación pueden dispararlo una vez por intervalo de 1,800 segundos.
  Ese límite regula intentos y no representa la vida útil de la sesión.
* ``CheckOtaKit`` evita consultas simultáneas y separa sus inicios por al
  menos 60 segundos. ``OnSessionStale`` puede iniciar un alta mientras la
  tarea OTA sigue pendiente. Si llega un cambio de kit durante el alta,
  ``OnOtaDone`` omite una segunda alta. La prueba verifica esa omisión,
  pero no demuestra que la respuesta pendiente pertenezca al kit nuevo.
* ``RenewFailed`` conserva la sesión si aún satisface el criterio local.
  En otro caso reintenta con espera creciente hasta 60 segundos. El
  éxito detiene el temporizador. Para evaluar la recuperación completa,
  invertir el orden de las respuestas de alta y OTA en equipo autorizado,
  comprobar una sola sesión coherente y verificar la recarga de inicio.
  Repetir con cancelación y reinicio antes de la respuesta.


Observación documental XPR-TSK-ASIS-D04-02
------------------------------------------

Conciliación documental candidata. Descripción acotada a la revisión privada de Desktop; no se atribuye automáticamente al baseline común ni se promueve la implementación.

Separar actualización ZIP con autoridad, selección local/embebida, instalación mediante Digest y OTA de kit/publicador. La ruta manual no acredita las mismas comprobaciones de HasUpdateAuthority.

Revisión privada: ``d20d0d95cf3c0859026b6e542bcc14a6ad467123``.

Referencia de recepción: ``XPR-TSK-ASIS-D04-02``, incremento ``d5543471f4a00c3492477cdc50159e808310f761``. El registro ``.agents/workspace/agent-engineering/runs/coord-as-is-receipt/receipt.json`` identifica la propuesta, su preimagen, evidencia y límites. No constituye cierre funcional ni nativo.
