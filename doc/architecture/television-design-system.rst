Sistema visual para televisión
==============================

La identidad conserva azul marino y blanco, con una armonía análoga
azul-gris de saturación moderada. El espacio cromático de trabajo es
sRGB. El contrato de referencia reside en
`VisualTheme.brs <../../xupertv-lib/src/source/VisualTheme.brs>`_.
Los valores hexadecimal incluyen alfa al final (RRGGBBAA). No se
confunden preferencias de salida de video con tamaño lógico de UI.

Roles visuales vigentes
-----------------------

.. list-table::
   :header-rows: 1
   :widths: 35 23 42

   * - Rol
     - HEX RGBA
     - Aplicación
   * - Fondo / rail
     - 081321FF / 081321E8
     - Base oscura y navegación
   * - Superficie primaria / secundaria
     - 101F38EB / 142A46F2
     - Paneles y grupos de controles
   * - Texto principal
     - F8FAFCFF
     - Títulos, valores y acciones disponibles
   * - Texto secundario / tenue
     - AEBBCDFF / A4B2C4FF
     - Información auxiliar legible
   * - Acento / claro / secundario
     - 174D76FF / A4DEFFFF / 1878D1FF
     - Navegación activa, información, progreso
   * - Contorno de foco
     - 80B6EAFF
     - FocusFrame rectangular, 4 px lógicos
   * - Favorito
     - 9BC6E8FF
     - Estrella llena y selección identificada; texto oscuro sobre relleno
   * - En vivo / éxito
     - FF2E4CFF / 34D399FF
     - Estado semántico acompañado por texto
   * - Error fondo / borde / icono
     - 261219FF / 4C1D2BFF / FF5A6EFF
     - Diálogo con mensaje específico
   * - Separador
     - FFFFFF30
     - División, no indicador esencial

El nombre histórico THEME_GOLD conserva compatibilidad con consumidores
existentes y devuelve ahora el acento azul de favorito, no amarillo.
Foco, selección y favorito son conceptos independientes: el primero
requiere contorno visible, la segunda marcador discreto y favorito estrella
llena frente a contorno. Estados pendiente y deshabilitado mantienen
una etiqueta o icono visible y distinguen acción no disponible.
El indicador de foco no debe depender únicamente de color.

La prueba de contraste en `test_tv_design_system.py <../../build/roku/test_tv_design_system.py>`_
usa composición sobre blanco (peor caso de las superficies oscuras
translúcidas): texto normal mínimo 4.5:1 y contorno 3:1. Estos valores
no certifican texto dibujado directamente sobre video o arte, ni
legibilidad física a distancia. Las pantallas que superponen texto
sobre imagen requieren una superficie o degradado opaco suficiente.

Iconos originales
-----------------

Los maestros editables se conservan en
`branding/icons <../../build/roku/branding/icons>`_. Todos tienen caja óptica
de 24 × 24, margen aproximado de 2, trazo 1.6, extremos y uniones
redondeados; variantes de estrella con relleno sólido o contorno.
La familia comprende lista, menú, atrás, fullscreen, estrella, categorías,
play, pausa, avance, retroceso, episodios, audio, subtítulos y candado.
Se producen PNG RGBA de 64 × 64 (candado 96 × 96) para compatibilidad
de los Poster de SceneGraph. Los PNG existentes conservan la URI pública;
las nuevas acciones pueden consumir los recursos con ``pkg:/images/ui/``.
Los SVG no forman parte de la biblioteca Roku ni se presupone soporte
SVG en el dispositivo. Regenerar en un directorio temporal usando
`render_icons.py <../../build/roku/branding/render_icons.py>`_:

.. code-block:: bash

   python build/roku/branding/render_icons.py --destination /tmp/xpr-icons

Comparar la salida contra los archivos PNG bajo
``xupertv-lib/src/images/ui/``. El paso usa Inkscape e identidad
vectorial propia, sin fuentes, descargas ni recursos externos.

Indicador de carga compartido
-----------------------------

