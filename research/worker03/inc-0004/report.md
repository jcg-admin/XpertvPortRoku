# XPR-W03-CONT-0011-01 — Incremento 0004

## Q01 — Evidencia nueva

Se recuperaron 34 tarballs npm (601762 bytes) mediante las direcciones SHA-512
exactas de la caché local. El receptor activo verifica 34 y reporta 253
faltantes (exit 2, cobertura incompleta). brs: 20/176; bsc: 22/100; ocho
originales compartidos. No se instaló ni redistribuyó ninguno. Los bytes
quedan en un directorio privado fuera de Git; no hay aprobación de Dirección.
El recibo conserva SHA-256, SHA-512, tamaño, URL fijada, procedencia observada,
licencia declarada y huellas de avisos. La procedencia observada es caché,
no una descarga nueva de la URL. isarray carece de archivo de aviso detectado;
requiere revisión. No se afirma que la copia local sea accesible en otro chat.
El kit activo y su inventario se preservan; no se repiten intentos de red.

Se contrastaron los 212 paquetes nativos históricos con dpkg-query: 178 con
misma versión, 34 diferentes, ninguno ausente en esa lista. Se observaron
identidades SHA-256 de ejecutables instalados, cabeceras ELF y bibliotecas
resueltas de los ejecutables presentes. ldd no reportó bibliotecas faltantes
en los ejecutables ELF observados. Esto no acredita el ABI del SDK ausente,
ni dependencias dinámicas no reflejadas por ldd, ni equivalencia de las
versiones instaladas con los originales históricos. Python 3.12.14,
uv 0.13.9, Node 24.22.3, npm 11.19.1, dotnet 8.0.428, brs y bsc permanecen
sin cualificar; strace no está localizado. No se fabricó aprobación.

Los grupos analysis (4), diagnostics (2), docs (29) coinciden con el cierre
transitivo del uv.lock, versiones, URL, tamaño y SHA-256. Los tags de nombre
son compatibles con el objetivo declarado CPython 3.12 Linux x86_64 glibc
2.41; no son tags efectivos de un intérprete 3.12 ni metadatos WHEEL leídos.
El auditor usa packaging 25.0 disponible, sólo para metadatos. El control
histórico check_tags de inc-0003 carga packaging desde su rueda universal,
que pertenece a docs. Para no condicionar analysis/diagnostics a docs,
Coordinación debe adjudicar esa rueda verificadora como insumo auxiliar
independiente (o un packaging anfitrión autorizado); no se cambia el lote.

Se presenta un parche candidato contra la preimagen exacta de
build/toolchain/offline_provision.py de xpr-integrated-0009, sin editar esa
ruta en el árbol activo ni en el padre local. Incorpora uv sync --locked
--offline --only-group por lote, un proyecto de autoridades copiadas sin
alteración, caché propia y ambiente aislado; elimina las variables de otro
venv. Nueve contratos nuevos: seis de metadatos reales con mutaciones
negativas y tres de integración candidata con subprocess sustituido. RED por
función/módulo aún ausente, GREEN de los contratos; no equivale a ejecución
real de uv 0.13.9 ni instalación. Debe verificarse con ruedas originales,
WHEEL, tags efectivos, importaciones y consumidor real. No sustituye el
control agregado final ni modifica uv.lock.

## Q02

Se preservan las seis identidades ZIP reproducidas en inc-0001. Se registran
las cuatro identidades PE pendientes, opciones de compilación, referencias,
comando histórico y bloqueos. No se ejecutó una nueva construcción: SDK,
net48 y bsc cualificado faltan. Bridge e Installer requieren el mismo SDK;
Installer además depende del recurso ZIP histórico. No se ejecutaron EXE.

## Q03

Se conciliaron las fuentes activas de callback y CurPos con las huellas
originales, se verificó el cuerpo de lease L01–L07 y se regeneraron únicamente
los dos productos C# existentes para comparar preimagen y postimagen con la
revisión actual. Las cuatro huellas de fuente y arnés C# coinciden. No se
repitió la regeneración de CurPos acreditada por Coordinación ni las pruebas
de custodia, gobernanza o modelos anteriores. Las nueve observaciones de
callback (cuatro RED candidatos), trece CurPos, siete lease y ambos arneses
C# siguen sin ejecución de runtime. No se contabilizó un exit 77 como PASS.

## Continuidad

Padre local inc-0003 51dfc34e0a3a370b62a1b6d28908656c6971ab24.
Referencia integrada xpr-integrated-0009 recuperada sin modificarla.
Todos los cambios nuevos se limitan a research/worker03/inc-0004/.
No se incluye ningún original de terceros en el bundle. X01, X02 P0 y X03
abiertas; W03-C5-04 parcial. Sin N5 integral, publicación Git remota, OTA,
validación nativa ni promoción canónica. La recuperación de los originales
privados debe conciliarse con Dirección antes de transferirlos o usarlos.
