# XPR-WORKER-01 — Entrega de continuidad inc-0017

Cualificación de fronteras de reproducción y Task (inc-0017)
===========================================================

Padre auténtico 879f411af34c5d1b4499fae82e9bdba234f2c174;
continuidad 1.0.0, autoridad BUILD-0031-01 1.0.1. Se ejecutaron
11 contratos nuevos, 32 registros, cuatro programas brs 0.45.0.
Sin modificación productiva ni repetición de los casos de inc-0016.
Los dobles delimitan la observación; no acreditan alcanzabilidad nativa.

RKU-01: S1 consume seek 13 antes del disparo del timer y sin nuevo
lanzamiento. S2 sustituye intención por 27, retira timer, rechaza su
callback y consume 27 en playing. S3 distingue error retirado en
misma generación (sin efecto) de error vigente (FAILED; startSec 31
no restaurado). S4 guarda live impide consumo. No imponer política de
restauración: conservar, descartar o transferir requiere decisión sobre
propiedad del intento y confirmación de consumo. El evento Video leído
por OnVideoState no aporta identidad de intento a su decisión.

RKU-02: T1 rechaza URL vacía y ready falso, y lanza A/B/A bajo el
mismo propietario. T2 acepta URL idéntica con nuevo propietario y
rechaza el retirado. Dedupe global por URL sería incompatible con T2;
dedupe por propietario/generación podría suprimir un resultado nuevo
T1. Evaluar candidato por identidad de resultado, sin modificar
interfaces. T3 inyecta ABA de JSON y cambio sólo del índice; doble
lectura acepta índice 1 mientras valor posterior es 0. T4 inyecta
retiro entre lectura y asignación, observa inventario sin propietario.
No es prueba de reentrada o atomicidad de SceneGraph: barrera artificial.

RKU-03: A1 mismo PID 257 cambia eng a spa; no prueba identidad audible.
StartTsAudioProxy directamente conserva el inventario anterior al
reemplazar propietario, a diferencia del camino LaunchVodStream de
AS03. Luego [] con -1 significa inventario observado vacío; al publicar
nuevo inventario se observa índice 1 y objetivo manual 1. No confundir
inventario del productor retirado con inventario nuevo aún desconocido.
Proponer política de invalidación por propietario para adjudicación.

RKU-04: P1 interrumpe antes de PMT: 188 consumidos, 0 aceptados;
P2 procesa dos PMT, consume 1128 y el doble acepta sólo 564;
segundo inventario visible al doble aunque el segundo envío falla.
La observación termina en el límite Send; sin prueba de callback de
error, entrega HTTP o sustitución de cliente en estos dos escenarios.
Continuar retiro durante sustitución y correlación del consumidor.

Aprendizaje: se confirmó la distinción entre identidad de propietario,
contenido observado y efecto. Las hipótesis discriminantes se fijaron
antes de ejecutar; los controles de observación se evaluaron después.
No se fabricó RED ni se calificó un defecto de producción sin oráculo
vigente. Los cuatro programas tienen salida 0 y stderr vacío; se
verifican resultados, identidades y cobertura por evaluate.py.

Recuperación: los dos insumos originales se obtuvieron desde Library,
11 hashes internos, 78 commits y 1097 archivos. El recuperador oficial
verificó 1926 archivos de coord-0031 en clon separado usando el ancestro
Git histórico recuperado, sin reconstruir el 7z. BLD07 12/988.
La primera restauración brs recibió un archivo donde exigía directorio;
una segunda comprobación detectó 214 originales en el archivo principal,
no 248. Se verificaron los 214 + 34 originales con SHA-256/SHA-512 y
restauró sólo brs con 176 originales del lote, offline; bsc no requerido.
No se activó el candidato documental ni se admitió el runtime compartido.

HEAD: `cca24c246f7980c19be9d64c715532a2c3b07893`

Git Tree: `aa71ed0ab3269e5a243465c6b662f35ecd05aaff`

37 altas, 0 modificaciones, 0 bajas; 36 registros candidatos.
4 programas reconstruidos y ejecutados independientemente; programas, manifiesto, 12 archivos de salida y resultado JSON idénticos.
Delta local en custodia privada; pendiente adjudicación BLD07. No se publicó en Library ni GitHub.
