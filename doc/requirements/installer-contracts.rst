Selección de paquetes y cierre de respuestas
=============================================

.. note::

   Evidencia de la comparación retirada. Los comandos históricos
   corresponden al corte Git be8bb8b, no a la admisión vigente.
   Consulta :doc:`/engineering/build` para la preparación propia.

XPR-EXEC-03 · Instalador. En la revisión 497e95b se encontraron dos
rutas en las que una respuesta HTTP de error quedaba sin liberar.
En QueryDeviceInfo el resultado seguía siendo nulo. En BtnLaunch_Click
se registraba el fallo. En ambos casos GetResponse podía lanzar una
WebException con Response antes de entrar al bloque using. La corrección
libera esa respuesta cuando existe y conserva el resultado anterior.

La prueba compara 39 casos por revisión. Cuatro fallaron en 497e95b,
dos por cada recurso integrado. El doble de HTTP conservaba una respuesta
abierta por cada 503 de consulta o lanzamiento aunque el resultado visible
era correcto. Los 39 pasaron tras la corrección, incluidos fallos sin
respuesta, XML incompleto y éxito. El contador acredita llamadas a Dispose
en el doble. Queda por medir la vida del transporte real en Windows.

Reproducción
-------------

Preparar :doc:`/engineering/toolchain` y usar el candidato optimized de :doc:`/engineering/build`.
Si falta en dist/experimental, ejecutar el comando de recuperación y
usar la carpeta de resultados que contiene Installer.exe y Channel.zip
como argumento de --candidate en ambas pruebas::

   source build/env.sh
   rev=977f4dad21ab4b706a2e883cf3ead0f6d82cc866
   bash build/recover.sh "$rev" optimized
   python3 -B .agents/tools/installer_contracts.py --candidate "$dir" --baseline
   python3 -B .agents/tools/installer_contracts.py --candidate "$dir"

El primer comando de prueba debe terminar con código 1 y exactamente
cuatro fallos en los dos casos 503. El segundo debe devolver cero.
research/runs/exec03/installer.log conserva los resultados y las huellas
SHA-256 de las fuentes. El inventario común se incluye una sola vez.

Conciliación
------------

* El índice del registro clasifica los 88 cuerpos de B por responsabilidad,
  nombre y RVA. Los callbacks heredan la categoría del método que los
  declara. Los constructores de objetos de captura se distinguen como
  cierre léxico. La última columna remite a la comparación B/C de
  :doc:`/engineering/build` anterior a esta corrección. Sin par significa que no existe
  la misma firma. La clasificación de 88 cuerpos es estática.
* dnfile lee ambos instaladores como datos y valida sus SHA-256.
  El recurso XuperTV-v3-fixed.zip del histórico coincide con el ZIP
  Manguangua 49. El del candidato coincide con Channel.zip 50.
  Ambos se incrustan por separado en un arnés .NET 8. Se compila
  también sin recurso para comprobar la versión cero y el archivo local.
* Un ZIP externo seleccionado tiene prioridad. Cuando desaparece,
  GetPackageBytes vuelve a usar el integrado o, en su ausencia, el local.
  El método no actualiza la etiqueta de la pantalla. Queda decidir si
  se debe confirmar esa sustitución antes de instalar.
* Se comprueban persistencia de dos campos en un perfil temporal,
  configuración parcial, nombres alternos del dispositivo, indicador
  de modo de desarrollo, inferencia de video y resumen de respuesta.
  Los transportes y la cola de trabajo se sustituyen por dobles en memoria.
  El caso de lanzamiento nunca envía órdenes a un televisor.

N5 sigue parcial. Faltan la interfaz y concurrencia reales de Windows,
el cierre durante operaciones en curso y la limpieza del ZIP temporal
de actualización. Se mantienen las pruebas de :doc:`/architecture/installer` para
comparación de versiones y tratamiento de errores de actualización.
No se ejecutaron los instaladores, una actualización OTA ni un despliegue.

Reverificación independiente de recurso y pendientes de ciclo de vida
---------------------------------------------------------------------

El recurso CLR único del instalador histórico coincide byte a byte con
XuperTV-vManguangua-fixed.zip. El CRC de todas las entradas pasó y el
manifiesto integrado declara build_version 49. El oráculo Python rechazó
versiones inválidas, desbordamiento y ZIP corrupto; no sustituye el método
C# ReadEmbeddedBuildVersion.

Se identificaron dos rutas para pruebas dirigidas: RetireDownload descarta
la identidad de la ruta aun cuando falla la eliminación; PostPluginInstall
cierra el StreamReader de la respuesta HTTP excepcional, pero no muestra
un using explícito para la respuesta como en el camino exitoso. Deben
reproducirse con inyección de fallas y observación de recursos; no se
declaran fugas confirmadas. Véase ``research/worker02/windows-native.rst``.


Observación documental XPR-TSK-ASIS-D04-01
------------------------------------------

