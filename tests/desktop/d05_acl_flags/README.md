# D05: diagnóstico dirigido de flags ACL

Este kit ejecuta sólo acl_denial. No contiene el caso de corte abrupto
ni vuelve a ejecutar Windows 0007. El expediente anterior mostró para
archivo y directorio las mismas tres ACE ordenadas, huellas iguales
y cero ACE temporales; los campos agregados de flags y SDDL difirieron.
Esos dos booleanos no determinan qué bits cambiaron ni su causa.

Por cada objeto, se registran sólo booleanos antes, después y cambio,
el conteo, y huellas con sal efímera. No se publican SID, rutas ni
descriptores completos. Ante fallas de sistema se registra el tipo y
el código de error, no el mensaje que podría incluir una ruta. Interpretación por bit:

- present: presencia de una DACL. No es un detalle de formato.
- defaulted: procedencia predeterminada de la DACL; puede influir en
  el tratamiento de las ACE heredables.
- protected_acl: controla si el objeto admite ACE heredadas; un
  cambio puede alterar la propagación futura.
- auto_inherited: indicador de procesamiento de herencia automática.
- auto_inherit_required: indicador de solicitud/configuración de
  propagación automática; debe distinguirse del anterior.

Fuente: Microsoft Win32, SECURITY_DESCRIPTOR_CONTROL:
https://learn.microsoft.com/en-us/windows/win32/SecAuthZ/security-descriptor-control

Un cambio sólo textual en SDDL es representacional únicamente si la
DACL binaria ordenada y los cinco bits coinciden y no queda la ACE
agregada. Un cambio de flag no se acepta, aunque las ACE y los accesos
actuales parezcan iguales. Si hay REVIEW, devuelva las bitácoras para
determinar la disposición; no cambie ACL de archivos reales.

Use Windows con .NET Framework 4.8 o posterior, TEMP fijo en NTFS,
sin puntos de reanálisis y usuario no elevado. Extraiga este ZIP y,
desde la carpeta extraída, verifique primero su SHA-256:

    py -3.14 run_windows.py --archive "../xpr-d05-acl-flags-private-windows.zip" --expected-sha256 <SHA256> --verify-only

Para ejecutar sólo el diagnóstico y empaquetar evidencia:

    py -3.14 run_windows.py --archive "../xpr-d05-acl-flags-private-windows.zip" --expected-sha256 <SHA256> --approved-output d05-acl-flags-results.zip

Devuelva ese ZIP. PASS exige Win32 5, identidad conservada, entrada
pendiente, DACL/flags restaurados, retiro idempotente, integridad del
centinela y limpieza. La compilación local no acredita ejecución nativa.
