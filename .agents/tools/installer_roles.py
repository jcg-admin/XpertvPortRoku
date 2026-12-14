"""Instalador B, RID decimal. Análisis frente a C en 5650277, previo a ajustes posteriores."""

ROLES = {
    17: ("Compone el rótulo de la lista con nombre, modelo, dirección y estado de desarrollo", "modelo", "Despacho virtual conservado. El arnés del modelo cubre los dos estados", 5),
    18: ("Inicializa el modelo sin consultas, con referencias nulas y booleanos falsos", "modelo", "Constructor implícito en C", 5),
    19: ("Configura la política HTTP global, tolera error TLS, construye controles, restaura preferencias y conecta Shown", "inicio", "Se conserva el orden. C agrega versión derivada al inicializador de clase", 5),
    20: ("Crea controles y enlaza selección, visibilidad, consulta, instalación y apertura", "interfaz", "C deriva las etiquetas de versión del paquete. Falta contraste visual", 4),
    21: ("Crea y ubica el panel contenedor solicitado con el fondo compartido", "interfaz", "Misma finalidad en CreateCard. Renderizado pendiente", 4),
    22: ("Convierte texto y posición en etiqueta de paso con estilo compartido", "interfaz", "Construcción visual preservada, pendiente escala de pantalla", 4),
    23: ("Crea la entrada editable, define tamaño, borde, fuente y colores", "interfaz", "Sigue delegando el enmascaramiento al llamador", 4),
    24: ("Crea botón con texto, geometría y estilo. El llamador conecta el evento", "interfaz", "Misma separación en C. Sin validar foco ni clic físico", 4),
    25: ("Reenvía mensajes al hilo de ventana y agrega texto con hora local", "interfaz", "BeginInvoke conserva el riesgo de entrega después del cierre", 5),
    26: ("Reenvía estado de ocupación, habilita o bloquea acciones y recorta progreso a 0–100", "interfaz", "En ambos quedan controles editables. No equivale a exclusión de operaciones", 5),
    27: ("Calcula ruta de preferencias bajo datos locales del usuario sin abrir archivos", "preferencias", "C conserva ubicación dependiente del perfil", 5),
    28: ("Lee líneas existentes de dirección y usuario, omite vacías y tolera fallo de lectura", "preferencias", "Lectura parcial y silenciosa conservada", 5),
    29: ("Crea directorio y guarda dirección y usuario recortados. Ignora fallos de escritura", "preferencias", "No guarda la clave. Persiste valores del formulario al ejecutar", 5),
    30: ("Consulta los metadatos del ZIP integrado sin extraerlo", "paquete", "C separa presencia del recurso y versión legible", 5),
    31: ("Resuelve bytes y nombre por ruta existente, recurso, archivo vecino o resultado nulo", "paquete", "Orden conservado. El recurso candidato cambia de 49 a 50", 5),
    32: ("Abre diálogo temporal y actualiza ruta y etiqueta sólo al aceptar", "paquete", "En la base C aún puede competir con una descarga anterior", 5),
    33: ("Distingue consulta manual y automática, registra el inicio y encola el trabajador", "actualización", "C rechaza versión integrada ilegible antes de encolar", 5),
    34: ("Ocupa la interfaz y encola la obtención de la lista de equipos", "descubrimiento", "En ambas versiones la liberación depende de la devolución al hilo de ventana", 5),
    35: ("Recoge candidatos de la red local, deduplica, espera lotes y filtra respuestas de identificación", "descubrimiento", "Se mantiene la espera por eventos. Falta acreditar liberación determinista de identificadores", 4),
    36: ("Enumera interfaces activas y deduplica prefijos IPv4 locales elegibles", "descubrimiento", "Dependiente del anfitrión y topología. Sin prueba externa", 4),
    37: ("Interpreta XML de identidad, aplica nombres alternos y estima capacidades. Devuelve nulo al fallar", "dispositivo", "C dispone también la respuesta de error HTTP, ausente en B", 5),
    38: ("Devuelve el texto recortado de la primera etiqueta o cadena vacía si falta", "dispositivo", "Extracción XML conservada en C", 5),
    39: ("Proyecta nombre, versión, disponibilidad y estimación multimedia en el estado visual", "dispositivo", "La indicación de capacidades sigue siendo inferida, sin prueba del decodificador", 4),
    40: ("Rechaza dirección vacía o captura entradas, ocupa la interfaz y programa la prueba", "prueba", "La ocupación no impide editar los campos durante la consulta", 5),
    41: ("Valida entradas y paquete, guarda preferencias e inicia trabajo con los bytes elegidos", "instalación", "Se conserva captura previa a la cola. La lectura del paquete puede fallar antes del trabajador", 5),
    42: ("Difiere al hilo de ventana el aviso terminal de instalación fallida", "instalación", "Sin garantía de entrega si se destruyó la ventana", 4),
    43: ("Si la dirección está presente, encola la orden de apertura sin esperar reproducción", "apertura", "Se mantiene separación entre acuse y estado del canal", 5),
    44: ("Clasifica respuesta de negociación o ausencia del encabezado esperado", "transporte", "C dispone la respuesta excepcional incluso al devolver un valor", 5),
    45: ("Devuelve estado de aceptación y explicación de rechazo o ausencia de respuesta", "transporte", "C extiende la disposición a la respuesta excepcional", 5),
    46: ("Envía el paquete y devuelve cuerpo y estado. Sin respuesta de error propaga la excepción", "transporte", "C conserva lector de error. Disponer el lector no demuestra por sí solo el cierre de la respuesta", 4),
    47: ("Prepara metadatos de la solicitud autenticada a partir del contexto recibido", "transporte", "Responsabilidad preservada. Compatibilidad con servicio real pendiente", 4),
    48: ("Recupera un parámetro textual del encabezado o devuelve ausencia", "transporte", "Correspondencia del analizador conservada, sin validar todas las variantes", 4),
    49: ("Convierte una entrada textual en resumen hexadecimal y libera el objeto de cálculo", "transporte", "Se conserva la finalidad de formato del protocolo", 4),
    50: ("Extrae mensajes de la respuesta, elimina duplicados y acota el texto alternativo", "instalación", "El resumen sigue separado de la decisión de éxito", 5),
    51: ("Configura presentación y ejecuta el bucle de mensajes con MainForm", "inicio", "Mismo punto de entrada. Windows sigue pendiente", 5),
    52: ("Shown inicia la comprobación automática sin solicitud manual", "actualización", "La versión de C puede detenerla por versión ilegible", 5),
    53: ("La selección válida de la lista copia la dirección y actualiza la vista del equipo", "dispositivo", "Sigue activándose al seleccionar el primer equipo tras la búsqueda", 5),
    54: ("Invierte el enmascaramiento según el cambio de la casilla de visibilidad", "interfaz", "Mismo control, sin modificar ni guardar el contenido", 5),
    55: ("El clic de actualización solicita una consulta con avisos manuales", "actualización", "C amplía el diagnóstico al fallar ambas descargas", 5),
    56: ("El botón integrado anula la ruta personalizada y restaura el indicador visual", "paquete", "C usa la etiqueta derivada del recurso", 5),
    57: ("El trabajador obtiene resultados y encola su presentación en la ventana", "descubrimiento", "Mismo relevo ThreadPool a BeginInvoke. Pendiente cierre concurrente", 4),
    58: ("Inicializa direcciones de paquetes y colores compartidos para el formulario", "inicio", "C añade lectura del build y composición de la etiqueta", 5),
}


