# XPR-WORKER-03 — Ejecución BUILD-0025-01

## Continuidad

Referencia integrada xpr-integrated-0023, coord-0025, HEAD
0223bb885b12078b1bc9ca9277374be141f4a7d0. Se verificaron 1326 archivos,
40 miembros, 39 checksums y 38 entradas, y la genealogía inc-0010.
XPR-W03-A0001 y Q01–Q03 permanecen vigentes. No se repitieron BLD04 ni
las pruebas PE/CLR conciliadas. No se aplicaron transiciones anteriores.

## Q01 — AP01–AP05

La restauración privada autorizada utiliza los dos expedientes de
coord-0024: 214 miembros nuevos y 34 anteriores, 248 tarballs únicos
con SHA-512 y SHA-256 correctos contra el recibo fijado. No se adquirió
ningún original adicional. El nombre all-originals no implica que
contenga por sí solo toda la población.

El primer intento real del núcleo candidato falló: npm 10.9.2 detectó
la doble carga de /dev/null como configuración global y de usuario.
Se conserva el fallo. Se corrigió mediante dos archivos vacíos privados
distintos, limpiando configuraciones heredadas de npm y Node. El perfil
operativo reutiliza seed-verified-cache.cjs de coord-0024 con su huella
exacta. private_node_restore.py recibe exclusivamente el recibo y perfil
adjudicados por BUILD-0025-01; no fabrica aprobaciones de instalación o
activación. La entrada normal continúa exigiendo adjudicación externa.
El digest incorrecto se rechazó antes de crear destino.

La restauración real utilizó Node 22.16.0 y npm 10.9.2, npm ci offline,
engine-strict, ignore-scripts, no-audit y no-fund. brs 0.45.0: 176
originales y 187 instancias. bsc 0.73.9: 100 originales y 103 instancias;
fsevents excluido por plataforma. Los locks no cambiaron. El candidato
fija el árbol instalado además del CLI; la activación rechaza cambios
de dependencias antes de ejecutar. Las propuestas de admisión contienen
los hashes y el snapshot de host y siguen pendientes de Dirección.
Las bibliotecas ELF observadas no tienen dependencias faltantes; no es
una aprobación de ABI integral, procedencia del host o seguridad.

Licencias: de ocho casos sin aviso nominal, errno e isarray incluyen
copyright y texto MIT en README; memory-fs tiene copyright y enlace a
MIT; los otros cinco tienen declaraciones y referencias de repositorio
pero no texto exacto de la versión. Se intentó consultar fuentes
etiquetadas y metadatos de versiones, sin poder verificar los bytes.
Las referencias se conservan sin inventar textos ni aprobar licencias.
No hubo auditoría de vulnerabilidades en línea. Se observaron avisos de
obsolescencia de npm. Los originales y node_modules quedan fuera de Git;
los originales ya están en Library. Cada Worker debe reconstruir sus
instalaciones privadas con identidades verificadas.

## Q03 — consumidores existentes

BrighterScript validó el canal activo sin diagnósticos, exit 0, sin
crear paquete, copiar a staging o desplegar. El arnés W01 inc-0004 de
nueve callbacks reproduce cuatro RED discriminantes: wrong-request,
wrong-epoch, wrong-version y missing-sid, exit 1 según su clasificador.
Las identidades de Player y BridgeTask coinciden con la revisión activa.
CurPos: 13 programas exactos de W01, seis observaciones de JSON anidado
sin escape y siete diagnósticos de tipo Float/Double frente a Integer.
brs devuelve exit 0 incluso con diagnósticos; no son 13 PASS. El primer
intento desde el repo generó avisos de XML y rutas; se conservó y se
repitió desde un cwd vacío sin modificar programas. La caracterización
separada del JSON no sustituye el contrato original. No se acredita
coerción nativa de Roku, SceneGraph, L01–L07 ni autorización X01.

## Q02 — PE y otros lotes

No se localizaron SDK .NET 8.0.428 ni net48 1.0.3 binarios en las dos
páginas de Library/Roku ni en las rutas locales inspeccionadas. No se
repitió adquisición fallida con condiciones idénticas. No se emitieron
PE ni se invocó MSBuild/Roslyn. Se preservan seis identidades históricas
y cuatro pendientes. BLD04 y fachada v2 aceptadas, F02 PE32 no se
reabre. No se repitieron construcciones ZIP. Python 3.13 sigue sin lock
operativo; no se repitieron intentos de resolución bloqueados.

## BLD07 y candidato independiente

El verificador activo acredita 12 actividades/416 registros con la
huella externa 893e9900eb6a31222943a561b818c41a4432a13be7bf84b2f46ee38e9bdbfc6a.
El patch AP de 18 rutas concilia doc/channel/toolchain.rst con coord-0023
 y coord-0024. Se preservaron 129 entradas de política, se cambiaron
sólo dos identidades activas existentes (node-tools y toolchain) y se
añadió una autorización específica de evolución para la versión de
toolchain registrada en coord-0024. Los registros históricos y revisiones
de recuperación son iguales. Sin transición el verificador rechaza
node-tools.sh; con digest anterior rechaza la política. La propuesta
52a58306f54fd6fc29b5ac6f3318a75c2b6ec0f60eb006c6723c2289db6b29b0
es sólo de prueba, no autorización de Coordinación. Se registraron 16
productos contra commits experimentales efectivos; 12/432 registros.
En otro clon se aplicaron ambos patches y se reprodujeron 71 pruebas:
52 toolchain (33 custodia, 8 legacy, 11 nuevos), 12 perfiles y 7 de
activación con permisos y árbol de fixture adaptados. No se cambiaron
las fuentes históricas. El workspace volvió a acreditar 12/432.
No se ejecutó Sphinx por ausencia de herramienta. Se entrega patch
independiente, transición y registrar productos contra commits efectivos.

## Frontera

No se autoautorizaron digests, ni se activaron rutas compartidas. El
instalador normal completo queda pendiente de adjudicación; el núcleo
de instalación real fue probado bajo la autorización privada limitada.
W03-C5-04 abierta; X01 deshabilitada, X02 P0 para componentes pendientes,
X03 abierta. Sin PE, originales ejecutados, OTA, dispositivo, Git remoto,
N4 integral, N5 ni promoción canónica.
