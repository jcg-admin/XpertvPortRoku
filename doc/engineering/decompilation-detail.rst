Recuperación de C# y cobertura por método
==========================================

XPR-EXEC-03 · Se recuperaron dos documentos C# completos y 164 salidas
por token. La custodia se ubica en .xpr-private junto al checkout, con
directorios independientes por SHA-256 de entrada y por ejecución.
El repositorio conserva herramientas propias, identidades, pruebas e
interpretaciones. La extracción se mantiene fuera del árbol de producto.

.. image:: diagrams/decompilation.svg
   :alt: Regeneración privada y contraste con las identidades públicas

Reproducción
-------------

Desde la raíz con :doc:`/engineering/toolchain`, dotnet 8.0.428 y curl::

   source build/env.sh
   bash .agents/workspace/bridge-decompilation/scripts/regenerate.sh
   bash .agents/workspace/installer-decompilation/scripts/regenerate.sh
   python3 -B .agents/tools/check_context.py --private
   python3 -B .agents/tools/method_context.py Bridge 0600000e
   python3 -B .agents/tools/method_context.py Installer 06000025

ILSpyCmd 9.1.0.7988 de NuGet, licencia MIT, procede de ICSharpCode/ILSpy
03b7444943e720b3134d296c0c8dd3876f8ea4ce. Se fija el paquete completo
por SHA-256 en .agents/tools/decompile.py. Incluye las dependencias del motor.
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
  Véanse :doc:`/architecture/groups` y :doc:`/architecture/pipes`. Los ensayos de comportamiento
  corresponden a código mantenible y controles sintéticos.
* Instalador. 0600001f accede a recurso integrado y archivo externo.
  06000025 y 0600002b solicitan respuestas y capturan errores.
  :doc:`/requirements/installer-contracts` distingue fallo visible de respuesta
  pendiente. El recurso extraído coincide con Manguangua 49.
* La consulta local revisa los archivos ya existentes. Regenerar en otro
  clon verifica equivalencia de identidades. La conservación privada
  depende del entorno. Sin esa copia se recuperan los datos por nueva
  ejecución y no el directorio original.

Desde la raíz ejecutar los controles siguientes con historial completo::

   python3 -B .agents/tools/workspace.py --baseline HEAD \
       --evolution-sha256 SHA256_ADJUDICADO_INDEPENDIENTEMENTE
   python3 -B -m unittest discover -s .agents/tools/tests -p test_workspace.py

Para detectar pérdidas publicadas sustituir HEAD por el commit previo.
El verificador compara inventario, rutas, disposición y bytes, revisa
las adiciones al índice y rechaza rutas privadas. Las dos únicas fuentes
C# auxiliares aprobadas se fijan por huella. El control de rutas requiere
revisión humana adicional de contenidos. El estado remoto se comprueba
por separado. Véanse :doc:`/project-management/recovery-detail` y :doc:`/engineering/build`.

Reconstrucción semántica de XPR-EXEC-04
-----------------------------------------

Con build/env.sh activo, desde la raíz::

   python3 -B .agents/tools/semantics.py --method Bridge 06000010
   python3 -B .agents/tools/semantics.py --method Installer 0600004d
   python3 -B .agents/tools/semantics.py | cmp - research/runs/exec04/semantics.json

Cada fila se vincula con ensamblado, huella y token. La firma indica
entradas y retorno. Se cruzan consumidores, llamadas y cargas de delegado
con campos leídos, escritos y tomados por dirección. Tomar la dirección
no demuestra escritura. Las condiciones indican ramas CIL y las regiones
de excepción usan índices de instrucción. resource_calls apunta a
posiciones de calls por familia del tipo. La referencia por sí sola no
acredita adquisición ni liberación. :doc:`/architecture/bridge-flow` y
:doc:`/architecture/installer-flow` explican propiedad y contexto de los 77 miembros
generados. Una lambda se cuenta sólo una vez.

En research/runs/exec04, baseline.json compara 69e04d3, los PE originales
y 1d46b10, cuyas fuentes se conservaron en 5650277. current.json actualiza
C a 8d59c27. Ambas matrices se generan con build/reconcile.py y la carpeta
del perfil optimizado correspondiente. AB y BC corresponden al primer
contraste. current_BC corresponde al nuevo. delta_8d59c27 señala cambios
seleccionados. Su ausencia no acredita igualdad. En el puente coinciden
12 cuerpos normalizados y cambian 27. En el instalador coinciden 21 y
cambian 31. Las 37 y 36 firmas históricas sin pareja exacta se estudiaron
por responsabilidad.