def accessors():
    fields = [
        ("la dirección", "la selección y la presentación"),
        ("el nombre visible", "el rótulo y los mensajes finales"),
        ("el modelo", "la presentación y los nombres alternos"),
        ("el número de modelo", "consumidores externos al flujo visible"),
        ("la versión del sistema", "el estado y la prueba"),
        ("el indicador de desarrollo", "la decisión de continuar"),
        ("el modo de vídeo", "la estimación multimedia"),
        ("la pista de compatibilidad HEVC", "el aviso de capacidades"),
    ]
    for i, (field, purpose) in enumerate(fields):
        for offset, action in enumerate(("Devuelve", "Asigna")):
            ROLES[1 + 2*i + offset] = (f"{action} {field} en el modelo para {purpose}",
                                        "modelo", "Propiedad automática en B y C, sin validación ni entrada/salida externa", 5)


def closures():
    # El .ctor únicamente encadena object. Quien lo crea escribe las capturas.
    for rid, group, fields in [
        (59, "actualización", "formulario y modo manual"),
        (61, "actualización", "versión remota y contexto de consulta"),
        (63, "actualización", "bytes de la descarga retenidos hasta el aviso"),
        (64, "actualización", "ruta temporal y enlaces a bytes, versión y ventana"),
        (66, "actualización", "excepción y consulta que la originó"),
        (68, "descubrimiento", "lista obtenida y ventana de destino"),
        (70, "descubrimiento", "conjunto compartido de direcciones"),
        (71, "descubrimiento", "monitor compartido por el lote local"),
        (72, "descubrimiento", "una dirección y enlaces al conjunto y al monitor"),
        (74, "prueba", "instantánea de entradas y ventana de prueba"),
        (76, "prueba", "equipo, resultado, explicación y contexto de prueba"),
        (78, "instalación", "entradas, nombre, bytes del paquete y ventana"),
        (82, "instalación", "equipo, resumen, decisión y solicitud de instalación"),
        (85, "instalación", "mensaje de error y formulario receptor"),
        (87, "apertura", "destino de apertura y ventana para la bitácora"),
    ]:
        ROLES[rid] = (f"Inicializa el objeto de cierre que recibirá {fields}", group,
                      "Captura implícita en C. No se exige el mismo reparto de clases auxiliares", 4)


