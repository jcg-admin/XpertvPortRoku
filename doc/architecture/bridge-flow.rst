Del formulario al reproductor
==============================

XPR-EXEC-04 · Puente. Las referencias numéricas de esta página son RID
decimales de MethodDef en B. Para consultar el 14 usar el token 0600000e
en :doc:`/engineering/decompilation-detail`. Los localizadores son líneas de assembly.cs
privado con SHA-256
1b02caca4267176b8bb85418ae7ddb2ed6bb909f29cb42d35ae083367bfc3b9e.
La comparación funcional toma como C el árbol 5650277. El registro por
método de .agents/tools/bridge_roles.py separa los efectos identificados y
la correspondencia en fuente. No se ejecutó el puente histórico.

Fuente PlantUML ``doc/architecture/diagrams/bridge-flow.puml``, versión 1.1.0 candidata; SVG pendiente de render.

Arranque de la evolución vigente
--------------------------------

Bridge no barre los directorios de su raíz temporal compartida al arrancar.
Una instancia nueva no puede acreditar la propiedad de las carpetas que ya
existen. El directorio de cada sesión se asigna al iniciar la sesión y el
retiro ordinario conserva la limpieza de la ruta de esa sesión. No se
habilita un reintento de borrado ni se adjudica una política de huérfanos.
La verificación local usa archivos y un escenario controlado de dos
instancias; la ejecución nativa de Windows y NTFS sigue pendiente.

Propiedad y decisiones
-----------------------

En el puente histórico, el hilo de UI abre el formulario y Load dispara
detección y limpieza en segundo plano. El trabajador devuelve el resultado mediante BeginInvoke.
El arranque automático depende de hallar FFmpeg. El botón de alternancia
permite iniciar manualmente la escucha. Si falta el ejecutable, el
servidor puede atender ping pero rechazar la sesión con 500. Escucha
activa y transcodificador disponible son condiciones diferentes.

El hilo de aceptación bloquea en la escucha TCP 8787. Cada aceptación
cede un cliente a un trabajador. El trabajador envuelve cliente y flujo
en bloques de liberación, lee una petición y termina. Los plazos de
recepción y envío son 10 y 15 segundos por operación. El socket de
escucha puede sobrevivir tanto a estas conexiones como al cierre de un
flujo multimedia. Es un servicio de aplicación y relevo con conversión
de contenido. Los métodos revisados no implementan un túnel genérico.

El nodo BridgeTask recibe de 5ac93.brs la variante y las sugerencias de
audio. El puente separa orígenes, encabezados por origen y comunes,
título y desplazamiento. Un objeto nulo o sin origen recibe 400. Una
excepción antes de construir una respuesta puede terminar en cierre sin
respuesta. En C se intenta con tres orígenes como máximo. El sondeo se
realiza una vez por origen y el codificador puede cambiar al de software.
El presupuesto compartido de 15.5 s evita multiplicar por cada intento
una espera independiente de arranque. No impone un plazo absoluto a
creación de procesos, cierre del sistema o entregas gráficas.

B selecciona hasta cuatro pistas y admite una lista maestra. C conserva
pistas adicionales mediante el mapa de :doc:`/architecture/groups` y entrega un flujo
multiplexado. En C cada intento genera un SID y una carpeta. El éxito
exige lista legible, referencia a segmento, duración sin la marca nula
rechazada y primer segmento mayor de 2048 bytes. Al recibir playUrl,
BridgeTask entrega el resultado al nodo consumidor que inicia PlayUrl
con formato HLS. El reproductor pide los archivos en conexiones nuevas.
La ausencia de audioCount en la respuesta actual no impide esa entrega.
La selección en el reproductor continúa sin comprobar.

La generación identifica en C al dueño del trabajo. El SID identifica el
intento visible al reproductor y la instancia Process identifica al autor
de Exited. Son tres identidades distintas. Un intento fallido sólo puede
retirar el proceso si sigue siendo dueño. El corte global invalida la
generación y separa los campos activos bajo procLock. Esperar al hijo y
borrar archivos ocurre fuera del cerrojo. Una salida tardía de B escribe
el estado compartido sin cotejar la instancia. En C se descarta cuando
el proceso dejó de ser el activo. La misma conclusión no se extiende a
las etiquetas de UI ni al corte global que no recibe SID. Un acuse de
corte no acredita que haya concluido el borrado diferido.

Transformaciones y puntos de enlace
-------------------------------------

El inventario distingue 41 nombres generados. Los RID 41 y 42 se
explican además para no confundir inicializadores y el contenedor de
audio con lambdas. Para comprobar cada relación consultar la firma, los
campos del tipo propietario y las referencias de creación o carga de
función en research/runs/managed.json. Un constructor de entorno reserva
el objeto. Las asignaciones de las capturas ocurren en el productor.

