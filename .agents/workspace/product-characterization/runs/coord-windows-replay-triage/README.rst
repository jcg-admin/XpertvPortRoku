Diagnóstico dirigido del replay Windows
======================================

Dirección reportó una repetición incompleta de 7b58ca63. La evidencia
original por suite no estaba disponible; este expediente no adjudica
los 182 PASS reportados ni convierte en fallas los 180 casos que no
emitieron aserciones.

Las cuatro suites ausentes necesitan que brs registre el XML VideoPlayer
y cargue las pruebas desde un árbol SceneGraph preparado. El probe usa
fast-glob 3.3.3, dependencia de brs 0.45.0. En el modelo local, el patrón
con separadores Win32 no encuentra el XML; con separadores de glob POSIX sí.
El modelo no ejecuta el registro de nodos en Windows ni confirma la causa
histórica. No modifica npm, las pruebas históricas ni el reproductor.

Se reprodujo además un impedimento distinto en Linux: un shell CRLF
sin adaptar no entra a ninguna suite y falla en pipefail. Al normalizar
sólo los guiones de shell de una copia de ejecución, el mismo árbol
CRLF pasó 362/362 con Node, brs y BSC fijados en Linux. Por tanto,
el fallo inicial de Bash no explica una corrida que sí emitió 182
aserciones.

Bridge: la detección de codificador se caracteriza con proceso doble;
antes y después emitieron las mismas dos aserciones y trazas. No se
ejecutó FFmpeg ni se cualificó net48 de forma nativa. Los otros registros
son comprobaciones separadas de HLS, catálogo, subtítulos y diagnóstico
del verificador. Roku físico y Windows nativo: no ejecutados aquí.
