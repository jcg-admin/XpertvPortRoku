BLD01/BLD04: reconstrucción de empaquetado Roku
==============================================

XPR-W01-BUILD-0014-01; padre local inc-0008, referencia independiente
xpr-integrated-0012. Se conservan R01--R05 y las autoridades compartidas.

Reconstrucción histórica asistida
----------------------------------

Los dos ZIP históricos tienen 72 archivos cada uno, CRC válido, el
mismo orden de entradas y diez diferencias de contenido. El recorrido
completo de los 62 commits alcanzables desde xpr-base-0001 compara los
blobs de las rutas del canal con el contenido de cada original.

* ART-003 (v3, build 47): 72/72 en 69e04d3ae9c519274817bb598262a2339b47e17e.
* ART-004 (Manguangua, build 49): 72/72 en 60dde2aeaad7579c85d13ed84d5016ab170926f2,
  8656d3bb872afe61fb414027eef11d229d849767 y 6bcb550c620cc910304aa209c87cd60b73e7f802.

Se obtuvieron dos reproducciones independientes de cada ZIP leyendo
los bytes de los blobs históricos (no los datos descomprimidos como
entrada del empaquetador), copiando el orden, fechas y demás metadatos
ZipInfo del original, y usando DEFLATE nivel 6. Las cuatro salidas
coinciden byte a byte con sus respectivos originales. Los originales
son entradas obligatorias de metadatos para este experimento; la prueba
no identifica el sistema, versión de Python/zlib ni invocación histórica
exactos. No se afirma reconstrucción histórica a partir de fuentes solas.
La exploración de niveles 0--9 reproduce los flujos comprimidos de las
144 entradas con nivel 6; otros niveles coinciden para algunas entradas.

Empaquetado experimental independiente
---------------------------------------

Se reutilizó la función stage exacta de build/candidates.py mediante
su AST (sin cargar el inspector PE dnfile ausente), y las funciones
build/members de research/packages.py. Se verificó la igualdad de
identidad de estos módulos, research/verify.py y build/profile.json
entre las dos revisiones. Se ejecutaron dos empaquetados en directorios
temporales separados por revisión, con etiquetas experimentales 2.0.50,
76 archivos, 3 exclusiones (installer), CRC, contenido, 15 componentes
XML, 43 rutas, 4 referencias de manifest, mapa de códecs y MP3 decodificado.
El ZIP de cada revisión es repetible; entre revisiones sólo cambia el
manifest que contiene el identificador Git. El alias v3 y el alias M
son copias de Channel.zip candidato, no reconstrucciones históricas.

Comparación de cada candidato con v3: 54 iguales, 18 modificados,
4 agregados y ninguno eliminado. Con M: 57 iguales, 15 modificados,
4 agregados y ninguno eliminado. No se ejecutaron bsc, brs, compilación
PE, Sphinx ni SceneGraph. Esta actividad no acredita N3/N4 integral del
build existente; el perfil de empaquetado aislado es evidencia acotada.

Contrato de recepción
----------------------

Se ejecutó TDD sobre un verificador nuevo de ZIP en el prefijo de W01.
El RED de siete pruebas (nueve aserciones fallidas, incluidas subpruebas)
comprueba que sólo validar CRC admite ausencia, inclusión inesperada,
cambio de bytes, duplicados y rutas inseguras. GREEN: siete pruebas
satisfactorias. El verificador no modifica el empaquetador existente.
El recurso lógico XuperTV-v3-fixed.zip del Installer debe recibir el
Channel.zip exacto de su perfil candidato. Búsqueda de bytes: el ZIP
Manguangua original aparece una vez en el EXE histórico a offset 13284;
el ZIP v3 no aparece completo. Esta búsqueda no valida la tabla CLR;
W02 debe comprobar nombre, versión y recurso mediante su inspector PE.

Dependencias y límites
----------------------

MSBuild podría orquestar una tarea explícita de empaquetado y la
compilación dependiente del Installer; el empaquetador puede operar sin
SDK .NET. Roslyn corresponde a C#, no sustituye bsc o brs. NuGet puede
resolver dependencias .NET, no los locks npm. MSBuildLocator sólo aporta
localización/registro del motor para hospedadores; MSBuildWorkspace
requiere proyectos y design-time build. No son prerrequisitos de este
empaquetado. Source Link y GitVersioning son candidatos para trazabilidad
de perfiles futuros, no prueba de uso histórico; no introducir PDB ni
versiones generadas a este perfil. No se justifica bootstrap MicroBuild
para generar ZIP. Cinco referencias de Dirección verificadas por hash;
los tres nupkg pasan CRC, dos TAR contienen fuentes. Sin firma ni
licencias adjudicadas, no se instalaron ni ejecutaron. No equivalen a
los originales de X02. X02/X03 y la cualificación funcional siguen abiertas.

Evidencias: package-results.json, package_characterize.py, red.log,
green.log, build-reference-verification.json e intake.json. Siguiente
paso: W03 integrar un target independiente de ZIP con preimagen y TDD;
W02 verificar la identidad del recurso candidato y la compilación;
W01 ejecutar bsc/brs y pruebas dirigidas cuando estén disponibles.
