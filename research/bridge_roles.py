"""Puente histórico. RID decimal en B, interpretación y contraste con 5650277."""

# Responsabilidad, grupo, disposición respecto de C y nivel máximo de evidencia.
ROLES = {}


def role(rid, group, responsibility, disposition, level=5):
    if rid in ROLES:
        raise ValueError(rid)
    ROLES[rid] = (responsibility, group, disposition, level)


role(1, "inicio", "Habilita estilos y entra al bucle de mensajes con BridgeForm.",
     "Mismo punto de entrada. Falta validar despacho en Windows.", 4)
role(2, "inicio", "Construye estado de instancia, inicializa controles y enlaza presentación y cierre.",
     "C conserva la conexión de eventos y añade generación de sesión.")
role(3, "interfaz", "Configura formulario, botones de escucha, corte y firewall y panel de diagnóstico.",
     "C cambia el título al construir. Disposición visual sin contrastar en Windows.", 4)
role(4, "interfaz", "Fabrica un botón con posición, tamaño, color, fuente y texto dados.",
     "MakeBtn conserva la fábrica. Apariencia dependiente del entorno.", 4)
role(5, "inicio", "Encola preparación de red y medios para no ejecutar la detección en el hilo gráfico.",
     "BeginSetup conserva dos fases. Una operación en curso puede coincidir con el cierre.")
role(6, "escucha", "Si está detenido abre escucha IPv4 y arranca aceptación en hilo de fondo. Informa fallos al usuario.",
     "StartServer conserva el puerto y la escucha en todas las interfaces IPv4.")
role(7, "escucha", "Desactiva la bandera, detiene escucha y transmisión y restablece los controles.",
     "StopServer conserva el orden. C invalida además la generación mediante el retiro.")
role(8, "escucha", "Al cerrar el formulario detiene escucha y proceso sin repintar controles.",
     "ShutdownAll conserva el retiro. Sin espera explícita por todos los trabajadores.")
role(9, "escucha", "Acepta clientes mientras el servidor corre y entrega cada conexión a un trabajador.",
     "AcceptLoop conserva el despacho. La parada de la escucha no equivale al cierre de cada cliente.")
role(10, "HTTP", "Lee una petición por cliente, elimina consulta y despacha ping, sesión, corte o archivo. Cierra flujo y cliente.",
     "HandleClient mantiene rutas y respuesta 404. El corte sigue siendo global.")
role(11, "sesión", "Interpreta título, posición, orígenes, cabeceras e indicios de idioma. Prueba combinaciones y entrega SID y URL o error.",
     "C agrega generación y plazo compartido. Desaparecen el recuento de pistas y la variante con grupos.")
role(12, "audio", "Normaliza letras de idioma y resuelve abreviaturas o un código desconocido.",
     "C separa región, valida tres letras y traduce alias. No presupone equivalencia para etiquetas ambiguas.")
role(13, "audio", "Combina etiqueta, título e índice en nombre de presentación, idioma y prioridad.",
     "C muta AudioTrack con idioma y prioridad, sin el mismo nombre visible para los grupos.")
role(14, "audio", "Sondea con FFmpeg, recoge stderr, clasifica y ordena pistas. Recorta la salida a cuatro.",
     "C devuelve un mapa, limita captura y espera, admite cancelación y preserva pistas extra.")
role(15, "medios", "Prepara codificación y listas según modo, registra proceso y espera contenido y primer segmento utilizable.",
     "C usa lista simple, audio multiplexado y control de generación. Falta la lista maestra histórica.")
role(16, "HLS", "Comprueba SID, espera el archivo y sirve lista o bytes. Ajusta atributos de selección en el índice.",
     "C vuelve a validar la propiedad durante la espera. No reescribe preferencias de una lista maestra.")
role(17, "sesión", "Desvincula proceso y ruta bajo exclusión, intenta terminar el hijo y difiere el borrado.",
     "C añade retiro condicional por generación y devuelve la generación vigente.")
role(18, "temporales", "Crea la raíz de trabajo si falta y devuelve la ruta del directorio temporal.",
     "GetBridgeTempRoot conserva ámbito por raíz y puede propagar errores de creación.")
role(19, "temporales", "Enumera y elimina subdirectorios antiguos tolerando errores de acceso.",
     "CleanupOldTempDirs no distingue por antigüedad efectiva ni acredita propiedad de otra instancia.")
