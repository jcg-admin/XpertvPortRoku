.. _xpr-product-vision:

================================
Identidad y alcance del producto
================================

El producto principal es un canal Roku autónomo: inicia, presenta el
catálogo y reproduce fuentes compatibles sin Bridge, FFmpeg ni un
instalador externos. Bridge para Windows es un complemento opcional,
no un prerrequisito del canal. La identidad del instalador anterior
permanece en :doc:`/project-management/succession/baseline`.

En el Modelo B, ``xupertv-app/`` aporta el arranque y
``xupertv-lib/`` aporta la escena, las pantallas y los servicios. La
biblioteca se incorpora al paquete anfitrión instalable; el arranque
no la descarga. Consulta :doc:`/engineering/ci-cd` para las condiciones
de admisión y el alcance comprobado por corte.

El paquete de laboratorio no es una versión estable. La admisión de una
construcción privada no autoriza instalación física, OTA ni publicación
estable. Las pruebas locales no sustituyen la cualificación en Roku.
