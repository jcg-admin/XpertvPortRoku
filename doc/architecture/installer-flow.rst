Instalador · tareas, cierres y estado
======================================

CC16, CC18 y CC19. R seguido de un número decimal identifica la fila
MethodDef del instalador histórico. Por ejemplo, R65 es 06000041 en
hexadecimal. Consultar la identidad de :doc:`/engineering/decompilation-detail` antes de
resolverla. .agents/tools/installer_roles.py distingue B de C en 5650277.
El diagrama incorpora además el control de vigencia de XPR-EXEC-04.
Representa los servicios mediante dobles. No registra tráfico de un
dispositivo físico.

Fuente PlantUML ``doc/architecture/diagrams/installer-flow.puml``, versión 1.1.0 candidata; SVG pendiente de render.

Correspondencia con la unidad completa de ILSpy
------------------------------------------------

Los localizadores siguientes corresponden a assembly.cs del instalador
de 35631 bytes. Los 36 miembros generados se reparten entre 15
constructores auxiliares y 21 delegados. R58 pertenece al inicializador
de clase y se contabiliza fuera de esos 36. Los constructores auxiliares
invocan el del objeto base. Las escrituras de las capturas se encuentran
en los métodos que preparan los delegados. Asociar esas escrituras al
constructor produciría un orden de inicialización incorrecto.

.. list-table::
   :header-rows: 1
   :widths: 18 26 56

   * - Líneas en B
     - Filas
     - Relación comprobada
   * - 110–346
     - R52–56
     - Shown, selección de equipo, visibilidad, consulta y restauración
       del paquete usan la instancia de ventana. No requieren un objeto
       independiente para cada evento.
   * - 517–600
     - R59–67
     - R60 trabaja con ventana y modo. R62 retiene la versión. R65
       enlaza ruta, bytes y versión con el contexto inicial. R67 captura
       la excepción para informar el error diferido.
   * - 601–724
     - R57 y R68–73
     - R69 reemplaza la lista desde la interfaz. R73 referencia el
       conjunto común, el monitor del lote y el destino individual.
       El evento de finalización llega como parámetro del trabajador.
   * - 824–876
     - R74–77
     - R75 consume la instantánea y devuelve equipo, explicación y
       resultado a R77. Las preferencias se guardan desde los campos
       visibles, que pueden cambiar durante la prueba.
   * - 877–975
     - R78–84
     - R79 usa el paquete ya leído. R80 y R81 actualizan el progreso
       desde el contexto exterior. R83 y R84 retienen además equipo,
       resumen y decisión del contexto interior.
   * - 976–1014
     - R85–88
     - R86 proyecta el mensaje de error en la ventana. R88 conserva
       un destino de apertura independiente de la transferencia.

Para contrastar, ejecutar desde la raíz con build/env.sh activo::

   python3 -B .agents/tools/method_context.py Installer 06000041
   python3 -B .agents/tools/method_context.py Installer 06000049
   python3 -B .agents/tools/method_context.py Installer 0600004f

La relación se apoya en los destinos de carga de función del CIL, los
campos de los tipos anidados de research/runs/managed.json y las ramas
de los cuerpos por token. Una lambda puede aparecer tanto en la unidad
del llamador como en la salida individual. El inventario usa una sola
fila por token.

Contratos y límites de propiedad
---------------------------------

R51 establece el bucle de mensajes. R19 prepara la política del cliente
HTTP y tolera fallas al configurar el protocolo. R20 conecta eventos.
R27–29 conservan dirección y usuario en el perfil local. R25 y R26
reenvían acciones al hilo de ventana. El indicador de ocupación limita
botones, pero deja campos editables y no cancela tareas en curso.

La versión 49 fija de B se sustituyó en C por la versión del recurso.
R30 sólo comprueba presencia. R31 prioriza archivo seleccionado existente,
recurso y copia vecina. Si una ruta elegida desaparece puede enviar otro
paquete. La etiqueta visible por sí sola no identifica los bytes. R60
puede concluir después de una elección del operador. En la corrección de
XPR-EXEC-04 la devolución comprueba la generación al ejecutarse en la
interfaz. Una tarea obsoleta puede consumir tiempo de red aunque pierda
el derecho a modificar la selección.

R35 conserva candidatos únicos y espera el lote. El trabajador R73
señala fin en finally. Señalar no dispone el evento. Verificar aparte
su vida tras la espera. R37 lee la identidad, R38 tolera etiquetas
ausentes y R39 presenta las capacidades estimadas. La estimación del
modelo no certifica reproducción. R40 inicia una prueba sólo si hay
destino. R75 condiciona la siguiente comprobación al estado de desarrollo.

R41 obtiene bytes antes de encolar R79. Un error de lectura anterior
al envío queda fuera del manejador de R79. Las publicaciones de avance
35, 65 y 100 se programan por separado. Un 100 puede preceder a un
rechazo. R50 resume texto, mientras R79 decide el resultado. R84 espera
al cierre del diálogo para liberar controles. R86 los restablece antes
del aviso. R43 y R88 sólo comprueban la petición de apertura. El arranque
de source/main.brs y la creación de MainScene ocurren en el canal, sin
acuse de reproducción asociado a ese resultado HTTP.

