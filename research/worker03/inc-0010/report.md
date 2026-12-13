# XPR-W03-BUILD-0021-01 — Ejecución modular inc-0010

Se verificó la instrucción y coord-0021: 1163 archivos, 33 miembros,
32 checksums, 31 entradas, HEAD 8d7b9184ccb448ec190f3d6b4b0e9a32815e2a0b.
Se mantuvo inc-0009 como padre independiente. BLD07 vigente pasó 12/298
con el SHA externo recibido; no se repitió la investigación de 102 objetos.

AP: se migraron entradas legacy sin permitir instalación global automática;
bootstrap propaga argumentos, prepare no activa runtimes y build requiere
activación explícita. Se conservan variables inertes, selector Python
legacy por grupo y vínculos Node/PATH autorizados. Una recuperación prepare
real pasó con adjudicación inválida (no se usó); no se construyó. Dos RED
iniciales de mensajes de migración. Ocho pruebas nuevas satisfactorias;
19 regresiones con adaptación exclusiva del modo ejecutable de dos fixtures.
La corrida original de activación dio 6 PASS y 1 error; se conserva su log.
Sin instalación real ni lock Python 3.13. Se conservan resultados anteriores.
No se resolvió la ruta Library/Roku/toolchain/x02; no se repitió adquisición.
34 tarballs privados presentes por recuento, sin rehash ni transferencia.

BLD04: fachada de delegación a build/historical-zip.sh sin otro constructor
ni política de admisión. Once pruebas, incluidos contratos de delegación
con sustitución de subprocess y fallos de entrada/salida/publicación. No
se reconstruyeron ART-003/004. Se ejecutó el target experimental usando
staging de la receta histórica integrada, con propuesta de autorización de
entradas sólo para el ensayo. 79 blobs, 76 entradas, 1498949 bytes, SHA
`a0077b9afb53f7e1aa6c2114a7521cc97de035bca0779d548c36cfa314611d39`.
Coincide con la autorización de coord-0020, no supone aprobación de la
propuesta de entradas ni cualificación bsc/brs/Package.proj.

BLD03/05: se reutilizan los cuatro proyectos, stage_sdk, build_recipe y
output_contract de W02. F02 se reprodujo para tamaños #~ 0,23,24 y
0xffffffff: cuatro subcasos RED. Se propone comprobar metadatos y límites
de streams/cabecera/MethodDef dentro del verificador único. Siete pruebas
nuevas y diez regresiones. El patch sobre ruta W02 exige su aceptación y
una transición de política específica (se preserva el registro anterior).
Staging de Installer optimized/diagnostic con Channel.zip exacto de
coord-0020 y Bridge sin recurso. No se emitió PE. No se demuestra validez
integral de todas las estructuras CLR malformadas ni se cierra F02.

Tres unidades y dos transiciones independientes, 25 rutas candidatas
(15+5+5). AP: 312 registros; BLD04: 303; PE: 302; combinado: 321, todas
12 actividades. Se preservaron los 40 registros anteriores de
build-engineering y se registraron 23 nuevos contra commits efectivos.
Se verificó rechazo sin transición AP y PE y con huella obsoleta.
Las huellas nuevas son propuestas, no autorizaciones emitidas. Se
reprodujeron 55 pruebas en el clon combinado (26 nuevas, 29 regresiones;
adaptación de permisos del fixture indicada). El primer comando de prueba
combinada alcanzó PASS global antes del límite de ejecución de la llamada;
se completaron sus pruebas, fsck e informe en otra llamada. No se copió
ningún manifiesto experimental. No se ejecutó Sphinx ni MSBuild.

Frontera: Coordinación adjudica AP/BLD04/BLD03-05 y las transiciones;
W02 concilia F02; W01 usa target único. SDK y net48, runtimes y ejecución
funcional siguen pendientes. Q01-Q03 parciales, seis identidades históricas
preservadas, cuatro PE pendientes, X01 deshabilitada, X02 abierta P0,
X03 abierta, W03-C5-04 abierta, sin N4 integral, N5 o promoción canónica.
