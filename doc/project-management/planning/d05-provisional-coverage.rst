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

Comparación con el libro histórico
----------------------------------

Se cotejaron las 76 filas ``Desktop D05 GREEN`` y las tres nativas en
``Test Cases`` del libro operativo conservado en Library, versión 1.
Se preservó la proyección por caso y el hash del libro en
``.agents/workspace/product-characterization/runs/coord-d05-historical-reconciliation/execution.json``.
Esto acredita qué se reportó y no recupera el log original ni sus commits.

De 76 a 75: **70 nombres coinciden**, cinco controles tienen un nombre
distinto en la reproducción (denegación y reapertura, recuperación de
selección, intención sin confirmar, exclusión por lease y registro
dañado), y no se mantuvo separado el caso histórico que sustituye el
archivo por otro de iguales bytes. El GREEN de 75 sí prueba la
sustitución con iguales bytes al renombrar el original, pero no la
trata como un caso adicional con el original eliminado. Ninguno de los
cuatro casos retirados de la entrada completa figura entre esos 76
PASS portables. No corresponde restar cuatro ni inferir un FAIL.

La primera conciliación obtuvo 77 PASS, con RED 76 PASS/1 FAIL por
diagnóstico sin ruta y GREEN 77 PASS/0 FAIL. La corrida final conservó
esos 77 y restableció por separado el reemplazo con bytes idénticos sin
original retenido: **78 PASS, 0 FAIL**. El cotejo final da 71 nombres
iguales, cinco equivalencias de contrato y dos nuevos casos provisionales
portables. También se restableció el caso Windows de retiro idempotente
ante un archivo ausente, junto al de provisional obsoleto bloqueado.
La compilación net48 fue reproducible en dos directorios, pero las
pruebas nativas se conservan como NOT_RUN. D05 sigue en cualificación.
