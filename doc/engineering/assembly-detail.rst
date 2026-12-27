B-02 · Procedencia y audio del puente
======================================

.. note::

   Evidencia de la comparación retirada. Los comandos históricos
   corresponden al corte Git be8bb8b, no a la admisión vigente.
   Consulta :doc:`/engineering/build` para la preparación propia.

WS09, WS10 y WS11 · T07. El historial hasta 69f16db permite recuperar
dos archivos C# introducidos en 69e04d3. **No se encontró otra revisión
de esos archivos que corresponda a las funciones de audio del puente
distribuido.** La comparación de :doc:`/quality/desktop-check` contó 28 nombres
frente a 31 en BridgeForm y 32 frente a 32 en MainForm. La lectura de
instrucciones CIL permite precisar cuándo y cómo divergieron.

Matriz de distribución
-----------------------

Se inspeccionaron los árboles Git que cambiaron C#, EXE o ZIP. M designa
Manguangua. La coincidencia del recurso con el ZIP exige igualdad de
todos sus bytes en ese árbol. La última columna cuenta los parámetros
de LaunchTranscode y la presencia del sondeo de audio en el puente.

.. list-table::
   :header-rows: 1

   * - Revisión
     - Fuentes C#
     - ZIP v3 / M
     - Recurso del instalador
     - Puente
   * - 9c0520d
     - Ausentes
     - — / 44
     - 44 = M
     - Ausente
   * - 7214d21
     - Ausentes
     - 46 / 44
     - 46 = v3
     - 7, sin sondeo
   * - c7bf722
     - Ausentes
     - — / 44
     - 46, sin ZIP idéntico
     - 7, sin sondeo
   * - 69e04d3
     - Incorporadas
     - 47 / 47
     - 47 = ambos
     - 7, sin sondeo
   * - 98663ea
     - Sin cambio
     - 47 / 48
     - 48 = M
     - 7, sin sondeo
   * - 6bcb550
     - Sin cambio
     - 47 / 49
     - 49 = M
     - 9, con sondeo
   * - 8656d3b
     - Sin cambio
     - 47 / 49
     - 49 = M
     - 9, sondeo con PID

WS09 · Flujo reconstruido en 8656d3b
-------------------------------------

1. HandleSession lee audioInfo, llama a ProbeAudioTracks y después a
   LaunchTranscode. A los siete argumentos de la fuente de
   :doc:`/architecture/desktop` (B422) se agregan tracks y multiAudio. El cuerpo del
   método de sesión pasa de 1073 a 1355 bytes de instrucciones en
   6bcb550. El cambio de firma y las llamadas confirman la divergencia
   estructural. D-03 sigue limitado a la fuente.
2. ProbeAudioTracks recibe origen, encabezados y pistas sugeridas en CSV.
   Usa FFmpeg, captura el flujo de error con el delegado b__1c y contiene
   una espera de 6000 ms, una rama Kill y una espera de evento de 1000 ms.
   El segundo WaitForExit exige medir el tiempo real de cierre. Estos
   valores no constituyen un límite total de la sesión.
3. El sondeo reconoce líneas de audio y metadatos de idioma, título y
   handler_name. El delegado b__1d utiliza sugerencias para idiomas sin
   identificar y llama a ClassifyAudioTrack. Sus entradas son etiqueta,
   título y número alternativo. Escribe por referencia idioma, nombre y
   prioridad. La lectura de las ramas asigna 0 al español latino, 1 al
   español general, 2 al castellano, 3 al inglés, 4 al francés, japonés
   y caso residual, y 5 al portugués.
4. La rama residual llama a SanitizeIsoLang. Recibe y devuelve una cadena,
   convierte a minúsculas, conserva hasta tres letras ASCII y convierte
   códigos de dos letras conocidos, entre ellos es a spa y en a eng.
   Ante una entrada insuficiente usa und. Esto no valida el catálogo ISO.
5. El comparador b__1e usa Priority y luego SrcAudioIndex. Tras Sort se
   eliminan pistas posteriores a la cuarta. LaunchTranscode contiene
   rutas de audio individual y de grupos HLS con idioma y lista maestra.
   Deducir qué pista reproduce un televisor aún requiere pruebas físicas.

En 6bcb550 y 8656d3b la firma del sondeo permanece igual, mientras su
cuerpo pasa de 1062 a 1178 bytes de instrucciones. El de LaunchTranscode
pasa de 1451 a 1481. La simulación con el patrón recuperado y la entrada
sintética ``Stream #0:1[0x101](spa): Audio:`` cambia de rechazo a
aceptación. Ambos patrones reconocen el control de audio sin PID y
rechazan video. Se usó el motor de expresiones regulares de Python.
Falta probar el motor .NET y la salida real de FFmpeg.

WS10 · Instalador y dependencias
--------------------------------

Desde 69e04d3 GetPackageBytes conserva su firma y huella de cuerpo.
CheckGitHubUpdate conserva 58 bytes de instrucciones, pero su delegado
b__1c de 709 bytes incorpora en revisiones sucesivas los valores 47,
48 y 49 en concordancia con EmbeddedBuildVersion. También contiene
8000, 25000 y 100000, compatibles con los tiempos y umbral de I450–526.
Los dos instaladores de build 49 tienen SHA-256 distintos aun cuando
coinciden el recurso y los cuerpos examinados. La causa queda pendiente.

Los dos EXE finales declaran CLR v4.0.30319 y referencias 4.0.0.0 a
mscorlib, System, System.Drawing y System.Windows.Forms. El puente
agrega System.Web.Extensions y el instalador System.Xml y System.Core.
FFmpeg es un proceso externo. No se identificó su versión mediante CIL.

WS11 · Reproducción y límites
-----------------------------

Desde la raíz con historial completo, instalar lectores de PyPI en un
directorio temporal. El programa procesa objetos Git sin cargar los
ensamblados en el CLR.

.. code-block:: bash

   deps=$(mktemp -d)
   python3 -m pip install --target "$deps" dnfile==0.17.0 pefile==2024.8.26 dncil==1.0.2
   PYTHONPATH="$deps" python3 .agents/tools/assembly.py

La ejecución terminó con código 0. Véase ``research/runs/assembly.log``.
La firma hexadecimal es el descriptor de metadatos. El tamaño CIL
cuenta instrucciones en bytes y la huella incluye el cuerpo con su
encabezado. Las referencias por índice pueden cambiar entre ensambles.
Los enlaces registrados son una selección de llamadas y delegados.
Una huella igual no garantiza que los índices resuelvan a los mismos
datos ni acredita equivalencia funcional.

En los objetos alcanzables de la base no se identificaron proyectos
csproj, soluciones sln, símbolos pdb ni un archivo LICENSE. Los ZIP de
la matriz tampoco contienen entradas cs, csproj o pdb. No se infieren
permisos de redistribución. Para cerrar B-02 faltan el origen exacto,
las condiciones de licencia y la configuración del compilador. Se
requiere reconstruir en Windows y contrastar la generación HLS con una
y varias pistas, PID opcional, prioridades empatadas y más de cuatro
audios. Registrar la selección, los procesos al cierre y el tiempo de
cada intento sin conservar datos de sesión.