.. csv-table:: Nivel máximo acreditado
   :header: Componente, L4 caracterizado, L5 conciliado, L6 contrato comprobado, Total

   Puente, 15, 52, 9, 76
   Instalador, 34, 46, 8, 88

L1 a L3 se sustentan en identidad, representación y análisis. L4 conserva
diferencias abiertas. L5 incluye diferencias deliberadas explicadas.
L6 exige además evidencia en contract_C de al menos un contrato en la
implementación mantenible. No implica equivalencia integral ni ejecución
del PE. Varias filas pueden compartir una prueba.

* Puente pendiente de conciliación adicional, RID 1, 3, 4, 27–29, 41,
  51–53, 60–62, 74 y 76. Contrastar interfaz, entorno y tipos anónimos.
* Instalador pendiente, RID 20–24, 35–36, 39, 42, 46–49, 57, 59, 61,
  63–64, 66, 68–74, 76, 78–79, 82, 84–87. Priorizar resultados
  de trabajos concurrentes y cierre de la ventana.

Con las extracciones privadas ejecutar python3 -B .agents/tools/differential.py.
El arnés acepta tres cuerpos revisados de B mediante huellas y sólo
compila las transformaciones aisladas en custodia con datos sintéticos.
A carece del normalizador. Los nueve casos XML y de resumen coinciden
en A, B y C. Seis de 16 etiquetas lingüísticas difieren entre B y C.
Se conserva spa para es-MX y por para pt_BR.

.. literalinclude:: ../../research/runs/exec04/differential.log
   :language: text

Contratos residuales de prioridad Desktop
-----------------------------------------

Se conciliaron 164 identidades contra XPR-W02-A0001: 130 L5 y 34 L6. Para las 27 prioridades L5 se documentaron hipótesis, arneses, evidencia por token y condiciones de adjudicación. Los 103 L5 restantes no se reclasifican. La preparación histórica no acredita ejecución ni equivalencia; los miembros generados requieren relación de responsabilidad y no igualdad de nombre.

Propuesta de ``XPR-TSK-ASIS-D01-03``, padre privado ``d5543471f4a00c3492477cdc50159e808310f761``.
No constituye aceptación ni cualificación nativa.


Cualificación aislada Desktop ASIS-0003 — D01
---------------------------------------------

Se conservaron 164 identidades y los niveles 130 L5/34 L6. De 27 prioridades, una admite el
modelo parcial de correlación, nueve tienen un arnés asignado insuficiente (raw_cases.cs.txt
comprueba transporte/startSec, no las hipótesis de audio) y 17 quedan reservadas a cualificación
nativa. Los controles de identidad compuesta y resultados constantes son sintéticos, no prueban
equivalencia de un método.

Campaña sintética: control defectuoso 28/83; modelo 83/83. Evidencias pendientes de adjudicación
en ``XPR-TSK-ASIS-D01-04``. No se atribuye equivalencia productiva ni nativa.


Migración aislada Desktop D01
-----------------------------

Se materializaron 35 renombres exactos R100 en laboratorio y se conservaron 1 rutas por el filtro auténtico. Los consumidores históricos se preservan por revisión; los cambios de localizador y de manifiesto son propuestas, no cierre funcional. Se reprodujeron 83 casos por modo sin alterar expectativas. Se mantienen 164 métodos, 130 L5, 34 L6, 27 prioridades, nueve arneses insuficientes y 17 reservas nativas.

Cualificación de consumidores D01
=================================

Se verificaron 36 rutas, 3 propuestas de consumidor y 49 controles puros.
Las propuestas no acreditan ejecución histórica ni autorización de retirada.

Cualificación dirigida de consumidores D01
==========================================

Se conservaron 36 rutas, con 20 expedientes de futura
adjudicación y 3 propuestas de consumidor verificadas.
Los stubs sintéticos no acreditan ejecución histórica, cierre dinámico ni
retirada autorizada. Se preservan las obligaciones y autoridades vigentes.

Se prepararon veinte expedientes por identidad, modo y reversión.
La guarda distingue precedencia y caché del módulo inspect_pe. Se mantiene
la insuficiencia de nueve arneses, 17 reservas nativas y una aptitud parcial.
