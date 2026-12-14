Inventario de ensamblados y grafo de llamadas
==============================================

WS18 · ART-001 y ART-002 · Línea B. El inventario completo se conserva en
``research/runs/managed.json``. El analizador recorre PE, CLR, metadatos
y cuerpos CIL como datos. No carga los programas en el runtime. Las
pruebas de contratos se describen en :doc:`/engineering/assembly-detail`, :doc:`/architecture/installer`,
:doc:`/architecture/audio` y :doc:`/architecture/deadline`.

.. list-table:: Cobertura sobre los históricos
   :header-rows: 1

   * - Métrica
     - Instalador
     - Puente
   * - TypeDef, incluido el pseudotipo del módulo
     - 18
     - 14
   * - Tipos con patrón de nombre generado
     - 15
     - 10
   * - Cuerpos leídos / métodos declarados
     - 88 / 88
     - 76 / 76
   * - Constructores incluidos arriba
     - 18
     - 13
   * - Campos / propiedades / eventos propios
     - 79 / 8 / 0
     - 67 / 10 / 0
   * - Referencias a ensamblados / recursos administrados
     - 6 / 1
     - 5 / 0
   * - Instrucciones analizadas / regiones de excepción
     - 3805 / 42
     - 4410 / 49
   * - Sitios de llamadas, creación o referencia a función
     - 934
     - 911
   * - Cargas de puntero de función / altas ``add_``
     - 28 / 10
     - 17 / 8

Ambos PE32 de interfaz gráfica declaran máquina 0x14c, CLR v4.0.30319
y bandera ILONLY. Esto no obliga al proceso a correr exclusivamente
en x86. La única importación nativa estática de ambos es _CorExeMain
en mscoree.dll. No contienen directorio de certificados con datos ni
bandera CLR de firma fuerte. Se registró lo declarado en los archivos,
sin evaluar certificados de catálogo externos ni identificar la máquina
que produjo cada archivo. Los dos declaran versión de ensamblado 0.0.0.0.
La versión del canal se recupera del recurso como expone :doc:`/quality/desktop-check`.

Los puntos de entrada son XuperTvInstaller.MainForm.Main y
XuperTvBridge.Program.Main. El grafo permite separar la creación de
controles de la ejecución diferida de solicitudes. Una suscripción a
un evento de Windows Forms se observa como una referencia al delegado,
construcción del delegado y llamada a un método ``add_``. No requiere
declarar un evento propio. La presencia de esas instrucciones no prueba
que el usuario haya disparado el evento. Tampoco se deducen procesos
activos de las referencias a métodos de Process.

Reproducción y comparación
---------------------------

Con dnfile 0.17.0, dncil 1.0.2 y pefile 2024.8.26, desde la raíz::

   python3 .agents/tools/managed.py > /tmp/historical.json
   cmp /tmp/historical.json research/runs/managed.json
   python3 .agents/tools/managed.py --candidates "$candidates" > /tmp/comparison.json

La carpeta debe contener Bridge.exe e Installer.exe. El modo de
comparación conserva los dos índices y añade una matriz por ejecutable.
Los nodos de methods son firmas calificadas por tipo, nombre, parámetros,
retorno y forma de instancia. El arreglo calls contiene las aristas
como operación, destino y multiplicidad. La resolución de referencias
incluye tipos anidados, tipos genéricos y MethodSpec. El arreglo exceptions
contiene clase de cláusula, tipo capturado y límites de los bloques
protegido y manejador por índice de instrucción. Se omiten literales,
texto de usuario y volcados de instrucciones. Se conservan únicamente
huellas de constantes y cuerpos.

* added y removed indican firmas sin pareja exacta. Una firma modificada
  puede aparecer en ambos conjuntos. Los nombres generados pueden cambiar
  aun con fuentes idénticas.
* same_bytes exige coincidencia del cuerpo leído y la huella normalizada.
  Los tokens numéricos por sí solos no identifican al mismo destino entre PE.
* same_normalized conserva locales, operaciones, argumentos, destinos de
  saltos por posición y regiones de excepción. Sustituye los tokens por
  sus nombres o huellas y unifica formas de salto corto y largo.
* changed identifica una diferencia pendiente de clasificación. La
  optimización, el compilador, los nombres sintéticos y los cambios de
  fuente pueden modificar el resultado.

El decodificador cubre las firmas de los artefactos observados y rechaza
formas desconocidas. La normalización no incluye todos los atributos,
la procedencia de cada nombre externo ni equivalencias algebraicas.
No resuelve reflexión ni despacho virtual en ejecución. La coincidencia
de huellas no demuestra equivalencia funcional. Se recorrieron 164 cuerpos,
sin redistribuir código decompilado ni atribuir a todos ellos una
verificación de comportamiento.


Observación documental XPR-TSK-ASIS-D01-01
------------------------------------------

Conciliación documental candidata. Descripción acotada a la revisión privada de Desktop; no se atribuye automáticamente al baseline común ni se promueve la implementación.

El cotejo individual de los 164 tokens conserva artefacto, firma y CIL de EXEC-04 y nivel del overlay EXEC-05. Resultado: 130 L5 y 34 L6, sin promoción; los dos EXE fueron verificados como bytes, no ejecutados.

Revisión privada: ``d20d0d95cf3c0859026b6e542bcc14a6ad467123``.

Referencia de recepción: ``XPR-TSK-ASIS-D01-01``, incremento ``d5543471f4a00c3492477cdc50159e808310f761``. El registro ``.agents/workspace/agent-engineering/runs/coord-as-is-receipt/receipt.json`` identifica la propuesta, su preimagen, evidencia y límites. No constituye cierre funcional ni nativo.
