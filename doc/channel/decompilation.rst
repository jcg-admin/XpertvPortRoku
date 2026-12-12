Recuperación de C# y cobertura por método
==========================================

XPR-EXEC-03 · Se recuperaron dos documentos C# completos y 164 salidas
por token. La custodia se ubica en .xpr-private junto al checkout, con
directorios independientes por SHA-256 de entrada y por ejecución.
El repositorio conserva herramientas propias, identidades, pruebas e
interpretaciones. La extracción se mantiene fuera del árbol de producto.

.. image:: decompilation.svg
   :alt: Regeneración privada y contraste con las identidades públicas

Reproducción
-------------

Desde la raíz con :doc:`toolchain`, dotnet 8.0.428 y curl::

   source build/env.sh
   bash .agents/workspace/bridge-decompilation/scripts/regenerate.sh
   bash .agents/workspace/installer-decompilation/scripts/regenerate.sh
   python3 -B research/check_context.py --private
   python3 -B research/method_context.py Bridge 0600000e
   python3 -B research/method_context.py Installer 06000025

ILSpyCmd 9.1.0.7988 de NuGet, licencia MIT, procede de ICSharpCode/ILSpy
03b7444943e720b3134d296c0c8dd3876f8ea4ce. Se fija el paquete completo
por SHA-256 en research/decompile.py. Incluye las dependencias del motor.
Se desactiva la consulta de actualizaciones y se proporcionan referencias
net48 para ambas vistas. Se ejecutan ILSpyCmd y una herramienta propia
sobre ICSharpCode.Decompiler. Los EXE históricos se leen como datos.

Fixture.cs prueba dos sobrecargas, clase, constructor, propiedad,
delegado, excepción y cierre. Se comprobó la clase generada de captura,
la lambda reconstruida y la igualdad del recurso con su entrada.
El lector por método usa la tabla MethodDef. La primera prueba sin
referencias produjo tipos desconocidos en Windows Forms. Añadir las
referencias eliminó esas marcas en los métodos. Roslyn emitió CS1701 al
resolver System.Reflection.Metadata 6 con la versión 8 del runtime.
Se preservan los diagnósticos. No se probó otra versión del runtime.

.. csv-table::
   :header: Original, C# en bytes, Métodos ordinarios, Constructores, Accesores, Generados, Total

   Puente, 38871, 32, 3, 0, 41, 76
   Instalador, 35631, 33, 3, 16, 36, 88

Cada results/coverage.json enlaza original, token, firma, SHA-256 del
cuerpo y huella de la representación individual. Se comprobó salida con
bloque y sin marcadores de instrucciones IL en 164 de 164, con identidad del cuerpo mediante
dncil. La categoría generada tiene precedencia por nombre del tipo o
método. En la unidad completa ILSpy puede expresar esos miembros como
lambdas, propiedades o cierres. La regla estructural no prueba que la
fuente recompile ni que reproduzca toda la semántica. Cada fila queda
pendiente de revisión funcional individual. El contexto enlaza llamadas,
consumidores, excepciones y pares A/B y B/C de la matriz 977f4da.
Una firma sin pareja no acredita por sí sola una función ausente.

Hallazgos y continuidad
------------------------

* Puente. En 0600000b se conectan sondeo y lanzamiento. En 0600000e se
  observan lectura asíncrona, clasificación, espera y limpieza. El método
  0600000d normaliza el idioma. El cierre 06000011 espera la terminación.
  Véanse :doc:`groups` y :doc:`pipes`. Los ensayos de comportamiento
  corresponden a código mantenible y controles sintéticos.
* Instalador. 0600001f accede a recurso integrado y archivo externo.
  06000025 y 0600002b solicitan respuestas y capturan errores.
  :doc:`installer_contracts` distingue fallo visible de respuesta
  pendiente. El recurso extraído coincide con Manguangua 49.
* La consulta local revisa los archivos ya existentes. Regenerar en otro
  clon verifica equivalencia de identidades. La conservación privada
  depende del entorno. Sin esa copia se recuperan los datos por nueva
  ejecución y no el directorio original.

Desde la raíz ejecutar los controles siguientes con historial completo::

   python3 -B research/workspace.py --baseline HEAD
   python3 -B -m unittest research/test_workspace.py

Para detectar pérdidas publicadas sustituir HEAD por el commit previo.
El verificador compara inventario, rutas, disposición y bytes, revisa
las adiciones al índice y rechaza rutas privadas. Las dos únicas fuentes
C# auxiliares aprobadas se fijan por huella. El control de rutas requiere
revisión humana adicional de contenidos. El estado remoto se comprueba
por separado. Véanse :doc:`recovery` y :doc:`build`.