role(20, "HLS", "Lee texto compartido con el escritor y devuelve cadena vacía al fallar.",
     "ReadSharedText conserva el centinela. Archivo vacío y lectura fallida son indistinguibles.")
role(21, "HLS", "Copia bytes compartidos a memoria y reintenta seis veces antes de devolver nulo.",
     "ReadSharedBytes conserva el retroceso de 35 ms por excepción.")
role(22, "HTTP", "Busca fin de encabezados, separa método y ruta y lee el cuerpo según longitud declarada.",
     "En 5650277 un fin de flujo parcial puede dejar bytes sin recibir. Requiere contrato de lectura completa.", 4)
role(23, "HTTP", "Envía texto como JSON UTF-8 con el código proporcionado.",
     "SendJson conserva tipo y codificación. El llamador construye el documento.")
role(24, "HTTP", "Convierte el texto a bytes UTF-8 y delega el envío con encabezados adicionales.",
     "SendText mantiene la separación entre texto y transporte.")
role(25, "HTTP", "Escribe estado, tipo, longitud y contenido binario al flujo de respuesta.",
     "SendBytes conserva respuesta de una petición. El cierre pertenece al controlador del cliente.")
role(26, "sesión", "Filtra valores nulos del diccionario de entrada y convierte valores restantes a texto.",
     "ToStrDict mantiene la conversión para cabeceras por origen y comunes.")
role(27, "interfaz", "Tras clic explícito solicita cambio de firewall al sistema y notifica éxito o excepción.",
     "C espera al proceso. El éxito anunciado no demuestra la aplicación de la regla en Windows.", 4)
role(28, "red", "Examina adaptadores y direcciones IPv4 para elegir la dirección anunciada.",
     "DetectLanIp conserva la selección local. No garantiza alcance desde otra máquina.", 4)
role(29, "inicio", "Busca FFmpeg junto a la aplicación, en PATH y en directorios conocidos.",
     "FindFfmpeg depende de las rutas instaladas. Pendiente comprobación Windows.", 4)
role(30, "medios", "Prueba aceleradores mediante procesos y elige el primero exitoso o codificación por software.",
     "C drena diagnósticos y termina sondas vencidas. Corrección de hijos sobrevivientes.")
role(31, "interfaz", "Actualiza texto de transmisión directamente o encola escritura en el hilo gráfico.",
     "SetStreamLabel mantiene envío diferido sin generación explícita en la etiqueta.")
role(32, "interfaz", "Añade hora al mensaje y selecciona envío diferido o inmediato al registro.",
     "Log sigue delegando a AppendLog. La entrega depende del ciclo del formulario.")
role(33, "interfaz", "Inserta separador si ya existe texto y agrega la línea recibida.",
     "AppendLog conserva acumulación sin poda explícita.")
role(34, "inicio", "El evento de presentación inicia el trabajo de preparación sobre el formulario capturado.",
     "El constructor de C sigue llamando BeginSetup al presentar la ventana.")
role(35, "inicio", "El evento de cierre inicia retiro de escucha y sesión de la instancia.",
     "El constructor mantiene la llamada a ShutdownAll.")
role(36, "interfaz", "En el clic de alternancia consulta running y elige arrancar o detener.",
     "La lambda de InitializeUi mantiene las dos ramas.")
role(37, "interfaz", "El clic de corte libera el flujo y actualiza el texto sin detener la escucha.",
     "Mismo botón. En C el corte invalida la generación.")
role(38, "inicio", "El trabajador descubre IP, FFmpeg y codificador, limpia temporales y programa la respuesta gráfica.",
     "El delegado en BeginSetup conserva la secuencia. El sondeo de aceleración cambió.")
role(39, "inicio", "El delegado gráfico publica dirección y estado. Si falta FFmpeg avisa y evita arranque automático.",
     "BeginSetup conserva el retorno temprano y StartServer en caso favorable.")
role(40, "audio", "Compara pistas por prioridad y usa el orden de entrada para resolver empates.",
     "AudioMap mantiene el desempate por índice y no recorta a cuatro.")
role(41, "interfaz", "Inicializa una vez la paleta compartida para los controles del formulario.",
     "Corresponde a inicializadores estáticos de color. No se validaron píxeles.", 4)
role(42, "audio", "Construye el contenedor de una pista que el analizador llena después.",
     "AudioTrack reemplaza AudioTrackInfo. Cambian los campos para el mapa de FFmpeg.")
