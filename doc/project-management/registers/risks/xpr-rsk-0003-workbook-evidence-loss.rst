.. _xpr-rsk-0003:

==============================
Pérdida de texto en proyección
==============================

:Versión: 1.0.0
:Estado: abierto; sin aceptación.
:Identificador: XPR-RSK-0003

Riesgo abierto: la limitación de hoja puede truncar residuos/criterios y producir conclusiones erróneas si se confía en escritor o recálculo. Mitigación: :ref:`xpr-act-0005`, continuación generada con claves y reconstrucción estricta, no modificar autoridad. :ref:`xpr-iss-0003` registra el fallo real; no publicar libro hasta PASS. Dueño Quality/Build, revisión independiente Coordinación.

**Fuente.** Resultado efectivo registrado en :ref:`xpr-act-0005`.

Mitigación comprobada localmente en a1cb69396: dos continuaciones exactas, 166 fórmulas sin cambio y cero errores del verificador. Riesgo de nueva revisión persiste; regenerar y verificar el libro integrado, sin truncar texto canónico.
