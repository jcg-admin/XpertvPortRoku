.. _xpr-iss-0003:

=================================
Truncamiento del libro de gestión
=================================

:Versión: 1.0.0
:Estado: truncamiento resuelto en cf84a08a; sin aceptación.
:Identificador: XPR-ISS-0003

Modelo PASS de 63 hojas/11902 filas; escritor y recálculo PASS, verificador estricto FAIL. Modular Backlog M43 (38860 unidades UTF-16) y Sprint Backlog I10 (35927) exceden 32767; LibreOffice truncó ambas. Libro inválido, entrega bloqueada. ACT0005 reserva reparación reversible sin cambiar JSON ni denominadores. No cierre hasta reconstrucción y verificación efectiva del libro.

**Fuente.** Resultado efectivo registrado en :ref:`xpr-act-0005`.

Remediación técnica localizada verificada en a1cb69396 con reconstrucción exacta de dos continuaciones; libro de fuente integrada más reciente pendiente. Mantener abierto el impedimento de entrega hasta verificación del corte efectivo.

Cierre técnico del impedimento de truncamiento: el corte integrado cf84a08a verificó reconstrucción completa de ambas continuaciones, 166 fórmulas y cero errores. Entrega privada comprobada; referencia de evidencia en ACT0005. El ancestro no disponible es una obligación separada que permanece abierta; no se declara aceptación del RTM.
