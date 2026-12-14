Cualificación acumulada de interpretación y compatibilidad
=========================================================

XPR-W03-A0001. Control XPR-COORD-RECEIPT-W03-0015. Instrucción
XPR-COORD-W03-QUALIFICATION-0001 1.0.0. Padre inc-0015.

BLD-02
------

Se migraron únicamente los datos de tres fixtures históricos (count y lots).
Las once regresiones identificadas por Coordinación quedaron conciliadas.
Se compararon por AST los métodos test_* originales y candidatos sin cambios.
La primera suite registró 12 fallas y cuatro errores: cinco fallas adicionales
procedían de research/ ausente y NODE_PATH heredado. Después de completar el
laboratorio y quitar variables Node exclusivamente del proceso de ensayo, la
suite histórica dio 54/54. Se preservan todos los logs, sin alterar oráculos.
Nuevo contrato JSON: 15 métodos, RED seis fallas y ocho errores (incluye
subpruebas); GREEN 15/15. Se rechaza duplicidad en cualquier objeto,
constantes no JSON, raíces y tipos incompatibles, antes de verificar o emitir
recibo. Se conservan 6/6 pertenencia y 3/3 identidad acumuladas. El fixture
legacy mínimo carecía de hashes: se agregó identidad sintética explícita,
7/7. Cuatro pruebas nuevas de procedencia de migración pasan; se preservan
bytes original, derivado y fuente ficticia, y sus huellas. No hay fallback.
Los consumidores offline_provision aún leen JSON directamente y separan
lectura de hash; se registra como frontera pendiente, no como cierre.
La propuesta no acredita protección general TOCTOU ni autoridad de admisión.

BLD-01
------

Cuatro pruebas nuevas de vinculación explícita de operación. El modelo
previo no evalúa el campo operation; el candidato lo vincula antes del
modelo de permisos, preserva rechazo de decisión pendiente y destino
alterado. Ensayo hipotético, no evidencia de concesión real ni modificación
de política; la vinculación por operación requiere adjudicación.

BLD-03 y BLD-04
---------------

Inspección de Library recursiva dirigida a extensiones de originales y
archivos comprimidos, incluyendo custodia privada, projects y references.
La enumeración general sin filtros excedió el límite de llamadas; las
búsquedas dirigidas concluyeron. No se revisó el contenido de todos los
archivos comprimidos. El kit X02 contiene cuatro archivos de procedimiento,
no originales. Inspección local por nombre/tamaño y SHA-256: 460245 nombres,
60 candidatos, cero coincidencias. No prueba ausencia universal. 250/287
recepciones históricas; 37 originales y seis avisos pendientes. Se propone
prioridad P0 de las 29 ruedas docs y el JAR PlantUML con identidades exactas,
procedimiento de custodia, revisión de licencias y cualificación privada.
No se instalaron herramientas ni se generaron SVG o builds Sphinx.

Se mantienen Q01--Q03 parciales, X01 deshabilitada, X02 abierta P0, X03 y
W03-C5-04 abiertas. Sin activación, modificación de autoridad común, N4
integral, N5, redistribución, OTA o promoción canónica.
