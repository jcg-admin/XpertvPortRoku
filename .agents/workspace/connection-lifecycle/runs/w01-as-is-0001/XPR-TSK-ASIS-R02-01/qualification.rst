Conciliar intento, propietario y respuesta Bridge
=================================================

:Control: XPR-COORD-W01-ASIS-0001.
:Tarea: XPR-TSK-ASIS-R02-01.
:Perspectiva: AS-IS, baseline ``561b6bd691d7fafb275bccfa312793b8e2d51726``.
:Revisión Worker: ``0de014eb977eca7fcc2247b6db1b49a40754af93``.
:Estado: awaiting_review, sin aceptación institucional.

Hallazgos
---------

BR-01
~~~~~

TryStartVodViaBridge retira selección, captura host y asigna nodo,
generation, action=session y payload. RunBridgeTask captura generation,
normaliza host y publica resultado terminal con SID/URL si se admite
respuesta. OnBridgeSessionResult contrasta identidad del nodo vigente y
generation del resultado; no compara una identidad individual de operación.

Límite: Resultado positivo y efecto registrado no son prueba de HTTP ni
reproducción efectiva.

Siguiente control: Conciliar identidad de operación y resultado con Desktop
sin adoptar SID, URL o generation universales.

BR-02
~~~~~

Un error vigente establece FAILED, pero no retira el Task ni SID. B2
conserva RUN y admite otro positivo; tras RetireVodSelection se rechaza el
evento retirado y se admite contenido igual desde propietario nuevo. B1
cerca nodo y generación; F12 de Coordinación distingue positivos
iguales/diferentes.

Límite: Dobles de PlayUrl; F12 se reconoce por la comunicación de
adjudicación, no se reclama como nueva ejecución local.

Siguiente control: Adjudicar idempotencia por identidad y vigencia sin
rechazar universalmente resultados nuevos.

BR-03
~~~~~

StopPcBridge captura bridgeSessionHost y SID antes de limpiar referencias;
si el host está vacío lee configuración vigente. RetireVodSelection llama
sólo si SID no vacío. La ruta stop de BridgeTask añade cabecera SID si se
conoce; una operación sin SID no está dirigida al propietario.

Límite: No se infiere cancelación de productor remoto, ni se extrapola a C#
de otra revisión.

Siguiente control: Conciliar host cambiado y confirmación de cierre con
Worker-02.

Matriz de fronteras
-------------------

.. list-table::
   :header-rows: 1

   * - Dimensión
     - Señal o responsable
     - Interpretación
   * - selección VOD
     - vodGen
     - varias variantes pueden compartirlo
   * - intento de sondeo
     - vodProbeAttempt
     - no extrapolable a Bridge
   * - propietario Bridge
     - nodo, bridgeHost
     - result.generation y nodo cercan retorno
   * - operación
     - action / payload
     - sin ID individual de solicitud
   * - resultado
     - generation, ok, sid, playUrl
     - contenido no identifica ocurrencia
   * - retiro
     - STOP, limpiar referencia, SID/host capturados
     - no confirma finalización remota

Evidencia recuperable
----------------------

* BR-B1: ``research/worker01/inc-0018/p5-p7/result.json``, RKU-01-B1.

* BR-B2: ``research/worker01/inc-0019/result.json``, RKU-01-B2; F13.

* BR-B3: ``research/worker01/inc-0020/result.json``, RKU-01-B3; F17.

* SEM-MODEL: ``research/worker01/inc-0020/model-result.json``, F19, contramodelo.

Cierre documental
-----------------

Los destinos, preimágenes, localizadores y parches se registran en
``documentation-impact.json``. No se modifican directamente documentos
compartidos. No se repiten las pruebas históricas: se concilian sus
registros y la identidad de las rutinas. Render Sphinx/PlantUML,
adjudicación independiente y cualquier afirmación nativa permanecen
pendientes; se registra trabajo residual.
