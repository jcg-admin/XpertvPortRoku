# XPR-WORKER-02 — Entrega excepcional inc-0016

Assignment: XPR-W02-A0001. Control: XPR-COORD-RECOVERY-W02-0001.
Instrucción vigente: 1.0.0. Padre auténtico: worker-02-inc-0014.
Antecedente indisponible: worker-02-inc-0015; no se recuperó ni se recreó.
Modalidad: exceptional_reexecution; candidato local, no integrado.

- HEAD: `bccf2044cef07fcebc29431da9dc35aee26bdb89`.
- Git Tree: `777a1cc42e026a2b3c11baee72b0bd6e30cc088e`.
- Padre: `33648adc33f5792723d5ea441dcd17d1c825e78a`.
- Rama: `worker-02-reexecution-from-inc-0014`.
- 77 commits, 830 archivos, 51 cambios (50 nuevos, uno modificado).
- 51 postimágenes, una preimagen, 49 checksums y fsck estricto acreditados.

## Resultados efectivos

DSK-01: RED 4 fallas de 8; GREEN 8/8; REFACTOR 8/8; 15/15
regresiones seleccionadas. Installer revalida autoridad tras escritura,
antes de publicación, y registra el localizador ante fallo de retiro del
provisional. No se demuestra atomicidad ante proveedor concurrente ni
handles abiertos Windows. No se establece una raíz de confianza.

DSK-02: 12 fixtures con oráculo zlib independiente; cinco discrepancias
del lector original. Alternativas de lectura 1/7/8192 bytes coinciden
11/8/7 de 12; lectura de un byte acepta truncamiento. No se incorpora
alternativa al producto. Dos arneses compilan net48/C# 5, no se ejecutan
net48. Permanece abierta.

DSK-03: contrato nuevo de respuesta retenida, dos sucesores y stops
obsoletos 409 satisfactorio. SID, PID, directorio y época del tercer
propietario preservados; retiro de productores verificado. HTTP 200
retiene SID antiguo; no se adjudica la semántica del wire ni se cambia X01.

DSK-04: 4 perfiles declarativos y 12 controles negativos acreditados;
5 fuentes de arneses STA identificadas; matriz N01–N08 conciliada sin
atribuir ejecución nativa. Sin construcción de distribución ni recurso
Channel.zip nuevo. No se reclasifican 27 prioridades, 130 L5, 34 L6.

## Admisión y custodia

Referencia activa: coord-0031 / xpr-integrated-0029, HEAD
`21c9c8415432e9fa060618cd4348eec351a61644`. Se recuperó y verificó su árbol
independiente de 1926 archivos. BLD07 activo 12 actividades / 988 registros
PASS. Política y verificador auténticos. Evaluación de 51 rutas nuevas o
modificadas: 29 admitidas por filtro de ruta, 22 retenidas (7 C# de prueba
/preimagen y 15 ZIP sintéticos). La admisión de ruta no equivale a
integración. No se publica delta con contenido retenido ni se cambia
BLD07. Solicitar adjudicación específica de identidades y transiciones.

Bundle de custodia persistente, separado del árbol institucional `/Roku`:
`/XPR-Private-Custody/worker-02/inc-0016/xpr-worker-02-inc-0016-private-recovery.bundle`.
6,347,575 bytes; SHA-256
`9c146bce478900375f0c57070e8a80cfdbf06b2ebced271614339bfc70dc214e`.
Recuperado desde Library, comparado byte a byte y clonado independientemente;
HEAD, árbol, 51 postimágenes, una preimagen, 49 checksums y fsck coinciden.
No se efectuaron acciones de compartir. La API no enumera ACL efectivas
completas; no se certifica exclusividad de acceso. La custodia preserva los
bytes y no constituye aprobación ni publicación institucional del bundle.

## Pendientes y decisiones requeridas

1. Adjudicar extensión explícita de continuidad no consecutiva inc-0014
   -> inc-0016; mantener la genealogía inc-0015 separada si aparece.
2. Revisar los 22 caminos retenidos y disponer admisión exacta sin activar
   una política candidata. Confirmar régimen de acceso a custodia.
3. DSK-02: investigar final lógico DEFLATE con oráculo completo y compatible
   con net48, preservar límites y comparar con las 12 nuevas pruebas.
4. DSK-03: adjudicar semántica de respuesta legacy y correlación antes
   de cualquier cambio de protocolo.
5. DSK-04: autorización por revisión, perfil, ruta y recurso para build;
   medio Windows/STA para N01–N08; N06 handles y retiro del provisional.

D01–D05 conservados; D04 fail-closed, X01 deshabilitada, X02 abierta P0,
X03 abierta. Sin N4 integral, N5, integración ni promoción canónica.
