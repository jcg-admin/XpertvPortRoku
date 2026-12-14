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
build. Los callbacks y la política de selección de versiones son inspección
estática; ninguna actualización real fue realizada.

La OTA Roku de configuración no es el actualizador Desktop. D04 sigue
fail-closed; las alternativas cooperativas AUT-01–AUT-07 de inc-0018 no
conceden autoridad a OTA ni introducen una raíz de confianza. Se propone
cualificar monotonicidad, autenticidad, publicación y lectura de una misma
revisión, además de los efectos de sesión, sin aprobar aún una política.
