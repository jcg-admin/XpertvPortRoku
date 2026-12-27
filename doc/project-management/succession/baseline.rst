.. _xpr-init-01--informe-inicial-de-xpertvportroku:

XPR-INIT-01 · Informe inicial de XpertvPortRoku
===============================================

.. _e01e03--línea-base-inventario-y-componentes:

E01–E03 · Línea base, inventario y componentes
----------------------------------------------

El 11 de diciembre de 2026 se inició la revisión de jcg-admin/XpertvPortRoku en la rama local work, árbol limpio. HEAD y origin/main apuntaban a ``8656d3bb872afe61fb414027eef11d229d849767``. Hay 27 commits alcanzables desde ese punto. El primero es b0e29cb. Los cambios recientes 98663ea, 6bcb550 y 8656d3b anuncian menús, audio y sondeo de pistas. Consultar con ``git log --oneline 8656d3b``. La revisión usa los objetos de Git de ese commit para preservar la evidencia aunque cambie el árbol.

Inventario SHA-256 (``evidence/baseline.sha256``) de 80 archivos. En la raíz hay un README, dos ejecutables PE32 .NET para Windows, dos ZIP y la carpeta del canal. Dentro hay tres fuentes de instalación y 72 archivos distribuibles. El manifest declara 2.0.49, FHD, SceneGraph 1.2 y CONST_DEBUG=false. Hay 11 fuentes compartidas en source, 25 archivos en components, 32 imágenes y tres recursos en rsc (kit, audio y mapa de códecs). No se encontró configuración de CI ni suite de pruebas en la base.

Resultados (``evidence/results.txt``) enumera para cada uno de los 13 XML su tipo base y scripts, en orden de declaración. Flujos (``flows.rst``) identifica los seis componentes visuales. Las siete tareas se distribuyen entre datos y OTA (``network.rst``), multimedia (``media.rst``) y puente (``desktop.rst``).

.. _e04--arquitectura-y-despliegue:

E04 · Arquitectura y despliegue
-------------------------------

El README explica instalación manual y asistida. La fuente añade renovación de sesión, actualización del kit en ejecución, selección de servidores, un servicio local para manifiestos y un puente opcional de transcodificación. La actualización del kit y la sustitución del ZIP son operaciones independientes.

.. image:: ../../architecture/diagrams/channel.svg
   :alt: Canal Roku, puente de Windows y servicios de datos

.. _e05e09-y-e12--dependencias-y-trazabilidad:

E05–E09 y E12 · Dependencias y trazabilidad
-------------------------------------------

Cada documento contiene los puntos de entrada, contratos, referencias y ramas de error. Los destinos configurables se identifican por función. Los tiempos son parámetros programados.

+-------------------------------------------------+---------------------------------------------------------------------------------------+-------------------+
| Frente y evidencia                              | Dependencias y transición                                                             | Hallazgos         |
+=================================================+=======================================================================================+===================+
| Navegación (``flows.rst``)                      | source/main.brs:1–14, roSGScreen, puertos de mensajes y foco hasta cierre de pantalla | F-01, F-02        |
+-------------------------------------------------+---------------------------------------------------------------------------------------+-------------------+
| Autenticación y catálogo (``network.rst``)      | Kit local o actualizado, registro Roku, tareas HTTP y respuestas JSON                 | F-01, F-02        |
+-------------------------------------------------+---------------------------------------------------------------------------------------+-------------------+
| Actualización y diagnóstico   (``network.rst``) | Transferencias HTTPS, almacenamiento y estado de UI                                   | N-01              |
+-------------------------------------------------+---------------------------------------------------------------------------------------+-------------------+
| Multimedia y concurrencia (``media.rst``)       | Video, tareas de sondeo y subtítulos, socket local y origen HLS                       | M-01, M-02, B-01  |
+-------------------------------------------------+---------------------------------------------------------------------------------------+-------------------+
| Distribución (``desktop.rst``)                  | Python con cryptography, .NET Framework, WinForms, SSDP, ECP, instalador web          | D-01, D-02, B-02  |
+-------------------------------------------------+---------------------------------------------------------------------------------------+-------------------+
| Relay y recursos (``desktop.rst``)              | BridgeTask, servidor PC, FFmpeg y archivos temporales                                 | D-03 a D-05, B-02 |
+-------------------------------------------------+---------------------------------------------------------------------------------------+-------------------+

No se identificó un túnel genérico en las rutas revisadas. Distinguir la escucha local para listas, la entrega de medios desde PC y las solicitudes salientes que se repiten. No se midió la persistencia TCP ni se comprobó una fuga. El diagrama resume relaciones lógicas, sin implicar que se activen simultáneamente.

.. _e11--registro-complementario:

E11 · Registro complementario
-----------------------------

Las fichas F, N, M y D están en los documentos enlazados. Dos observaciones adicionales corresponden a las herramientas y a la distribución.

