Continuidad nativa de Desktop Engineering
=========================================

Se conserva inc-0006 como padre efectivo: la adenda nombra inc-0005,
pero el incremento posterior ya fue publicado. No se reemplazan las
entregas existentes ni se adelanta la aceptación de Coordinación.

X02
---

Se inspeccionaron PATH, DOTNET_ROOT previo a env.sh, ubicaciones del
usuario, sistema y XPR_TOOLS, y originales en caché. No se encontró
SDK ni compilador. Las dos adquisiciones directas fijadas terminaron
con curl 6 (DNS), sin bytes recuperados. No se ejecutaron dotnet --info,
--list-sdks o --list-runtimes. No hay instalación ni autorización de
anfitrión inferida. El control local native_profile.py distingue
presencia de archivos, hashes y cualificación. Su prueba utiliza sólo
fixtures y nunca ejecuta los falsos binarios. Worker-03 conserva los
scripts compartidos. El runner existente aún requiere PATH y SDK
cualificado; no queda autorizado por este control diagnóstico.

D03 y D04
---------

El perfil HLS EVENT de LaunchTranscode, ensayado con siete segundos de
medios propios a 24 fps y GOP 48, produjo cuatro segmentos (2, 2, 2, 1 s),
lista completa y ENDLIST. Se comprobó que cada segmento existe, tiene
más de 2048 bytes y es reconocible por FFprobe. No se ejecutó C# ni se
acredita la publicación concurrente de segmentos.

Un segundo contraejemplo al predicado ZIP de CheckGitHubUpdate conserva
el directorio central, tamaño, prefijo PK y manifest válido; la carga
fixture.bin, alterada sin cambiar el tamaño, falla el CRC. Este resultado
se distingue del truncamiento de inc-0006. La validación estructural
sola no garantiza integridad ni autenticidad. Se requiere un oráculo
sobre el consumidor real antes de corregir producción.

D01 y D05
---------

Se preservan 130 L5, 34 L6, 27 prioritarios (8/8/11), 14 con preparación
y 13 pendientes de preparación. Los nuevos ensayos no promueven métodos.
No se ejecutaron BridgeDirected.cs, InstallerDirected.cs ni Windows
Forms. X01, X02 y X03 abiertos. No se modifica el binding, los locks,
los scripts comunes ni las fuentes productivas.
