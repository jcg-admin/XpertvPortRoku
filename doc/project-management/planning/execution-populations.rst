Poblaciones observadas y criterio de selección
==============================================

Los indicadores vigentes derivan de
``quality/execution-populations.json`` y sus bitácoras Git congeladas.
La corrida Desktop de 78 casos y la corrida Roku de 362 aserciones
son referencias vigentes independientes. La reproducción cruzada de
99 aserciones reutiliza oráculos con bytes Desktop. Su productor reejecuta 79 casos. Ambas poblaciones quedan completas
en Test Cases, marcadas como no aditivas. El histórico 70 PASS/1 FAIL
Desktop y 352 PASS Roku conserva su perfil y no alimenta el total
vigente. Compilar net48 no es ejecutar y no se mezcla con .NET 8.

Cada caso se identifica por campaña, suite y línea de su evidencia
original. La población ordenada, los veredictos y el control de
ejecución se contrastan contra los bytes de Git. Para una nueva
referencia vigente adjudicar explícitamente el reemplazo; no acumularlo
con repeticiones de la misma frontera. Los vínculos individuales
requieren un oráculo literal y un localizador documental. Las aristas
APPLIES_TO identifican obligación, PBI o tarea; VERIFIES se limita al
requisito y al subcriterio comprobado. Ninguna de estas relaciones
concede aceptación ni cualificación física.

DOC-POSTIMAGE tiene un control de linaje específico comprobable. La
regla global que compara HEAD con la postimagen congelada pertenece
a otro control y permanece sin cambios. Los perfiles contractuales
se identifican en el recibo local, no como admisión de BLD07 ni cierre
de X02.
