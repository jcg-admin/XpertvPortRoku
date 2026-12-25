D05: el criterio ACL sigue en REVIEW
====================================

En el archivo y en el directorio, el único cambio de los cinco flags es
SE_DACL_AUTO_INHERITED de falso a verdadero. Coinciden los bytes, el
orden y la huella de las tres ACE; no queda la regla temporal. La prueba
demuestra denegación Win32 código 5 y conserva la identidad, pero no
alcanza el hito de recuperación posterior a la restauración.

El flag informa el tratamiento de la herencia automática de la DACL.
No se observó un cambio en el bit de protección ni se acreditó un cambio
de acceso efectivo en esta toma. Es una diferencia de estado del
descriptor, no sólo de representación SDDL. El expediente no determina
en qué escritura apareció el bit. No se altera el comparador estricto.

Siguiente prueba secundaria: medir los cinco flags antes de agregar DENY,
inmediatamente después de agregarla y después de retirarla, en ambos
objetos. Como comparador separado, usar un objeto creado por herencia
normal en el laboratorio únicamente si el preflight confirma
AUTO_INHERITED=true sin modificar flags. Conservar las huellas
ordenadas y los resultados sin SID, rutas ni descriptores completos.
No repetir el corte abrupto aceptado ni la campaña 0007.

Referencia: https://learn.microsoft.com/en-us/windows/win32/SecAuthZ/security-descriptor-control