**B-01 · Validación estática, confianza alta.** En la base con bsc 0.73.9, ejecutar E13. Se esperaba validar sin errores. El proceso termina con código 1 por BS1104 en components/5ac93.brs:423 y 1732. Las variables locales q de búsqueda y calidad coinciden con Q de source/a7f19.brs:1 en el ámbito de VideoPlayer. Impide una validación limpia. No demuestra fallo de Roku OS. Renombrar ambas variables locales en un cambio independiente y exigir salida cero más pruebas de búsqueda y calidad.

**B-02 · Trazabilidad de distribución, confianza alta sobre los bytes.** Al comparar los entregables raíz de la misma revisión mediante E13 se esperaría identificar inequívocamente la compilación y su fuente. v3 contiene build 47 y diez diferencias frente al 49. Manguangua coincide en los 72 archivos y su ZIP completo aparece en el instalador a partir del byte 13284. El nombre ProbeAudioTracks aparece en el puente PE a partir del byte 20978 y está ausente del archivo C# del puente. Esto limita la aplicación de D-03 al binario. La causa de la divergencia es desconocida y los nombres encontrados no demuestran ejecución. Publicar un índice por versión con commit, artefacto y hash. Como regresión, reconstruir en Windows y comparar recursos, métodos y pistas de salida por versión. Conservar el build anterior identificado como tal.

.. _e10-e13-y-e14--ejecución-reproducible:

E10, E13 y E14 · Ejecución reproducible
---------------------------------------

Linux, Git 2.56.1, Python 3.12.14, Node 24.22.3, npm, file, strings, FFprobe 7.1.5, BrighterScript 0.73.9 y brs 0.45.0. Desde la raíz en /workspace, instalar solo las herramientas ausentes. Las versiones directas están fijadas. Las transitivas pueden variar.

El ejecutor de esta caracterización fue retirado del árbol activo. Para reproducir
este resultado histórico, usa una copia de trabajo separada del commit
``be8bb8b59372c4b737f1e7587cbab1f64882c25f`` y ejecuta ahí los comandos
originales. El procedimiento no califica la revisión vigente.

.. code:: bash

   set -eu
   npm install --prefix /workspace/.roku-tools --cache /tmp/roku-npm --no-audit --no-fund --ignore-scripts --save-exact brighterscript@0.73.9
   npm install --prefix /workspace/.xpr --cache /tmp/xpr-cache --no-audit --no-fund --ignore-scripts brs@0.45.0
   out=$(mktemp -d)
   python3 .agents/tools/audit.py "$out" > "$out/results.txt"
   diff -u research/evidence/results.txt "$out/results.txt"
   diff -u research/evidence/baseline.sha256 "$out/baseline.sha256"
   sha256sum -c research/evidence/baseline.sha256

Se verificaron CRC y rutas de ambos ZIP, XML, scripts declarados, referencias del manifest y audio MP3 de 3.12 s. Los grupos 4 y 6 tienen 146 y 22038 entradas sin intersección. Se ejecutaron las funciones originales de source/19d6e.brs:128–143 en un intérprete aislado con cinco conversiones de ida y vuelta y una etiqueta desconocida. Para M-02 se extrajeron inicialización y funciones de Tasks/68d2f.brs:47–52,132–193. Al ingerir dos veces la misma lista, los bloques retenidos perdieron la discontinuidad. No se abrió ningún socket del canal.

El verificador exige reproducir tanto el fallo B-01 como la pérdida M-02. Su salida cero confirma la caracterización histórica. Para evaluar correcciones hay que apuntar a la nueva revisión, revisar los cortes por línea y cambiar las expectativas. No se ejecutaron la interfaz, los EXE ni el publicador.

.. _e15--responsabilidades-pendientes:

E15 · Responsabilidades pendientes
----------------------------------

1. Distribución y pruebas Windows. Resolver B-02 antes de inferir comportamiento del ejecutable. Probar D-01 a D-05 con respuestas simuladas, dos pistas locales y conteos de procesos antes y después del cierre.
2. Multimedia y recursos. En un Roku autorizado medir M-01 y M-02, arranques rápidos, cambio de canal y cierre durante espera. Comparar tareas, sockets y memoria al inicio y después de ciclos repetidos.
3. Autenticación y datos. Con un servicio simulado reproducir F-01, F-02 y N-01, incluyendo expiración, cancelación y redirección. No hubo equipo Roku ni infraestructura de prueba conectados.
4. Seguridad defensiva y observabilidad. Revisar minimización de registros y procedencia de actualizaciones. Registrar únicamente estado, duración, generación y conteos. Excluir valores de sesión y direcciones con parámetros privados. No se realizaron pruebas de intrusión ni se determinó la ausencia de vulnerabilidades.
5. Documentación y validación. Adjuntar resultados de dispositivo por modelo y firmware con hashes separados. Mantener inmutable esta captura.