role(43, "escucha", "Reserva el entorno de captura por aceptación para el formulario y su cliente.",
     "C conserva el cliente local por iteración de AcceptLoop.")
role(44, "escucha", "El trabajador toma el cliente capturado y lo entrega a HandleClient.",
     "El delegado de AcceptLoop mantiene transferencia de propiedad al controlador.")


def response(first, route, fields):
    group = "JSON " + route
    shape = ("C mantiene las cinco propiedades de ping." if first == 45 else
             "C devuelve cuatro propiedades en la sesión y omite audioCount.")
    role(first, group, "Inicializa el objeto anónimo de respuesta en " + route + ".", shape)
    for offset, (key, purpose) in enumerate(fields, 1):
        role(first + offset, group, f"Accesor de {key} para serializar {purpose}.",
             "Sin par en C. BridgeTask tampoco lo exige." if key == "audioCount" else
             f"C sigue publicando {key} en {route}.")
    for index, effect in enumerate(("Forma una descripción textual de los cinco valores.",
                                    "Compara los cinco miembros por valor ante otro objeto del mismo tipo.",
                                    "Combina los códigos hash de los cinco miembros."), 6):
        role(first + index, group, effect, shape + " Auxiliar generado sin consumo directo acreditado.", 4)


response(45, "ping", [("ok", "éxito"), ("name", "nombre de servicio"), ("encoder", "codificador elegido"),
                      ("ip", "dirección anunciada"), ("port", "puerto de escucha")])
response(54, "sesión", [("ok", "éxito"), ("sid", "identidad del intento"), ("playUrl", "ruta reproducible"),
                        ("encoder", "codificador del intento"), ("audioCount", "cantidad de pistas sondeadas")])
role(63, "audio", "Crea el entorno exterior que comparte la colección de pistas.",
     "C mantiene la lista local en AudioMap sin esa cadena de cierres.")
role(64, "audio", "Crea el entorno de la pista en curso, sus títulos, indicios y líneas recibidas.",
     "C separa captura del proceso y recorrido de las líneas.")
role(65, "audio", "Al cambiar de pista o finalizar, aplica indicio, clasifica y agrega la pista pendiente.",
     "C agrega al reconocer el flujo y clasifica en una segunda pasada.")
role(66, "audio", "Crea el entorno del evento de finalización y enlaza los entornos de lectura.",
     "C reemplaza la señal explícita del cierre por estado protegido junto al informe.")
role(67, "audio", "El evento de stderr almacena líneas bajo exclusión y señala fin al recibir un dato nulo.",
     "C controla desbordamiento y exige lectura completa antes de aceptar el mapa.")
role(68, "medios", "Reserva el entorno de proceso, escritor de diagnóstico y formulario para ambos callbacks.",
     "C retiene proceso y formulario sin conservar un escritor equivalente.")
role(69, "medios", "El callback de stderr escribe diagnóstico y filtra mensajes para la interfaz.",
     "C usa aviso resumido de error sin volcar el texto del origen.")
role(70, "medios", "El callback de salida publica terminación y código y libera el escritor capturado.",
     "C comprueba el proceso propietario bajo procLock antes de publicar la salida.")
role(71, "temporales", "Reserva una captura independiente para la ruta que debe retirarse.",
     "C conserva la ruta previa al desvincular la sesión.")
role(72, "temporales", "El trabajador espera 250 ms e intenta borrar recursivamente la carpeta capturada.",
     "C mantiene borrado diferido tolerante a fallas. No garantiza eliminación si sigue ocupada.")
role(73, "interfaz", "Reserva el entorno con el formulario y el texto de transmisión pendiente.",
     "SetStreamLabel conserva la captura del valor solicitado.")
role(74, "interfaz", "Escribe el texto capturado cuando la cola gráfica despacha la acción.",
     "La etiqueta de C tampoco lleva SID. Pendiente comprobar orden efectivo en Windows.", 4)
role(75, "interfaz", "Reserva el entorno con la instancia y la línea de registro ya formateada.",
     "Log conserva la línea como dato de la acción diferida.")
role(76, "interfaz", "Entrega la línea capturada a AppendLog al recibir turno en la interfaz.",
     "C conserva la delegación. No se probó un cierre con eventos todavía en cola.", 4)

if sorted(ROLES) != list(range(1, 77)):
    raise ValueError("Inventario incompleto del puente")