`LoadingIndicator.xml <../../xupertv-lib/src/components/LoadingIndicator/LoadingIndicator.xml>`_
mantiene el contrato original (control y tamaño opcional). Cuando
un consumidor declara un tamaño positivo y las dos dimensiones locales
``centerWidth`` y ``centerHeight``, centra el BusySpinner interno por
geometría del contenedor, limita su tamaño a la dimensión menor y no
reinicia la animación. El origen del componente padre no cambia; con
dimensiones cero regresa al tamaño solicitado, y con tamaño cero
restaura las dimensiones nativas y elimina el desplazamiento previo.

SetupScreen declara como contenedor la franja segura entre el borde
superior de su panel y el texto de estado. La caracterización comprueba
reflujo, reducción del contenedor, restauración de dimensiones y
cancelación del estado de carga mediante dobles BrightScript.

Verificación y alcance
----------------------

Se comprueba conexión de FocusFrame al token compartido, base azul,
contraste de textos sobre superficies declaradas y formato/dimensiones
de cada PNG junto al SVG maestro. La caracterización BrightScript
conserva geometría rectangular y ciclo del indicador de carga.
No sustituye pruebas de foco, texto, composición real, zoom, nitidez,
OSD, subtítulos o resolución de TV. Pendientes: retirar colores literales
en cada pantalla, integrar todos los iconos en sus controles, verificar
controles en HD/FHD y cualificación física. No se construye un laboratorio
ni se adjudica calidad física por pruebas de fuente.

Composición vigente de Inicio, fichas y Ajustes
-----------------------------------------------

El corte de fuente ``8956b9d5`` organiza la presentación dentro de la
biblioteca local del Modelo B; la app anfitriona conserva el arranque y
la activación de la biblioteca, no implementa otro catálogo ni Video.
Las coordenadas indicadas describen el lienzo lógico FHD, no la
resolución de salida negociada con el televisor.

* Inicio usa las filas de `HomeOverview.brs <../../xupertv-lib/src/components/HomeScreen/HomeOverview.brs>`_:
  continuar viendo, vistos recientemente, favoritos de películas y
  series, y últimos canales. Cada tarjeta conserva identidad y ámbito.
  El progreso requiere un registro vigente, único y congruente con
  la posición del elemento. La banda editorial no crea otra acción
  navegable; puede reutilizar arte panorámico explícito de una ficha
  admitida del mismo contexto. No constituye un recomendador ni
  demuestra disponibilidad de recomendaciones del proveedor.
* La ficha de película y la ficha reproducible de episodio sitúan la
  información y acciones junto al arte o a un Video nativo retenido.
  La apertura de éste es ``[936,104,832,468]`` (x, y, ancho, alto),
  16:9 exacto. La ficha sin reproducción previa no inicia una fuente
  automáticamente. El fondo y los controles de ficha no deben cubrir
  dicha apertura; la reanudación es explícita. El favorito conserva
  una estrella diferenciable sin texto permanente.
* `VodDetailLayout.brs <../../xupertv-lib/src/components/HomeScreen/VodDetailLayout.brs>`_
  distingue los campos panorámicos explícitos de la portada vertical.
  La imagen se ajusta conservando proporción; su URL no prueba que el
  archivo sea accesible ni que su contenido sea panorámico. Las
  tarjetas de episodio usan miniaturas propias admitidas; cuando
  faltan, el modo compacto evita repetir arte de serie como si fuera
  una imagen de cada capítulo. La acción de continuar una serie usa
  episodios identificados en las temporadas admitidas, no episodios
  inferidos de su título ni temporadas aún sin cargar.
* Buscar mantiene una superficie visible propia dentro de Home y un
  propietario separado de solicitud. La normalización excepcional de
  una consulta sólo permite un reintento cuando ambos grupos válidos
  están explícitamente vacíos; no convierte errores o parciales en
  resultados vacíos ni sustituye el texto original del usuario.
* `SettingsScreen.xml <../../xupertv-lib/src/components/SettingsScreen/SettingsScreen.xml>`_
  presenta categorías con iconos, filas con nombre y valor actual,
  y navegación rectangular independiente del foco del reproductor.
  Una transición de foco no equivale a guardar una preferencia.

