R04: contradicciones visibles de Content-Range
================================================

Base exacta: 172e43896b889b5833700216458be55353272f9f.
Autoridades: REC-04 de doc/requirements/functional-requirements.rst
y la delimitación de R04-03 en doc/architecture/duration.rst. Adjudicación
propuesta para la lógica local de muestras, no del PBI ni del runtime.

Falla y corrección
------------------

La correcta pareja de origen y tamaño no prueba por sí sola un total
unívoco. Cuando el mapa expone dos claves Content-Range con distinta
capitalización, la base admitía el primer valor correcto sin examinar el
segundo. Dos valores individualmente válidos con totales 90000 y 90001
producían efectos distintos al intercambiar los valores entre claves. Un
segundo encabezado visible malformado también se ignoraba si llegaba después
del válido. El parche valida cada rango visible, exige total único y no
lee el cuerpo hasta completar la validación. Los duplicados equivalentes
se admiten según la misma gramática existente; no se cambia la política ETag.

Evidencia y frontera
--------------------

Los JSON y logs contienen los casos y el comando se reproduce con
characterize_range_headers.py, pasando: fuente del Task, arnés H01--H13
congelado de playback-contracts-inc-0015/refactor/headers/vod-headers.brs,
directorio de salida, ruta al intérprete brs 0.45.0 y, para RED, las tres
etiquetas fallidas esperadas. Se ejecutó bajo Node 22.16.0/npm 10.9.2.
El preparador toma las dos rutinas de la fuente suministrada y cambia
únicamente cinco expresiones que simulan espera, clase de evento,
estadística, carga de bytes y éxito de lectura; no transforma la decisión.
Se usaron arrays de ceros, ningún medio, red ni dispositivo.

RED 17 PASS / 3 FAIL. GREEN 20 PASS / 0 FAIL. H01--H13 exponen los mismos
campos en ambas fases. Las 28 observaciones de duration.py coinciden byte
por byte con research/runs/exec05/duration.txt. Un valor ya colapsado en
el mapa no puede revelar otra cabecera. No se infiere representación
nativa, continuidad temporal, identidad fuerte ni cierre de temporales.
