# XPR-W03-BUILD-0015-01 — inc-0008

Padre local inc-0007 (588d69f44c159284d3acde546f57ce4ded5ff33a).
Referencia xpr-integrated-0013 (fa457fcc2133bd1cda2fe586c27dec037a9c1e6d).
Se recuperaron 849 archivos, 21 miembros, 20 checksums, 19 entradas.
El recuperador suministrado falla con destino relativo; se ejecutó con
rutas absolutas en un destino nuevo. No se cambió la autoridad original.

BLD01/04: nuevo target Python autónomo, reutiliza el algoritmo de zipfile
con metadatos ya adjudicados de W01 inc-0009 y blobs Git; no lee archivos
ZIP originales. Se realizaron dos ejecuciones por original y una tercera
por original desde clon independiente sin los dos ZIP en su worktree.
Las seis salidas coinciden con las dos identidades originales y CRC pasa.
No se repitió el arnés anterior de W01 ni los ocho empaquetados recibidos.
Se conserva packages.build para el perfil experimental. W01 conserva su
arnés histórico; se propone adoptar el helper común en futuras ejecuciones.

BLD03/05: Installer declara dependencia BuildChannelResource, invoca el
empaquetador si falta el ZIP y exige SHA-256 antes de publicar y compilar;
Bridge no depende del ZIP. Las pruebas XML no acreditan evaluación real
de MSBuild. dotnet/msbuild/mono/bsc/brs no localizados en PATH. No se
emitieron PE, no se validó tabla CLR, ni se ejecutaron consumidores.
Se preservan las seis identidades históricas de perfiles Roslyn directo y
las cuatro PE pendientes. El hash del recurso CLR debe adjudicarse con W02.

BLD07: cinco registros explícitos, dos recuperaciones previas y tres
registros documentales evolucionados. Hashes históricos preservados y
bytes activos comprobados contra HEAD. 22 contratos de workspace
(11 históricos/dirigidos, 11 regresiones), 16 de empaquetado y XML
(9 nuevos, 7 previos) y 19 de perfiles; 57/57 en dos árboles. 11 actividades
y 183 registros después de registrar 11 nuevos en árbol experimental.
No se cambian manifiestos históricos en el patch. El registro posterior
al commit integrado debe usar register-build-evidence.py con identidades
exactas; no copiar un manifiesto de revisión experimental.

AP01-AP05: se conserva propuesta de inc-0006/0007, 19 regresiones sobre
código conciliado. No se ejecutó adquisición ni instalación; evidencia de
34 originales de inc-0004 preservada, no reverificada. Ocho lotes y 287
originales requeridos intactos. X01 deshabilitada; X01-X03 abiertas,
X02 P0, W03-C5-04 pendiente. Sin N4 integral, N5 ni promoción canónica.

Ownership: candidato único de 24 rutas sobre referencia activa, con
pre/postimágenes; únicamente evidencias y propuesta en prefijo W03.
Se requiere aceptación de Coordinación, integración y registro efectivo.
No se enviaron mensajes a los otros Workers; comunicación vía Coordinación.
