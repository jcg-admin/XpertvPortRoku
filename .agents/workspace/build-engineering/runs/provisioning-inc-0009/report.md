# XPR-WORKER-03 — Inc-0009

XPR-W03-BUILD-0018-01 v1.0.0. Assignment XPR-W03-A0001, Q01-Q03.
Padre local f94d12fa8e9f14a1738ba7db1169cfbf1cab5d75, referencia
integrada 037c2e137543e379d26672486f69796af0e73fbb. Recuperación
1014 archivos, 30 miembros, 29 checksums y 28 entradas. No se
repitieron las entregas anteriores ni se cambió el árbol integrado.

## BLD07 (P0)
RED inicial: size de build/node-tools.sh. La inspección posterior
reveló que desktop-build-resource tiene diez campos obligatorios
faltantes y no tiene Frontera. Migración aditiva propuesta, conserva
sus siete registros. Política finita de nueve registros: ocho
identificados por Coordinación más README Desktop. Dos revisiones
históricas efectivas explícitas; seis restantes recuperadas por su
revisión declarada, más README. Compara registro íntegro, objeto,
genealogía, tamaño y SHA-256; exige hash de política independiente y
verifica la identidad activa contra HEAD y política. Para los legados
no evolucionados no se inventa un commit: sus revisiones pueden ser
contexto, no blob; se conserva el control activo y el registro íntegro
contra coord-0018. Los nuevos registros en actividades existentes
requieren recuperación exacta desde revision:path. Se preservan
manifiestos históricos. Los registros nuevos se agregan al manifiesto
vigente después del commit y no se copia el experimental. Pruebas
28/28, 12 actividades/211 registros (4 altas de registro, 21 previos
de build-engineering). Primera prueba con 5 registros y 212 total
se sustituyó experimentalmente por registro de identidad de política
en el hallazgo, para no congelar una política mutable.

## BLD04
Se elimina el constructor histórico paralelo de la propuesta W03;
se llama a historical_builder.py de W01 con perfiles fijados, verifica
hash de perfil y revisión, fija las identidades de constructor/helper,
staging privado y acepta tamaño/hash/CRC antes de publicar sin
sobrescritura. 12/12 pruebas; control retrospectivo con implementación
anterior: 5 errores de 6 contratos. Dos construcciones nuevas por
cambio de mecanismo, ART-003 y ART-004 (una por perfil), hashes exactos.
El primer intento de CLI con `..` se rechazó; destinos absolutos OK.
No se ejecutaron los originales ni se leyeron los ZIP originales para
construir. Channel.zip experimental conserva packages.build.

## AP01-AP05
Siete postimágenes previas verificadas y separadas. 19/19 pruebas
con PYTHONPATH y XPR_TEST_ROOT correctos; dos intentos iniciales
fallaron por configuración del arnés. No se cambiaron locks históricos.
Python 3.13: uv lock --offline sobre candidato privado común falla por
cache dncil; por grupo independiente falla por dncil, m3u8 y furo.
No se obtuvo lock operativo; no instalación. 34 tarballs privados
presentes por recuento de rutas, no rehash ni recepción por Coordinación.
Preservar ocho lotes y 287 originales. Sin nuevos intentos de red.

## BLD03/BLD05
Se abandona Common.props/proyectos paralelos no activados. Reutiliza
los cuatro proyectos, stage_sdk.py y lector CLR W02. Valida cuatro
proyectos exactos; Bridge sin Channel.zip; Installer exige recurso
adjudicado por revisión, perfil, tamaño/hash. Staging real del
Channel.zip experimental adjudicado, 1498949 bytes, hash
42d0f79e4d4ad91bd4c6ed0b50539da3a4536f60b510e7d8c9760caad947649a.
Se agregó admisión flags=1, ausencia de recursos en Bridge y CLI
--emitted. Evidencia retrospectiva: check_output W02 admite flags=2.
9/9 pruebas, metadatos de originales y negativos, no ejecución.
No SDK ni MSBuild; cuatro PE pendientes, seis identidades previas
preservadas. No compilación ni N4 integral.

## Combinación
Cuatro unidades disjuntas (28 rutas), más transición explícita de la
identidad activa de node-tools.sh en política BLD07 cuando se admite AP.
28+12+19+9=68 contratos satisfactorios en combinación, 12 actividades
223 registros, 16 añadidos al manifiesto vigente tras commits efectivos.
Patch de transición requiere aprobación independiente. No se incorpora
ningún manifiesto experimental. RST y hallazgos incluidos, Sphinx no
localizado; páginas adicionales independientes con índice pendiente.
Sin instalación ni ejecución funcional de brs, bsc, C# o MSBuild;
X01 deshabilitada, X02 P0 y X03 abierta; W03-C5-04 abierta. No N5,
no promoción canónica. No publicación remota ni OTA.
