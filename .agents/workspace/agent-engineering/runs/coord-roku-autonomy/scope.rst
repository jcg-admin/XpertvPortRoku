Límite de autonomía del reproductor
====================================

El arnés extrae cinco funciones BrightScript sin cambios desde
507abdf. Node 22.16.0, npm 10.9.2 y brs 0.45.0 corresponden a la
evidencia del laboratorio. La repetición independiente obtiene 12 PASS.

Un flujo HLS compatible alcanza PlayUrl sin host Bridge. Sólo el nodo
SRT vigente publica y queda en caché; apagar subtítulos no reinicia el
video. Al agotar las alternativas directas, se solicita Bridge una
sola vez y sólo con host configurado.

Bridge y FFmpeg intervienen en la ruta condicional de transcodificación
Desktop, no en la ruta directa acreditada por el doble. Installer
aprovisiona; no se llamó desde el reproductor. La prueba no acredita
decodificación, pantalla o audio físico, comunicación con un host,
ni que la ruta transcodificada pueda retirarse. No ejecuta OTA.

Relación: evidencia acotada para C04-01 y entrada técnica para C05-01,
sin resolver sus prerrequisitos ni sumarse a los 362 PASS vigentes.

Los hashes de los archivos preservados se comprueban con
``sha256sum -c SHA256SUMS``. ``replay-inputs.sha256`` identifica el
binario Node y el lockfile externos y el programa derivado de
``extract.py``, no afirma que esos archivos estén en la carpeta.
