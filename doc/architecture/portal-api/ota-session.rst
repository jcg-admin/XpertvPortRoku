NET-06 — OTA, configuración y sesión
====================================

:Estado: AS-IS recuperado y obligaciones candidatas; sin aprobación productiva.
:Responsable: XPR-COORD-01.
:Fuente congelada: ``ecbfdcffce8c2dc768519044351fabb5b9b2e40a``.

``OtaKitTask.RunOtaCheck`` selecciona URLs por defecto o del kit, solicita
texto de configuración y manifest con esperas de 7 s y 5 s respectivamente.
La respuesta de kit se evalúa por ``v4a21_saveOta``. La persistencia verifica
relectura y bytes, actualiza referencia y generación, invalida caché. No se
acredita atomicidad de almacenamiento ni autenticidad remota. El manifest
indica build; no es una instalación de distribución.

``OnOtaDone`` invalida caché y, cuando se reporta actualización, limpia el
host preferido. Puede solicitar renovación si cambia ``kv``, existe bandera
correspondiente o falla la condición local, sin iniciar renovación simultánea
cuando ya está en curso. Se separan fallo de kit, fallo de red y aviso de
build. En la versión 0.1.0, los callbacks y la política de selección de versiones
eran inspección estática; ninguna actualización real fue realizada.

La OTA Roku de configuración no es el actualizador Desktop. D04 sigue
fail-closed; las alternativas cooperativas AUT-01–AUT-07 de inc-0018 no
conceden autoridad a OTA ni introducen una raíz de confianza. Se propone
cualificar monotonicidad, autenticidad, publicación y lectura de una misma
revisión, además de los efectos de sesión, sin aprobar aún una política.

Evolución 0.2.0 — Monotonicidad y persistencia
----------------------------------------------

E19–E23 reproducen con archivos y registro simulados: un kit activo 12
admite el 11 si el empaquetado es 10; se rechaza 9; los mismos bytes vuelven
a escribirse aun si no se informa cambio; se admite contenido distinto con
la misma versión. No se acredita autenticidad ni instalación real.
E24 verifica alternativa de persistencia cuando falla la relectura inicial.
E25–E26 muestran que, si la escritura simulada altera la copia activa y el
respaldo falla, el resultado informa fallo; la caché aún contiene la revisión
anterior, pero tras reiniciar caché se selecciona el kit empaquetado.
E27–E28 separan caché por generación y lectura de archivos actuales.
E29 verifica los dos destinos sintéticos de OTA y cambio de marcador; E30–E31
la invalidación de preferencia y la guarda de renovación.

El modelo M10–M16 explora una transición lógica cooperativa por revisión,
verificación, staging y confirmación, que preserva el estado previo ante
fallo. Usa una versión estrictamente creciente como hipótesis candidata.
No prueba atomicidad de archivos, autoridad auténtica, concurrencia nativa
ni política de rollback aprobada. El valor de versión no sustituye identidad,
autenticidad ni autorización. D04 continúa separado y fail-closed.


Observación documental XPR-TSK-ASIS-D04-02
------------------------------------------

Conciliación documental candidata. Descripción acotada a la revisión privada de Desktop; no se atribuye automáticamente al baseline común ni se promueve la implementación.

No confundir configuración del kit con selección del ZIP Installer. La frontera de confianza del portal permanece bajo Coordinación; la presente cualificación no invoca servicios.

Revisión privada: ``d20d0d95cf3c0859026b6e542bcc14a6ad467123``.

Referencia de recepción: ``XPR-TSK-ASIS-D04-02``, incremento ``d5543471f4a00c3492477cdc50159e808310f761``. El registro ``.agents/workspace/agent-engineering/runs/coord-as-is-receipt/receipt.json`` identifica la propuesta, su preimagen, evidencia y límites. No constituye cierre funcional ni nativo.
