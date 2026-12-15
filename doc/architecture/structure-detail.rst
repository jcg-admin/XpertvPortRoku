Inventario de relaciones del canal y auxiliares
=================================================

WS01, WS02, WS13 y WS16. Obtener las métricas y validar la captura desde
la raíz del repositorio::

   python3 .agents/tools/structure.py --metrics
   python3 .agents/tools/structure.py --check

El primer comando calcula los totales por relación y el desglose de
rutinas por lenguaje. El segundo falla si cambió una fila o si falta
un script importado o destino de evento, tarea o interfaz. Para revisar
las diferencias antes de actualizar la captura::

   python3 .agents/tools/structure.py > /tmp/current.tsv
   diff -u research/runs/structure.tsv /tmp/current.tsv

Alcance y lectura del TSV
-------------------------

El universo de file es cada archivo bajo la carpeta del canal, incluidos
los auxiliares. Usar un checkout limpio. Ver :doc:`/engineering/assembly-detail` para los
ejecutables y paquetes externos a esa carpeta. El índice omite valores
de configuración, argumentos y cuerpos.

Cada fila combina ruta, línea, origen, relación y destino. Cero indica
una referencia de archivo o XML sin línea localizada. Se deduplican filas
iguales. Dos llamadas idénticas en una línea pueden generar una sola fila.

* routine recoge declaraciones, incluidos constructores C#. class,
  member, constant y module describen clases, miembros y nombres declarados.
  assembly-use indica una directiva using, no demuestra carga de biblioteca.
* entry, call, callback, interface, task y worker permiten seguir flujos.
  Un destino resuelto incluye símbolo, archivo y línea. La observación
  de state en el init de HomeScreen conduce a OnPlayerState. timer
  distingue creación de temporizador de su activación y retiro.
* component, field, node, imports, create e instantiate enlazan las
  declaraciones XML y la creación de objetos. state registra accesos a m
  y hasta dos niveles de nombres. No distingue lectura y escritura.
* duplicate agrupa cuerpos BrightScript de al menos tres líneas de código
  por prefijo SHA-256 tras quitar sangría y comentarios. HostOf y
  ProbeHostOf son un caso. La igualdad textual no prueba equivalencia.

Resolución y límites
--------------------

El puente y el instalador se compilan por separado. Cada Log sólo se
asocia a su ejecutable. BrightScript ignora la capitalización y exige un
ámbito compartido de XML o de source para vincular referencias. Las
funciones de una línea también aportan llamadas, por ejemplo v4a18 a q9.
Python usa AST e incluye el bloque de entrada del publicador. Por eso
build_all tiene un llamador aun sin importaciones.

El análisis léxico de C# y BrightScript no resuelve tipos, sobrecargas,
reflexión ni todos los nombres dinámicos. external-or-unknown incluye
primitivas y referencias sin resolver. Una fila no-static-caller requiere
revisión. No justifica eliminar código, pues una devolución de llamada
o una invocación implícita pueden ser invisibles. Validar por separado
con BrighterScript y pruebas de ejecución.

Métricas de la revisión de XPR-EXEC-01
---------------------------------------

El inventario enumera la aplicación y los auxiliares, no las herramientas
de prueba del repositorio. Cada relación de llamada es un enlace léxico
estimado, no una ejecución. La cobertura dinámica se registra por contrato.

.. literalinclude:: ../../research/runs/metrics.json
   :language: json


Nota de cualificación XPR-TSK-ASIS-Q03-01
-----------------------------------------

El inventario estructural pasó en la rama privada y falló en coord-0031 durante una comprobación estática dirigida. Conservar la discrepancia de Coordinación y no modificar el oráculo.

Referencia: ``XPR-TSK-ASIS-Q03-01``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.

Cualificación residual XPR-TSK-ASIS-Q03-03
------------------------------------------

En coord-0031 (21c9c8415432e9fa060618cd4348eec351a61644), la captura estructural versionada tiene 8704 filas y la observación de sólo lectura 8755; 2069 filas nuevas y 2018 retiradas afectan cuatro rutas. Se conserva el rechazo del oráculo. En el padre privado 6bfe2e27 las 8701 filas coinciden. No se atribuye el resultado al baseline 561b6bd no materializado.

Evidencia candidata: ``.agents/workspace/workspace-integrity/runs/w03-as-is-0002/XPR-TSK-ASIS-Q03-03/evidence.json``. Adjudicación pendiente.


Cualificación discriminante XPR-TSK-ASIS-Q03-04
-----------------------------------------------

Baseline AS-IS 561b6bd y candidato c41db008: 8,704 filas registradas, 8,875 observadas, +2,457/-2,286. Clasificación: 1,297 pares únicos compatibles con desplazamiento; 169 altas y tres bajas de firma léxica no emparejada; 991 altas y 986 bajas ambiguas. Se confirmó correspondencia de línea de origen para 1,273 pares. No implica equivalencia funcional.

Evidencia candidata: ``.agents/workspace/workspace-integrity/runs/w03-as-is-0003/XPR-TSK-ASIS-Q03-04/evidence.json``. Adjudicación pendiente.
