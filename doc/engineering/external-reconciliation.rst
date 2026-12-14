Conciliación de la distribución externa D
=========================================

La revisión ``3c40d67900dc63969b6144611c33dfb6d30b9a0f`` de wastrike en
``hgarpersonal-ops/XpertvPortRoku`` aporta fuentes para el audio multipista
ya presente en B. Los **164 cuerpos de D coinciden con B** por firma, bytes
y huella CIL normalizada, incluidos los destinos de llamadas y las cadenas.
Son dos poblaciones de 164 observaciones con identidades PE separadas.
El cambio de SHA del puente por sí solo habría sugerido una actualización
funcional inexistente en estos cuerpos.

Correspondencia entre fuentes y distribución
---------------------------------------------

El instalador de D mide 1 534 976 bytes y el puente 39 424. Ambos declaran
versión de ensamblado 0.0.0.0 y CLR v4.0.30319. Respecto de B se conservan
tipos, campos, propiedades, eventos, constantes, referencias y llamadas.
Cambia el recurso ZIP del instalador. La constante EmbeddedBuildVersion
coincide con el entero 49. En el puente se mantienen ClassifyAudioTrack,
ProbeAudioTracks, AudioTrackInfo y LaunchTranscode.

Al compilar las fuentes de D con Roslyn, C# 5, optimización y referencias
net48, coinciden las 52 firmas del instalador y las 35 del puente cuyo
nombre cualificado anterior a los parámetros carece de ``<``. Coinciden las
frecuencias de cadenas no vacías fuera de tipos anónimos. El instalador
conserva incluso el conjunto completo con multiplicidades. El puente difiere
en la generación de ToString de tipos anónimos y la frecuencia de la cadena
vacía. Las diferencias de llamadas System se concentran en construcción
de texto y constructores. Esto sustenta la correspondencia de interfaces
y literales. Quedan pendientes la equivalencia de ejecución y la recuperación
del compilador original.

Cada fila toma D como destino. Las columnas cuentan firmas exclusivas de
la entrada, exclusivas de D, comunes con CIL normalizado igual y comunes
con CIL diferente. Incluyen cierres y auxiliares generados por el compilador.

.. csv-table::
   :header: "Entrada", "Solo entrada", "Solo D", "Iguales", "Diferentes"

   Instalador B, 0, 0, 88, 0
   Instalador B-R, 38, 36, 22, 30
   Instalador C, 42, 36, 21, 31
   Instalador Roslyn D, 35, 36, 22, 30
   Puente B, 0, 0, 76, 0
   Puente B-R, 25, 23, 21, 32
   Puente C, 37, 37, 12, 27
   Puente Roslyn D, 24, 23, 21, 32

La comparación usa B-R 12-optimized y C optimizado de
``8d59c27ed385af220010ad872e6efe502d9154a1``, con fuentes y candidatos
contrastados contra su manifiesto. Sustituir C por D descartaría contratos
propios. Las listas de cambios por firma y dimensión constan en
``research/runs/exec05/external.json``, junto a los SHA-256 individuales.

Canal y empaquetado
--------------------

Los dos nombres de D son alias byte a byte del recurso del instalador.
Cada ZIP mide 1 496 151 bytes y contiene los 76 archivos del árbol del
canal con Deflate, sin directorios explícitos. Coinciden tamaños y SHA-256
por ruta. El manifiesto declara 2.0.49 y RSG 1.2.

En ambos casos se agregan los pares XML y BrightScript de TsAudioProxy y
VodDurTask, sin bajas. Frente a vManguangua de B cambian ocho archivos
de componentes y fuentes. Frente a v3 de B cambian además el manifiesto
2.0.47, DebugScreen, SettingsScreen, SetupScreen y ``rsc/4d91.dat``.
El inventario separa contenido de orden, compresión, marcas de tiempo y
atributos. La versión 2.0.49 ya figuraba en vManguangua de B y resulta
insuficiente para identificar el contenido de una entrega.

Recuperación privada
---------------------

Con el entorno aprovisionado, los candidatos C indicados y la reconstrucción
de :doc:`/engineering/rebuild` disponibles, ejecutar desde la raíz::

   source build/env.sh
   git fetch https://github.com/hgarpersonal-ops/XpertvPortRoku.git 3c40d67900dc63969b6144611c33dfb6d30b9a0f
   python3 -B .agents/tools/external.py | cmp - research/runs/exec05/external.json

Cada ejecución de ILSpyCmd 9.1.0.7988 crea una corrida privada nueva
en ``../.xpr-private/sha256-<input>/run-*``. El campo ``report`` del
manifiesto privado se coteja con ``assemblies.<clave>.recovery`` y los
archivos con ``checksums.sha256``. Se conservan C#, IL, recursos y vistas
por token. Las 164 representaciones superan los controles estructurales.
La revisión semántica individual sigue pendiente. Ningún PE se ejecuta.