Los arneses de `build/roku-only/node` comprueban geometría, identidades
y recorridos con dobles; entre ellos se incluyen
``run_vod_detail_title.mjs``, ``run_settings_sidebar.mjs``,
``run_search_scenegraph_journey.mjs`` y
``run_retained_viewport_lifecycle.mjs``. Quedan pendientes la
composición y legibilidad nativas, el retorno de foco con el mando,
las imágenes realmente entregadas, la búsqueda con resultados reales
y la disponibilidad de recomendaciones. No se adjudica aceptación
física a partir de esta descripción.


Fronteras de presentación y datos
--------------------------------

La presentación vigente del corte ``8956b9d5`` no adquiere propiedad
sobre la sesión ni sobre los datos del proveedor. Home conserva foco,
colecciones y solicitudes; VideoPlayer conserva renderer y reproducción.
La prueba de una solicitud o de un nodo visible no confirma que el
proveedor haya entregado contenido, ni que éste se reproduzca.

* La portada panorámica de ficha se resuelve mediante
  ``VodPanoramicSources`` y ``RenderVodCinematicBackdrop`` en
  `VodDetailLayout.brs <../../xupertv-lib/src/components/HomeScreen/VodDetailLayout.brs>`_.
  Sólo se admiten campos explícitos y hosts de arte permitidos. Una
  portada vertical conserva proporción; la ausencia de arte no obliga
  a estirar una imagen, inventar miniaturas ni repetir arte de serie
  como propio de cada episodio. No se presume una URL accesible por
  el mero hecho de aparecer en metadatos.
* `HistoryArtworkHydration.brs <../../xupertv-lib/src/components/HomeScreen/HistoryArtworkHydration.brs>`_
  proyecta arte de Live sobre una copia visual del registro admitido.
  Requiere contexto y ámbito vigentes, categoría y canal inequívocos,
  restricciones válidas y una URI admisible. Para Inicio puede usar
  una caché vigente sin iniciar otra solicitud; no reescribe historial,
  favoritos ni identidades de navegación. La consulta firmada se
  conserva sólo en memoria; no se convierte en una clave persistente.
* El diálogo de búsqueda usa ``StandardKeyboardDialog`` del SDK cuando
  puede crearlo, con ``KeyboardDialog`` como alternativa de compatibilidad.
  ``OnSearchText`` registra el texto del dueño vigente, pero no lanza
  consultas por tecla. ``OnSearchClosed`` requiere decisión explícita,
  contexto vigente y texto no vacío antes de entregar la búsqueda.
  La alternativa desde historial se muestra sólo si existen términos
  admitidos; no afirma popularidad ni sugerencias remotas.
  `SearchCatalog.brs <../../xupertv-lib/src/components/HomeScreen/SearchCatalog.brs>`_
  separa página válida, resultado parcial, vacío confirmado y error;
  la normalización excepcional no sustituye el texto escrito ni
  se aplica como recuperación indiscriminada de errores.

La evolución objetivo es una presentación coherente de todas las
pantallas, con arte y recomendaciones sólo cuando haya fuente admitida,
retorno de foco y composición física HD/FHD. Los controles dirigidos
``run_history_artwork_hydration.mjs``, ``run_episode_artwork_state.mjs``
y ``run_search_scenegraph_journey.mjs`` caracterizan recorridos y
propiedad con dobles; no verifican acceso al proveedor real, rendimiento
ni resolución física. No se atribuye a los ejemplos externos ninguna
implementación adicional: la lista de referencias ``.sources.md`` no
pudo recuperarse (HTTP 403), por lo que no se acredita su lectura íntegra.

Fila contextual de películas
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

VodRelatedMovies limita la fila de ficha a títulos reales del mismo
género dentro de la página de catálogo actual. Verifica identidad,
restricciones y contexto antes de presentar o abrir. No constituye
personalización ni infiere portadas. La fila no aparece si no existe
una coincidencia verificable. Mantiene foco explícito y usa la ruta
normal de ficha para regresar al catálogo. Los límites visuales de
la banda se verifican localmente; el mando y la pantalla Roku quedan
pendientes de cualificación física.