En B las regiones finally de R37 y R88 protegen respuestas normales.
La excepción al obtener la respuesta evita entrar en ese ámbito.
:doc:`/requirements/installer-contracts` acredita la diferencia en C. Para R46,
disponer el lector de una respuesta excepcional no mide la vida de la
respuesta completa. R44 y R45 se contrastan en :doc:`/architecture/installer`.
La conservación del protocolo no acredita interoperabilidad física.

Procedimiento pendiente en Windows
----------------------------------

1. Usar una VM Windows aislada con .NET Framework 4.8 y perfil vacío.
   Preparar instantánea, bloquear egreso, impedir acceso a dispositivos
   y comprobar el SHA-256 del candidato contra su manifiesto. Sin dobles
   locales autorizados limitarse a arranque, selección y cierre.
2. Registrar por operación hora relativa, generación, estado de botones,
   hilo, procesos y cantidad de identificadores. Omitir entradas privadas.
   Verificar que la consulta automática fallida no impida cerrar la ventana.
3. Con arnés instrumentado y servicios locales simulados, invertir orden
   de respuesta, modificar selección y cerrar durante la espera. Comparar
   paquete elegido, visibilidad del error, disposición de respuestas,
   temporales y regreso al reposo. Identificar el arnés por separado.
4. Repetir con pérdida de respuesta y error de escritura. Detener si
   ocurre egreso, bloqueo de interfaz o un proceso sin propietario.
   Registrar diferencias, cerrar el arnés y restaurar la instantánea.
   No efectuar instalación física ni actualización real.

Linux permite probar métodos aislados. Quedan abiertos el planificador
de Windows Forms, la destrucción de la ventana con callbacks pendientes
y la medición nativa de recursos. La validación integral sigue pendiente.

Entrega fuera de orden
------------------------

Desde la raíz con build/env.sh activo ejecutar::

   python3 -B .agents/tools/selection_order.py
   python3 -B .agents/tools/device_order.py

En el primer arnés las respuestas HTTP son sintéticas y el despachador
acumula acciones. Se ejecuta el método de actualización y se simulan las
transiciones de selección, cuya presencia también se verifica en fuente.
En 5650277 una respuesta sustituía la selección posterior y dos consultas
de la misma versión compartían ruta. Seis de siete casos fallaron.
Ahora la ventana es dueña de la generación. Consultar, cambiar paquete,
iniciar instalación o cerrar invalidan entregas anteriores. Sólo la
entrega vigente escribe el ZIP en una ruta única. La escritura local
ocurre en el hilo gráfico. Medir su latencia en Windows. El retiro de
temporales tolera errores de acceso y no garantiza su eliminación.

.. literalinclude:: ../../research/runs/exec04/selection.log
   :language: text

El segundo arnés ejecuta el callback de R77 en la versión mantenible,
con resultado preestablecido. Antes se mostraba el equipo anterior y se
guardaban preferencias distintas de las verificadas cuando cambiaba
cualquiera de tres campos. Se compara la instantánea antes de aplicar
el resultado y se devuelve el control sin persistir datos obsoletos.

.. literalinclude:: ../../research/runs/exec04/device.log
   :language: text


Observación documental XPR-TSK-ASIS-D04-01
------------------------------------------

Conciliación documental candidata. Descripción acotada a la revisión privada de Desktop; no se atribuye automáticamente al baseline común ni se promueve la implementación.

En fuente privada inc-0018, verificar epochs tras cerrar provisional y antes de RetireDownload. La revocación concurrente todavía puede preceder al efecto: AUT-01–07 permanecen candidatos, D04 fail-closed.

Revisión privada: ``d20d0d95cf3c0859026b6e542bcc14a6ad467123``.

Referencia de recepción: ``XPR-TSK-ASIS-D04-01``, incremento ``d5543471f4a00c3492477cdc50159e808310f761``. El registro ``.agents/workspace/agent-engineering/runs/coord-as-is-receipt/receipt.json`` identifica la propuesta, su preimagen, evidencia y límites. No constituye cierre funcional ni nativo.

Candidato CHARACTERIZATION-0003 sobre coord-0034
------------------------------------------------

Las descripciones R31/R65 anteriores conservan su referencia histórica.
El candidato local introduce PackageSelection en la fuente unitaria:
selección manual, selección integrada y descarga con autoridad retenida.
Publish comprueba vigencia antes y después de escribir un provisional
propio (CreateNew); sólo entonces sustituye la selección. El retiro
fallido conserva la ruta en una cola de pendientes en memoria; un retiro
posterior reintenta sin tocar la ruta seleccionada. El cierre del proceso
no garantiza recuperación de esa cola.

GetPackageBytes utiliza la procedencia explícita: para una descarga
comprueba autoridad vigente, lee tamaño acotado, comprueba SHA-256 y
ValidateUpdatePackage sobre la misma instantánea, y vuelve a comprobar
selección y autoridad. Si la ruta explícita falta o cambia, rechaza; no
recurre silenciosamente al integrado. El paquete manual no adquiere
autoridad OTA. La comparación de rutas normalizadas no demuestra
identidad de archivo frente a enlaces o reutilización externa de rutas.
La publicación ocurre en el hilo UI; no se acredita atomicidad con una
futura mutación concurrente de autoridad ni persistencia tras cierre.

Nueve casos de selección pasaron en Linux sobre declaraciones productivas
literales recompiladas; la integración MainForm y net48 sigue NOT_RUN.
La admisión de tres contraejemplos DEFLATE produjo FAIL en esa frontera
portable. No se incorpora una raíz de confianza ni el prototipo DEFLATE.
