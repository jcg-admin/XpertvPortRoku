Instalador · Descargas y liberación de respuestas
==================================================

WS10 · T07. La prueba de regresión compila tres métodos de
``installer/XuperTvInstaller.cs`` en un programa temporal. Sustituye la
interfaz, el transporte, la construcción de la cabecera y la cola de
trabajo por dobles síncronos. La prueba no requiere red, secretos ni
dispositivo. Conserva la escritura de la descarga sintética en un
directorio temporal. No ejecuta los binarios distribuidos.

Resultados y alcance
--------------------

* **R-02 · ciclo de vida.** En 69f16db GetDigestChallenge y
  TestDigestAuth leen la respuesta de WebException sin liberarla.
  Un desafío seguido de un rechazo deja dos respuestas del doble sin
  cerrar. CheckGitHubUpdate también deja abiertas las respuestas de
  error del manifiesto o de la descarga. Ahora la fuente libera esas
  respuestas incluso al devolver la cabecera o el estado. El caso sin
  respuesta sigue devolviendo el resultado anterior. No se cambió la
  construcción de la autenticación.
* **D-02 · diagnóstico OTA.** Una versión remota superior con dos errores
  de descarga o dos archivos cortos llegaba al mensaje de paquete al día.
  CheckGitHubUpdate ahora informa el fallo en modo manual y conserva la
  selección. Si la segunda descarga pasa la comprobación existente, el
  instalador actualiza la selección. El contenido sintético de este
  control verifica esa rama, sin evaluar la integridad real de un ZIP.

.. list-table::
   :header-rows: 1

   * - Casos independientes
     - Base 69f16db
     - Fuente ajustada
   * - Desafío, error HTTP y desconexión
     - 1 de 3
     - 3 de 3
   * - Estado posterior 200, 403 o sin respuesta
     - 0 de 3
     - 3 de 3
   * - Versión vigente, ilegible y falla del manifiesto
     - 2 de 3
     - 3 de 3
   * - Doble error, archivos cortos y recuperación alterna
     - 0 de 3
     - 3 de 3

El registro ``research/runs/installer.log`` conserva la salida 1 inicial
y la salida 0 posterior. Cada caso requiere resultado esperado, ninguna
respuesta pendiente y cero objetos abiertos. La falta de liberación
explícita está reproducida con alta confianza en el doble. Queda por
medir la retención de conexiones reales en Windows, especialmente
durante errores repetidos y cierre de la ventana. Las pruebas no
validan el planificador, el protocolo Digest ni la versión distribuida.
Véanse :doc:`/architecture/desktop` y :doc:`/engineering/assembly-detail`.

Reproducción
------------

Se utilizó el SDK de Microsoft .NET 8.0.428 para Linux x64 con Roslyn
y referencias 8.0.34. Se verificó SHA-512 contra el catálogo de versiones
de Microsoft antes de extraerlo. Con ese SDK y Python disponibles en
PATH, ejecutar desde la raíz cada caso por separado.

.. code-block:: bash

   dotnet --version
   python3 .agents/tools/installer.py --baseline
   python3 .agents/tools/installer.py

La prueba inicial debe devolver 1 **por los nueve casos reproducidos**.
Una excepción de compilación o la ausencia del SDK no satisface ese
criterio. La prueba posterior debe registrar doce resultados correctos.

D-01 · Versión del paquete incorporado
---------------------------------------

El nombre del recurso no identifica la versión. Ahora se lee build_version
desde el manifest raíz de ese ZIP mediante System.IO.Compression, también
referenciado por el publicador. La pantalla y la comparación OTA comparten
ese valor. Si falta la versión o no es un entero positivo, se omite la
comparación y se informa al usuario en modo manual. La referencia continúa
siendo el ZIP integrado incluso cuando se selecciona otro archivo.

Con el mismo SDK, ejecutar **python3 .agents/tools/installer.py --versions**
y repetir con **--baseline** para contrastar los casos. Los recursos
sintéticos 47, 49 y con versión ilegible se incrustan al compilar.
Cinco de diez controles fallaban con la constante 47. La fuente nueva
pasa los diez. El resultado sólo aplica a los métodos aislados en .NET 8.
Se requiere .NET Framework con ZipArchive para compilar en Windows.

.. literalinclude:: ../../research/runs/installer_versions.log

Caracterización local dirigida CHARACTERIZATION-0004
----------------------------------------------------

D04 comprueba la sintaxis raw DEFLATE y el consumo exacto del miembro
antes de la decodificación y CRC existentes. Los tres contraejemplos
históricos se rechazan en .NET 8; se conservan bloques almacenados,
fijos y dinámicos válidos, incluido relleno no nulo. No se modifica
la autoridad de admisión ni el ámbito OTA.

D05 mantiene abierta la identidad de archivo: un reintento por ruta
puede borrar otro archivo que la reutilizó. El cierre reintenta dentro
de la instancia, pero la cola no sobrevive al cierre. Se requiere
propiedad por identidad de archivo y recuperación duradera cualificada
en Windows; comparar nombre o hash y eliminar por ruta no basta.
No se acredita WinForms, NTFS ni distribución.
