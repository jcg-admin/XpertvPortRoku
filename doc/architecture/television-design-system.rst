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
----------------------------

`LoadingIndicator.xml <../../xupertv-lib/src/components/LoadingIndicator.xml>`_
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