Conciliación documental candidata. Descripción acotada a la revisión privada de Desktop; no se atribuye automáticamente al baseline común ni se promueve la implementación.

CST05/SEM05: distinguir admisión estructural ZIP, identidad y autorización, efecto lógico y limpieza. Composición diagnóstica 42/42 frente a 39/42; analizador 350/350. No adoptar presupuestos que rechazan entradas legítimas; no sustituir lector.

Revisión privada: ``d20d0d95cf3c0859026b6e542bcc14a6ad467123``.

Referencia de recepción: ``XPR-TSK-ASIS-D04-01``, incremento ``d5543471f4a00c3492477cdc50159e808310f761``. El registro ``.agents/workspace/agent-engineering/runs/coord-as-is-receipt/receipt.json`` identifica la propuesta, su preimagen, evidencia y límites. No constituye cierre funcional ni nativo.

Fronteras residuales de admisión y efecto
-----------------------------------------

D04-F01–06 y AUT-01–07 distinguen autoridad, identidad ZIP, selección manual, manifest, confirmación y limpieza. Un ZIP válido no confiere autoridad. El actualizador fail-closed no autoriza extender sus reglas a GetPackageBytes. La revalidación previa no acredita atomicidad con proveedor externo; SEM-05 requiere distinguir efecto confirmado y limpieza física. Se conservan los límites vigentes; los presupuestos experimentales no se adoptan.

Propuesta de ``XPR-TSK-ASIS-D04-03``, padre privado ``d5543471f4a00c3492477cdc50159e808310f761``.
No constituye aceptación ni cualificación nativa.


Cualificación aislada Desktop ASIS-0003 — D04
---------------------------------------------

Las ocho fronteras se evaluaron mediante etiquetas en memoria. ZIP válido sin autoridad
sintética vigente no admite el candidato OTA; identidad y manifest se comprueban por separado.
Confirmación requiere provisional preparado, solicitud/selección vigente y autoridad; la
limpieza se observa aparte. No se acredita proveedor real, linealización del producto, ZIP
productivo ni presupuesto nuevo. Se preservan AUT-01–07, SEM-05, 350/42 y fail-closed.

Campaña sintética: control defectuoso 11/18; modelo 18/18. Evidencias pendientes de adjudicación
en ``XPR-TSK-ASIS-D04-04``. No se atribuye equivalencia productiva ni nativa.


Migración aislada Desktop D04
-----------------------------

Se materializaron 59 renombres exactos R100 en laboratorio y se conservaron 9 rutas por el filtro auténtico. Los consumidores históricos se preservan por revisión; los cambios de localizador y de manifiesto son propuestas, no cierre funcional. Se reprodujeron 18 casos por modo sin alterar expectativas. Se conservan AUT-01–07, 350/42 históricos y fail-closed; no se cambian presupuestos.

Cualificación de consumidores D04
=================================

Se verificaron 68 rutas, 1 propuestas de consumidor y 67 controles puros.
Las propuestas no acreditan ejecución histórica ni autorización de retirada.

Cualificación dirigida de consumidores D04
==========================================

Se conservaron 68 rutas, con 10 expedientes de futura
adjudicación y 1 propuestas de consumidor verificadas.
Los stubs sintéticos no acreditan ejecución histórica, cierre dinámico ni
retirada autorizada. Se preservan las obligaciones y autoridades vigentes.

Diez expedientes conservan identidad y modo. Se comprueba presencia
del generador por ruta explícita, sin ejecutar el consumidor histórico.
Se conservan AUT-01–07, SEM-05 y D04 fail-closed.

Disposición residual de localizadores Desktop
=============================================

Control ASIS-0007; unidad D04. Se revisaron 22 relaciones
residuales y 51 registros de manifiesto. No se ejecutaron consumidores
históricos, ni se autoriza retirada, admisión BLD07 o promoción.

* ``ACTIVE_DOCUMENT_LOCATOR_PROPOSED``: 1.
* ``COLOCATED_DEPENDENCY_IDENTITY_VERIFIED_RUNTIME_RESERVED``: 4.
* ``EXECUTABLE_DEPENDENCY_IDENTITY_VERIFIED_RUNTIME_RESERVED``: 2.
* ``FROZEN_REFERENCE_PRESERVED``: 6.
* ``OUTPUT_EFFECT_RESERVED``: 1.
* ``RETAINED_POLICY_REFERENCE_VERIFIED``: 8.

Localizadores candidatos (no sustituyen la procedencia congelada):

* ``research/worker02/windows-native.rst``
  -> ``.agents/workspace/bridge-decompilation/runs/desktop-historical-root/windows-native.rst``.

La recuperación histórica conserva la revisión exacta del registro.
Los destinos requieren adjudicación de Coordinación antes de retirada.

Se conservan AUT-01–07, SEM-05 y D04 fail-closed.
