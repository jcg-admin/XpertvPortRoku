Inc-0014: cualificación dirigida de continuidad
================================================

Assignment XPR-W03-A0001, continuidad 1.0.0. Padre inc-0013,
HEAD 856b4da2; referencia activa coord-0031, HEAD 21c9c841.
Candidato documental no activo. El padre del checkpoint anterior
es 808c483e; el padre Git inmediato es 086ef39d.

BLD-01
------

Nueve pruebas dirigidas por revisión (original y propuesta previa),
con 160 evaluaciones de permisos por ejecución. Los campos candidatos
lot, profile, dest, receipt_sha256, lock_sha256 y tree_sha256 no
componen una barrera efectiva del restaurador en esas dos revisiones.
Se demostró mediante dobles, no instalación. El adaptador candidato
requiere estados reconocidos, campos coherentes y ámbito esperado;
rechaza antes de invocar el doble. No es un esquema adjudicado. La
prueba de duplicados anidados amplía cobertura, no un defecto nuevo.

BLD-02
------

Intercalado determinista durante resolución final de PATH después de
las sondas y sus comprobaciones: ambas revisiones devuelven exportación
para una ruta cuya CLI fue sustituida. La detección posterior a la
sonda en el parche anterior no deshace un efecto sintético registrado.
No se demuestra resistencia a carreras hostiles.

Receptor X02: cuatro RED y seis GREEN para una extensión aislada de
la propuesta anterior. El candidato anterior emitió un recibo positivo
para conteo inconsistente; el nuevo rechaza antes de crear el recibo.
Se detectan también pertenencia inversa incorrecta y duplicada. Los
287 registros auténticos y sus conteos por lote son aceptados. La
extensión estricta rompe un fixture nominal histórico sin count/lots:
una regresión de compatibilidad, preservada y no resuelta. Requiere
adjudicar el contrato y conciliar los consumidores antes de adopción.
El parche previo y la extensión quedan como propuestas no activadas.
La recepción por bytes no acredita estructura interna de contenedores.

BLD-03
------

Se mantienen 250/287 distribuciones con recepción previa acreditada;
37 pendientes, 35 ruedas con coincidencia exacta en uv.lock, ILSpy y
PlantUML. Se localizaron cero nombres relevantes en las dos páginas
mediante enumeración de hijos directos de Library/Roku, no prueba de
ausencia global. Solicitud exacta de adquisición privada, sin otorgar
autorización. Permanecen seis avisos: buffer-alloc 1.2.0,
buffer-alloc-unsafe 1.1.0, buffer-fill 1.0.0, memory-fs 0.4.1,
truncate-utf8-bytes 1.0.2 (WTFPL), require-relative 0.8.7. Se preservan
errno/isarray. Sin adquisición, instalación ni redistribución nueva.

BLD-04
------

13 fuentes pendientes verificadas con su versión y digest, entre 20
registros del manifiesto general. Se corrigió la expectativa inicial
incorrecta de 13 registros totales. Sondas de versión Java y Graphviz;
Python 3.13.5 no acredita ABI 3.12. Sin Sphinx/Furo/PlantUML cualificados.
Controles sintéticos de identidad de fuente, salida faltante, SVG
obsoleto, reproducibilidad y raíz XML. No son productos PlantUML.
Sin cambios de documentación compartida; 0 renders y 0 builds Sphinx.

Estado y restricciones
----------------------

BLD07 vigente comprobada: 12 actividades, 988 registros. Sin nueva
política, autoridad de admisión, instalación normal, activación
compartida, distribución, OTA, builds PE ni N4/N5. Q01-Q03 parciales;
X01 deshabilitada, X02 P0 abierta, X03 y W03-C5-04 abiertas. Se mantienen
4 perfiles Roslyn, 4 MSBuild, 8 builds MSBuild, 4 pares y 682 CIL
históricos; no equivalencia PE. No se repitieron 35 caracterizaciones,
6 RED, 7 GREEN ni 54 regresiones históricas; solo un caso histórico
nominal motivado por la hipótesis de compatibilidad de la extensión.
