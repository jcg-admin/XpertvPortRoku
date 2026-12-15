Recompilación de los documentos históricos
============================================

XPR-EXEC-04 · CC16 y CC18. **Ambos documentos completos de ILSpy
compilan sin edición con C# 10 y 12**. El resultado sirve para aislar
transformaciones del compilador. Las fuentes mantenibles no se
sustituyeron y ningún PE histórico ni derivado se ejecutó.

Desde la raíz, con las referencias de :doc:`/engineering/toolchain` y las dos
extracciones comprobables de :doc:`/engineering/decompilation-detail`::

   source build/env.sh
   python3 -B .agents/tools/check_context.py --private
   python3 -B .agents/tools/rebuild.py | cmp - research/runs/exec04/rebuild.json

Si faltan extracciones, seguir la regeneración privada ya documentada.
Cada llamada crea un directorio rebuild- de uso privado junto a las
extracciones, con el informe, las referencias, los diagnósticos y tres
ejecutables experimentales por componente. Las entradas se identifican
por SHA-256. Se prefiere la ejecución registrada en la actividad y se
acepta otra con informe idéntico. La salida pública sólo contiene
inventarios, comparaciones y códigos de diagnóstico.

Condiciones de construcción
-----------------------------

Se utilizó Roslyn del SDK 8.0.428 contra las referencias net48 1.0.3.
Se fijaron WinExe AnyCPU, modo determinista, sin depuración y sin
referencias implícitas. Las bibliotecas comunes son mscorlib, System,
System.Drawing y System.Windows.Forms. El puente agrega
System.Web.Extensions. El instalador agrega System.Core y System.Xml,
y su ZIP histórico de 1480538 bytes con nombre XuperTV-v3-fixed.zip.
Se verificaron identidad CLR, punto de entrada, referencias, versión
del runtime, banderas, subsistema y huellas de recursos en cada éxito.

C# 5 falló en ambos por el espacio de nombres con ámbito de archivo
(CS8026). Cambiar el dialecto bastó. Con C# 10 optimizado y C# 12 con
y sin optimización no hubo diagnósticos ni tipos sin resolver. Esto no
identifica el compilador o framework exactos de la distribución.

Contrastes por firma
---------------------

Las columnas siguientes comparan el original con C# 12 optimizado.
La huella normalizada sigue los criterios de :doc:`/engineering/managed-inventory`.

.. csv-table::
   :header: Componente, Originales, Compartidas, CIL coincidente, CIL distinto, Sólo originales, Sólo derivadas

   Puente, 76, 53, 21, 32, 23, 25
   Instalador, 88, 52, 22, 30, 36, 38

Las 59 firmas originales sin pareja pertenecen a miembros con nombres
generados. Las 105 compartidas mantienen el número de regiones de
excepción. Entre ellas, 36 del puente y 37 del instalador conservan
también el multiconjunto de operaciones de llamada y destinos.
Se mantuvieron 17 y 28 sitios de carga de delegados, así como ocho y
diez suscripciones respectivamente. Estas medidas no validan el orden
de invocación ni las variables capturadas.

En el control de lenguaje con optimización, todos los cuerpos de C# 10
coinciden tras normalización con C# 12. Éste añade dos constructores
por programa, de EmbeddedAttribute y RefSafetyRulesAttribute. La sola
desactivación de optimización en C# 12 cambia 58 y 71 cuerpos
compartidos respectivamente. Los cambios de huella por sí solos no
permiten atribuir un defecto al producto.

El inventario comparison.shared detalla las llamadas que cambian.
Entre otros casos, QueryDeviceInfo y HandleSession pasan de Format
a Concat en parte de la composición de texto. SanitizeIsoLang conserva
accesos virtuales a longitud y caracteres y añade accesos directos.
Se requiere contrastar valores nulos, cultura y etiquetas incompletas
antes de afirmar equivalencia. El control separa efectos del dialecto
y optimización para la misma fuente. La diferencia entre original y
documento recuperado puede combinar decisiones de ILSpy y del
compilador histórico. Queda abierta la equivalencia de comportamiento
de los formularios y la distribución específica de cierres.


Nota de cualificación XPR-TSK-ASIS-Q02-01
-----------------------------------------

La revisión 9b99313eb59e4a379f64b201be2e922e60f0bf67 conserva 79 fuentes verificadas por perfil. La recuperación de blobs y manifiestos no equivale a reconstruir ejecutables.

Referencia: ``XPR-TSK-ASIS-Q02-01``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.

Cualificación residual XPR-TSK-ASIS-Q02-03
------------------------------------------

Se verificaron 79 localizadores de fuente por perfil contra los blobs del commit histórico y los registros de los cinco artefactos por perfil. No se regeneraron ZIP ni PE y no se ejecutaron los EXE. El siguiente paso material es localizar o transferir los cinco contenidos exactos sin sustituir hashes ni versiones.

Evidencia candidata: ``.agents/workspace/roku-build-reconstruction/runs/w03-as-is-0002/XPR-TSK-ASIS-Q02-03/evidence.json``. Adjudicación pendiente.


Cualificación discriminante XPR-TSK-ASIS-Q02-04
-----------------------------------------------

Los cinco SHA-256 de la construcción histórica 9b99313eb59e4a379f64b201be2e922e60f0bf67 permanecen fijados. Se amplió la búsqueda, sin ejecutar ni reconstruir artefactos. El límite de dos niveles y la omisión de 7z anidado permanecen explícitos.

Evidencia candidata: ``.agents/workspace/roku-build-reconstruction/runs/w03-as-is-0003/XPR-TSK-ASIS-Q02-04/evidence.json``. Adjudicación pendiente.
