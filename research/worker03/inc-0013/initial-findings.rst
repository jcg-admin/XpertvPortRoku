Caracterización inicial de continuidad
=====================================

Revisión de referencia: ``21c9c8415432e9fa060618cd4348eec351a61644``.
Los 29 contratos iniciales de A02–A07 fueron ejecutados con fixtures
sintéticos y autoridades históricas de sólo lectura. Un resultado exitoso
significa que el oráculo de caracterización se cumplió, no que todos los
comportamientos observados sean admisibles.

* A02: el cargador acepta claves JSON duplicadas; la última prevalece.
  El núcleo de aprovisionamiento, con sus gates sustituidos, no comprueba
  explícitamente un permiso separado de instalación ni un destino ligado.
  No demuestra elusión de un digest externo auténtico.
* A03: se detectó modificación durante la lectura del descriptor. El staging
  privado conserva bytes ante sustitución posterior del original. Un nombre
  verificado no permanece fijado después del retorno. El comparador registra
  permisos nuevos sin afirmar inmutabilidad. El doble de subprocess observó
  bytes de CLI distintos tras una sustitución determinista entre el hash del
  árbol y la sonda de versión; no se ejecutaron los bytes sustituidos.
* A04: se conciliaron 248 registros; seis avisos exactos siguen pendientes.
* A05: los recibos históricos distinguen 250 identidades verificadas y 37
  pendientes. No se releyeron los binarios ni se adquirieron originales.
* A06: el receptor real admite archivos adicionales no seleccionados y
  colapsa entradas de inventario duplicadas si la población única coincide.
  No se interpreta el reporte de bytes como aprobación de licencia.
* A07: se detectaron omisión, alteración y adición en manifiesto sintético.

Frontera: estos resultados no modifican la implementación compartida ni
habilitan instalación normal, activación o ejecución de originales. Los
contratos candidatos de admisión requieren adjudicación del esquema y una
fuente independiente de autoridad.
