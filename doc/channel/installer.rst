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
Véanse :doc:`desktop` y :doc:`assembly`.

Reproducción
------------

Se utilizó el SDK de Microsoft .NET 8.0.428 para Linux x64 con Roslyn
y referencias 8.0.34. Se verificó SHA-512 contra el catálogo de versiones
de Microsoft antes de extraerlo. Con ese SDK y Python disponibles en
PATH, ejecutar desde la raíz cada caso por separado.

.. code-block:: bash

   dotnet --version
   python3 research/installer.py --baseline
   python3 research/installer.py

La prueba inicial debe devolver 1 **por los nueve casos reproducidos**.
Una excepción de compilación o la ausencia del SDK no satisface ese
criterio. La prueba posterior debe registrar doce resultados correctos.
