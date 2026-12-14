Recuperación de las investigaciones anteriores
================================================

XPR-EXEC-03 · recovery-inventory. El inventario se limita a los 47
commits alcanzables desde 497e95b4f834b026110015219031afe35a325976.
En el único árbol de trabajo registrado se comprobó que el commit
local b8451e9ab3b62111b64c7273ae7943d42a4fefa9 de XPR-INIT-01 y el
publicado 60dde2aeaad7579c85d13ed84d5016ab170926f2 tienen el mismo
árbol 619291db129913cf4c157238ff68e34542f6b96f. Los cinco informes
Markdown se pueden recuperar desde el segundo incluso si falta el
primero. Las autoridades actuales permanecen en doc/channel.

Recuperación desde un clon con historial completo
-------------------------------------------------

Desde la raíz ejecutar::

   python3 -B .agents/tools/recovery.py --check
   git cat-file blob "$blob" > "$destino"
   sha256sum "$destino"

Seleccionar la columna blob de research/runs/exec03/recovery.tsv y un
destino nuevo fuera del árbol. Comparar con sha256 de la misma fila.
El par ruta y objeto identifica la versión. primera_revision localiza
su primera aparición en orden topológico inverso de git rev-list.
La revisión conserva la ruta aunque el archivo haya desaparecido.
Los nombres de actividad son asignaciones retrospectivas por función
y nombre de archivo. No atribuyen autoría ni suponen validación funcional.

Se recuperaron 527 pares. De las 232 rutas finales, 166 estaban
integradas y 66 se conservaron como evidencia. Los otros 295 pares
son versiones sustituidas o rutas retiradas, disponibles en Git.
En la primera aparición de cada uno de 21 registros diferentes de
research/checksums.sha256 y research/evidence/baseline.sha256 se
verificaron 2296 entradas. Cubren 320 pares distintos. Los 207
restantes se identificaron a partir de Git. La huella calculada
ahora no se atribuye a un registro histórico.

Localizadores por área
-----------------------

Las rutas de evidencia siguientes son relativas a research/runs/.
Cada grupo puede filtrarse por la primera columna del inventario.

.. csv-table::
   :header: Investigación, Evidencia, Autoridad

   BS1104, before.log y current/static.log, :doc:`/project-management/succession/baseline`
   Procedencia, provenance.json, :doc:`/engineering/provenance`
   PE y CLR, managed.json, :doc:`/engineering/managed-inventory`
   CIL, exec02/matrix.json, :doc:`/engineering/assembly-detail`
   HLS, restart.log y hls_green.log, :doc:`/engineering/reach`
   Audio, languages.log, :doc:`/requirements/audio-selection`
   Conexiones, loopback.log y transports.tsv, :doc:`/architecture/transports`
   Recursos, exec02/descriptors.log, :doc:`/quality/experiments/lab`
   Compilación, crossbuild.log, :doc:`/engineering/toolchain`
   Laboratorio, exec02/lab.log, :doc:`/quality/experiments/lab`
   Candidatos, exec02/reproducibility.json, :doc:`/engineering/build`

Material generado y temporal
------------------------------

En el entorno de origen se ejecutó también la comprobación opcional::

   python3 -B .agents/tools/recovery.py --check --candidates

Se verificaron las listas de huellas de ambos perfiles 977f4da en
dist/experimental contra los blobs publicados y las ocho entradas
de cada lista. Las identidades y tamaños permanecen en build/manifests.
En un clon sin dist usar :doc:`/engineering/build` para reconstruir y comprobar cada
perfil. Es una ejecución nueva. No se requiere recuperar las réplicas
del mismo perfil ni las cachés locales de npm, pip y .NET.

En una muestra dirigida de temporales, xpr-audio-after.log (1582 bytes)
coincidió con audio.log y xpr-repeat.json (403914 bytes) con provenance.json.
Se preservan por sus equivalentes versionados. xpr-hls-red.log (10901
bytes, SHA-256 b28f50ddd6022ea2aeecb09ba46e8ed1b145a4bd9bf05f3796c48edd5c5d5562)
carece de coincidencia en el inventario. Queda UNVERIFIABLE en cuanto
a procedencia y recuperación remota. Tampoco se garantiza reconstruir
conversaciones de agentes o borradores ausentes de Git. Se recuperaron
sus entregables publicados. No se exportaron archivos temporales,
binarios ni autorizaciones de redistribución.
