Verificación independiente
==========================

Usar el checkout existente en /workspace/XpertvPortRoku. Revisar el estado
y el tablero antes de iniciar una actividad. Para ejecutar las comprobaciones
en un destino nuevo desde la raíz::

   out=$(mktemp -d)
   python3 research/verify.py "$out/checks"
   cat "$out/checks/status.json"

Cada comando tiene su propia bitácora. Un código distinto de cero produce
salida global 1 después de completar las otras verificaciones. Un valor
nulo indica que no se obtuvo un código del proceso. La comparación devuelve
1 si hay diferencias con Manguangua. Revisar el detalle antes de atribuir
el cambio a un defecto. Los directorios temporales se descartan, las
referencias se abren en modo lectura. El ZIP candidato normaliza marcas de
tiempo y orden. Comparar el contenido de cada entrada además del hash global.

La ejecución de referencia está en research/runs/current. Para comprobar
la captura histórica sin mezclar revisiones::

   old=$(mktemp -d)
   git archive b8451e9 | tar -x -C "$old"
   (cd "$old" && sha256sum -c research/checksums.sha256)
   sha256sum -c research/checksums.sha256

Herramientas
------------

* Linux con Git 2.56.1 y Python 3.12.14 de la imagen. Git recupera la base.
  Python usa zipfile para CRC y contenido, ElementTree para XML sin esquema
  y subprocess para aislar verificaciones. FFmpeg 7.1.5 decodifica el MP3.
* Node 24.22.3 con BrighterScript 0.73.9 y brs 0.45.0 de npm. El primero
  analiza el proyecto sin generar paquetes y el segundo ejecuta funciones
  aisladas. Ninguno sustituye Roku OS.
* Sphinx 8.2.3 y Furo 2025.9.25 de PyPI en /workspace/.roku-tools/venv.
  PlantUML 1.2025.4 de Maven Central usa OpenJDK 21 y Graphviz 2.42.4
  de la imagen. Pandoc 3.1.11.1 se utilizó solo para la migración.
  La compilación HTML comprueba referencias internas, no el comportamiento
  de los dispositivos. Para reproducir la instalación usar el script
  de entorno o ejecutar desde la raíz::

     bash research/bootstrap.sh
     XDG_CACHE_HOME=/tmp/xpr-cache java -jar /workspace/.roku-tools/plantuml.jar -tsvg -nometadata doc/channel/channel.puml
     /workspace/.roku-tools/venv/bin/sphinx-build -W -n -E -b html doc /tmp/xpr-html

No ejecutar el publicador completo para probar el ZIP. La prueba auxiliar
verifica la identidad del bloque de empaquetado y utiliza datos sintéticos.
Conservar el registro histórico de M-02 separado del resultado de T01.