accessors()
closures()
ROLES.update({
    60: ("Lee versión, intenta obtener paquete superior y difiere el resultado o el error", "actualización", "B compara con 49 fijo. C lee el recurso y libera respuestas excepcionales", 5),
    62: ("Informa la comparación de versiones cuando no se entrega una descarga", "actualización", "B puede confundir fallo con versión vigente. C separa ambos resultados", 5),
    65: ("Publica ruta temporal, etiqueta y tamaño descargado en la ventana", "actualización", "En C base una respuesta atrasada puede reemplazar la selección posterior", 5),
    67: ("Entrega el mensaje de excepción de consulta en modo manual", "actualización", "C libera la respuesta excepcional antes de programar el aviso", 5),
    69: ("Reemplaza la colección y el selector, activa la primera fila o avisa ausencia y deja libre la interfaz", "descubrimiento", "Mismo resultado esperado, activación anidada del selector pendiente en Windows", 4),
    73: ("Registra bajo exclusión el resultado local válido y señala fin del intento incluso si falla", "descubrimiento", "El trabajador dispone el cliente. El propietario del evento es el coordinador", 4),
    75: ("Obtiene identidad, condiciona la prueba al estado de desarrollo y agenda presentación", "prueba", "El mismo flujo consume en C la ruta corregida de respuestas", 5),
    77: ("Presenta ausencia o identidad, distingue aceptación de rechazo y guarda preferencias al aceptar", "prueba", "C lee los controles al guardar, potencialmente distintos de la instantánea comprobada", 5),
    79: ("Comprueba equipo y condiciones, transfiere el paquete, clasifica respuesta y distribuye salidas", "instalación", "Se preserva el tratamiento de resultado idéntico y errores. Pendiente integración real", 4),
    80: ("Publica avance del 65 por ciento antes de la transferencia", "instalación", "En C tampoco acredita recepción", 5),
    81: ("Publica avance del 100 por ciento antes de interpretar el resultado", "instalación", "En C tampoco implica éxito", 5),
    83: ("Muestra equipo y progreso del 35 por ciento tras la comprobación inicial", "instalación", "Conserva el orden lógico, ejecución diferida", 5),
    84: ("Publica resultado positivo o advertencia, abre diálogo y restaura las acciones", "instalación", "C mantiene la decisión separada del progreso. Pendiente mensajería nativa", 4),
    86: ("Registra error, modifica estado, restablece controles y muestra aviso terminal", "instalación", "Se conserva el orden distinto de la rama de éxito", 4),
    88: ("Solicita la apertura y comunica acuse o excepción mediante la bitácora", "apertura", "C libera también la respuesta de error antes de registrar el fallo", 5),
})
