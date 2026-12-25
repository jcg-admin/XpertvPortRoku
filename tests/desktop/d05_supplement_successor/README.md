# Suplemento D05, ejecución por caso

Este kit sucede al ejecutable que registró Win32 5 y se detuvo al
comparar el SDDL restaurado del directorio. El resultado original no
incluye dos descriptores; no permite distinguir una normalización
representacional de un cambio real. El código productivo no cambió.

El arnés retira sólo las ACE DENY temporales añadidas al archivo y al
directorio del fixture. Conserva el control estricto: DACL binaria
ordenada y flags de presencia, protección e herencia iguales, sin ACE
temporal remanente. Una diferencia sólo en la cadena SDDL es admisible
únicamente si pasan esos controles. El registro muestra igualdades,
conteos y huellas con sal efímera; no imprime SID ni descriptores completos.

Requisitos: Windows, .NET Framework 4.8 o posterior, carpeta TEMP local
NTFS sin puntos de reanálisis y usuario ordinario (no ejecutar elevado).
Extraiga el ZIP. Desde su carpeta, verifique el paquete con el SHA-256
indicado en el mensaje de entrega:

    py -3.14 run_windows.py --archive "..\xpr-d05-supplement-successor-windows.zip" --expected-sha256 <SHA256> --verify-only

Después puede ejecutar cada caso con un archivo de salida distinto:

    py -3.14 run_windows.py --archive "..\xpr-d05-supplement-successor-windows.zip" --expected-sha256 <SHA256> --case abrupt_child_reopen --approved-output d05-abrupt-reviewed-results.zip
    py -3.14 run_windows.py --archive "..\xpr-d05-supplement-successor-windows.zip" --expected-sha256 <SHA256> --case acl_denial --approved-output d05-acl-reviewed-results.zip

Alternativamente, omita --case para obtener ambos resultados en el mismo
ZIP; el runner inicia dos procesos independientes y conserva salida,
error, código y hashes separados. Una falla no invalida ni bloquea la
evidencia del otro caso. Devuelva los ZIP originales resultantes.

- acl_denial: denegación Win32 5, identidad/bytes preservados y retiro
  pendiente; DACL exacta al restaurar, retiro controlado, reintento
  idempotente, centinela y limpieza correctos.
- abrupt_child_reopen: checkpoint FLUSHED del hijo creado por el propio
  arnés y salida abrupta correlacionada. El diario se reabre, retira el
  original y conserva un sucesor de contenido igual e identidad distinta.

No vuelve a ejecutar Windows 0007. No se acredita ninguna de estas
ejecuciones a partir de la compilación local o de las pruebas sintéticas
del validador. Para reproducir el EXE, los hashes y las opciones exactas
de Roslyn/net48 están en build-proof.json y source/build.sh.
