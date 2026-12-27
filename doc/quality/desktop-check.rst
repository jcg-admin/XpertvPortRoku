Correspondencia entre fuentes y ejecutables Windows
====================================================

.. note::

   Evidencia de la comparación retirada. Los comandos históricos
   corresponden al corte Git be8bb8b, no a la admisión vigente.
   Consulta :doc:`/engineering/build` para la preparación propia y
   :doc:`/engineering/windows-verification` para los arneses vigentes.

T07 · O2 · B-02. Evidencia incremental sobre :doc:`/project-management/succession/baseline` y
:doc:`/architecture/desktop`. El repositorio incluye ambos archivos C# en la carpeta
``installer`` del canal. La revisión 69e04d3 contiene esas fuentes.
El historial de los EXE registra cambios posteriores, incluido 8656d3b.
Las diferencias siguientes impiden atribuir los binarios distribuidos
a una compilación directa de esas fuentes sin cambios.

.. figure:: diagrams/desktop-check.svg
   :alt: Diferencias de métodos y versiones entre las fuentes y los dos ejecutables

   Comparación estática de los entregables. Las flechas punteadas indican
   comparaciones, sin establecer una cadena de compilación.

Resultados
----------

* Puente. Los 28 nombres detectados en BridgeForm también aparecen en la
  tabla MethodDef del ejecutable. Hay tres definiciones adicionales con
  dirección relativa distinta de cero, ``SanitizeIsoLang``,
  ``ClassifyAudioTrack`` y ``ProbeAudioTracks``. Esto fortalece B-02 frente
  a la búsqueda de texto anterior. D-03 sigue limitado al mapeo de audio
  de la fuente. La presencia de métodos no prueba su invocación.
* Instalador. MainForm comparte 32 nombres de método. La tabla Constant
  almacena 49 para ``EmbeddedBuildVersion``, frente a 47 en la línea 56
  de XuperTvInstaller.cs. D-01 afecta la reconstrucción desde esa fuente.
  Falta comprobar la decisión OTA real del ejecutable.
* El recurso ``XuperTV-v3-fixed.zip`` del instalador contiene exactamente
  los 1 480 538 bytes del ZIP Manguangua, build 49. El archivo raíz que
  comparte el nombre del recurso es build 47. Comparar sólo los nombres
  produciría una identificación errónea.

Reproducción
------------

Desde la raíz, con Python y pip, instalar los lectores de metadatos PE y
.NET de PyPI en un directorio temporal. La prueba lee datos sin ejecutar
los EXE ni guardar el contenido de los recursos en disco.

.. code-block:: bash

   deps=$(mktemp -d)
   python3 -m pip install --target "$deps" dnfile==0.17.0 pefile==2024.8.26
   PYTHONPATH="$deps" python3 .agents/tools/desktop_check.py

Resultado registrado en ``research/runs/desktop.log`` con salida 0.
La prueba exige reproducir las diferencias conocidas. Ante un cambio se
deben revisar los resultados y la procedencia antes de actualizar las
expectativas. El reconocimiento de declaraciones C# usa el formato de
los dos formularios actuales. Se comparan nombres sin constructores ni
métodos sintéticos, sin distinguir sobrecargas ni comparar instrucciones.

Para cerrar T07 se requiere localizar las fuentes correspondientes,
reconstruir con versiones de compilador y recursos documentadas y probar
en Windows aislado la selección de dos pistas sintéticas, la actualización
simulada y la liberación de procesos. La causa de la divergencia sigue abierta.


Observación documental XPR-TSK-ASIS-D05-02
------------------------------------------

Conciliación documental candidata. Descripción acotada a la revisión privada de Desktop; no se atribuye automáticamente al baseline común ni se promueve la implementación.

Conservar los cinco arneses históricos y N01–N08 por revisión exacta y perfil. Los ensayos CoreCLR y compilaciones net48 previas sólo cubren sus respectivos medios; ninguna ejecución nativa en esta oleada.

Revisión privada: ``d20d0d95cf3c0859026b6e542bcc14a6ad467123``.

