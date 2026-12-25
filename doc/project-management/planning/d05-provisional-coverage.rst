Conciliación de la cobertura provisional D05
============================================

La fuente de los cuatro contratos es ``RunProvisionalCases`` en
``4f1c17e:tests/desktop/PackageAdmissionTests.cs``. La corrección D05 ya
no invoca ``RevalidateProvisional`` ni ``DiscardProvisional``: probar esos
métodos retirados no acreditaría la ruta productiva de hoy.

* **Stale provisional is discarded**: el caso de autoridad caducada
  después de escribir comprueba que el archivo provisional ya tenía
  contenido, que se retira sin avisos y que los bytes y la autoridad del
  paquete previo siguen vigentes.
* **Current provisional is retained**: caso explícito restablecido.
  Verifica las dos barreras de autoridad (antes y después de escribir),
  la selección anterior durante la segunda barrera, la publicación y
  lectura autorizadas, la preservación de un archivo ajeno y el silencio.
* **Locked stale provisional remains rejected**: el doble portable
  prueba rechazo, bytes conservados, retiro pendiente, diagnóstico con
  ruta y reintento. El caso nuevo Windows usa un archivo abierto con
  ``FileShare.None`` en la segunda barrera y verifica el retiro tras
  liberar el handle. Ese caso está compilado, no ejecutado.
* **Missing provisional cleanup is idempotent**: caso restablecido. Con
  un registro confirmado y un archivo ya ausente, dos reintentos tras
  reabrir el diario no generan avisos, no seleccionan el paquete y
  consumen el registro sin dejar pendientes.

El reporte previo de 76 PASS y el GREEN de 75 PASS tienen una diferencia
numérica de uno; no son resultados sobre el mismo universo. No hay una
bitácora por caso acreditada de la corrida exacta de 76 en los objetos
originales perdidos. Los cuatro casos retirados estaban en la entrada
completa, no en la entrada portable reproducida. No se deducen cuatro
pérdidas portables ni una falla de esa resta. En los archivos conservados
de la reproducción, los 71 casos de RED (70 PASS, 1 FAIL) pasan a 75 en
GREEN: el caso de falta de reintento durable se sustituye por el de
reapertura y se agregan cuatro fronteras (abandono, intención sin
confirmar, segunda sesión y registro dañado). El caso de reemplazo de
archivo se conserva y pasa de FAIL a PASS.

Esta conciliación mantiene esos 75 casos y agrega dos portables:
77 PASS, 0 FAIL. El RED de este lote, con los mismos 77 casos, produjo
76 PASS y 1 FAIL porque el diagnóstico no identificaba la ruta. Ese
76 es nuevo y no representa la corrida histórica reportada. El cambio
productivo sólo precisa el diagnóstico de retiro pendiente; no altera
identidad ni autoridad. La compilación net48 fue reproducible en dos
directorios. El estado sigue en cualificación, sin aceptación de producto
ni ejecución WinForms/NTFS.