.. list-table::
   :header-rows: 1

   * - RID
     - Líneas de B
     - Construcción y momento de uso
   * - 34–37
     - 113–118, 202, 215
     - Load, FormClosing y dos clics capturan la instancia. El clic de
       corte conserva la escucha y el de alternancia cambia su estado.
   * - 38–39
     - 257, 266
     - Trabajo de preparación y devolución gráfica. El segundo delegado
       lee campos de la instancia al recibir turno.
   * - 40–42
     - 803, 92–108, 35 y 764
     - Comparador sin captura, inicialización de paleta y construcción
       del registro de pista. Son tres mecanismos distintos.
   * - 43–44
     - 361
     - Entorno por cliente. El cierre vincula el formulario con el
       TcpClient ya aceptado y lo entrega al controlador.
   * - 45–53
     - 394
     - Objeto anónimo de ping. Constructor, cinco accesores, representación
       textual, igualdad y hash. La serialización consume propiedades.
   * - 54–62
     - 530–536
     - Segundo tipo anónimo de sesión con cinco miembros en B. La
       aridad de C cambia al retirar el recuento de audio.
   * - 63–67
     - 660–813, en particular 688 y 736
     - Entornos enlazados para colección, pista actual y fin de stderr.
       El 67 recibe líneas y señala fin. El 65 completa la pista antes
       de ordenar. La espera del evento no sustituye el cierre del hijo.
   * - 68–70
     - 911, 931
     - Los eventos de diagnóstico y salida comparten proceso, escritor
       y formulario. El segundo intenta liberar el escritor. C evita ese
       archivo y comprueba propiedad antes de escribir el estado.
   * - 71–72
     - 1103
     - El trabajador de limpieza usa la ruta retirada, sin consultar
       la carpeta que después pueda pertenecer a otra sesión.
   * - 73–76
     - 1433, 1449
     - Un entorno retiene texto de transmisión y otro la línea de
       registro. La devolución al hilo de UI difiere ambos efectos.

Las funciones de valor de los dos tipos anónimos no acreditan llamadas
del cliente. El paso de los accesores al serializador puede depender de
reflexión. Las relaciones anteriores son reconstrucciones estáticas.
Las pruebas de :doc:`/architecture/transports` y :doc:`/architecture/pipes` cubren subconjuntos en el
laboratorio. Quedan pendientes cierre durante preparación y ejecución
del bucle gráfico en Windows.


Observación documental XPR-TSK-ASIS-D02-01
------------------------------------------

Conciliación documental candidata. Descripción acotada a la revisión privada de Desktop; no se atribuye automáticamente al baseline común ni se promueve la implementación.

Distinguir generación Roku (BridgeTask y OnBridgeSessionResult), época Bridge y SID. La respuesta 200 puede identificar un resultado retenido; no concede propiedad vigente. STOP sin SID es legacy y no identifica al dueño.

Revisión privada: ``d20d0d95cf3c0859026b6e542bcc14a6ad467123``.

Referencia de recepción: ``XPR-TSK-ASIS-D02-01``, incremento ``d5543471f4a00c3492477cdc50159e808310f761``. El registro ``.agents/workspace/agent-engineering/runs/coord-as-is-receipt/receipt.json`` identifica la propuesta, su preimagen, evidencia y límites. No constituye cierre funcional ni nativo.

Candidato CHARACTERIZATION-0003 sobre coord-0034
------------------------------------------------

HandleSession conserva la admisión y CanStart, pero recibe una frontera
de sondeo, lanzamiento, raíz temporal y presentación; producción enlaza
los métodos existentes. El envío usa Stream, que en producción sigue
siendo NetworkStream. HandleHlsFile permite controlar la lectura de un
segmento. KillActiveStream permite controlar la programación de la
limpieza conservando su cuerpo. No cambia procLock ni se toma el cerrojo
para escribir una respuesta HTTP.

Las seis pruebas nuevas de secuencia están compiladas, no ejecutadas.
La sustitución de A por B se programa reentrando al coordinador real en
una frontera controlada; se observa la respuesta en memoria y el SID
vigente. La prueba de respuesta tardía espera el 200 obsoleto como
contraejemplo AS-IS, no como contrato aceptado. No se ejecuta el cuerpo
real de LaunchTranscode ni se reproduce terminación de un proceso.
Quedan pendientes la cualificación del reloj, las carreras nativas,
el retiro fallido y la decisión transversal de protocolo.


Caracterización local integrada (coord-0036)
--------------------------------------------

RunBridgeTask entrega el código http_503 y la generación local al consumidor. Un éxito tardío carece de autoridad después de un resultado terminal. El rechazo de reproducción no acredita cierre del proceso remoto.

Evidencia reproducida por Coordinación sobre fuentes integradas, sin
cualificación física ni promoción institucional.