Referencia de recepción: ``XPR-TSK-ASIS-D05-02``, incremento ``d5543471f4a00c3492477cdc50159e808310f761``. El registro ``.agents/workspace/agent-engineering/runs/coord-as-is-receipt/receipt.json`` identifica la propuesta, su preimagen, evidencia y límites. No constituye cierre funcional ni nativo.

Criterios residuales de cierre Windows STA
------------------------------------------

N01–N08 se cruzaron con cuatro perfiles y cinco arneses, produciendo 16 obligaciones por perfil aplicable. Se distinguen observaciones aislables y cierre nativo: salida de STA, cola y handle, socket, PID, provisional, respuesta HTTP y directorios. N04, N06, N07 y N08 requieren arnés nativo específico; compilación net48 y CoreCLR no constituyen ejecución Windows STA. No se ejecutaron originales.

Propuesta de ``XPR-TSK-ASIS-D05-03``, padre privado ``d5543471f4a00c3492477cdc50159e808310f761``.
No constituye aceptación ni cualificación nativa.


Cualificación aislada Desktop ASIS-0003 — D05
---------------------------------------------

Las 16 obligaciones por perfil, cuatro declaraciones y cinco arneses se conservaron por hash. El
modelo distingue cancelación, orden FIFO, propiedad y callback tardío; los handles son
contadores sintéticos. N03, N06, N07 y N08 no se cubren mediante un modelo de cola, y N04 sólo
tiene evidencia conceptual. N04, N06, N07, N08 no tienen un arnés nativo específico acreditado.
No se ejecutó Windows STA.

Campaña sintética: control defectuoso 3/8; modelo 8/8. Evidencias pendientes de adjudicación en
``XPR-TSK-ASIS-D05-04``. No se atribuye equivalencia productiva ni nativa.


Migración aislada Desktop D05
-----------------------------

Se materializaron 17 renombres exactos R100 en laboratorio y se conservaron 1 rutas por el filtro auténtico. Los consumidores históricos se preservan por revisión; los cambios de localizador y de manifiesto son propuestas, no cierre funcional. Se reprodujeron 8 casos por modo sin alterar expectativas. Se mantienen N01–N08, 16 obligaciones y cinco arneses; no se acredita cierre nativo.

Cualificación de consumidores D05
=================================

Se verificaron 18 rutas, 2 propuestas de consumidor y 27 controles puros.
Las propuestas no acreditan ejecución histórica ni autorización de retirada.

Cualificación dirigida de consumidores D05
==========================================

Se conservaron 18 rutas, con 0 expedientes de futura
adjudicación y 2 propuestas de consumidor verificadas.
Los stubs sintéticos no acreditan ejecución histórica, cierre dinámico ni
retirada autorizada. Se preservan las obligaciones y autoridades vigentes.

Las guardas distinguen el origen de resource_contract y output_contract
y el caso de ausencia opcional. Se verificaron seis registros de merge
históricos. N01–N08 y las obligaciones Windows STA permanecen pendientes.

Disposición residual de localizadores Desktop
=============================================

Control ASIS-0007; unidad D05. Se revisaron 33 relaciones
residuales y 12 registros de manifiesto. No se ejecutaron consumidores
históricos, ni se autoriza retirada, admisión BLD07 o promoción.

* ``ACTIVE_DOCUMENT_LOCATOR_PROPOSED``: 3.
* ``COLOCATED_DEPENDENCY_IDENTITY_VERIFIED_RUNTIME_RESERVED``: 4.
* ``CROSS_OWNERSHIP_CONSUMER_RESERVED``: 2.
* ``EXECUTABLE_DEPENDENCY_IDENTITY_VERIFIED_RUNTIME_RESERVED``: 3.
* ``EXPLICIT_IMPORT_LOCATOR_PROPOSED_RUNTIME_RESERVED``: 1.
* ``FROZEN_REFERENCE_PRESERVED``: 14.
* ``QUALIFIED_GUARD_RUNTIME_RESERVED``: 5.
* ``RETAINED_POLICY_REFERENCE_VERIFIED``: 1.

Se preservan N01–N08 y 16 obligaciones por perfil; sin ejecución STA.
