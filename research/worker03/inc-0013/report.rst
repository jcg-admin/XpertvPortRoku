Continuidad no bloqueante de admisión
=====================================

XPR-W03-BUILD-0031-01, revisión 1.0.1, referencia integrada
``21c9c8415432e9fa060618cd4348eec351a61644``. Propuesta documental
para Coordinación. No cambia las autorizaciones de Dirección.

Resultados y hallazgos
----------------------

A01 (recuperación): el entorno anterior no presentó repositorios Git vivos
ni procesos propios identificables de la ejecución interrumpida. Se
conservaron los expedientes existentes, se reconstruyó la base Git y se
verificaron 1926 archivos de coord-0031, 20 miembros, 19 checksums y 18
entradas del manifiesto. Se recuperó el padre inc-0012 sin sustituirlo por
el integrado. BLD07: 12 actividades, 988 registros, digest adjudicado
``0a0f45476d125641de0b3cc5de937b4576235b776f2c42d3ec62a77b7d36f853``.

A02 (admisión): nueve contratos de caracterización. El cargador vigente
acepta claves JSON duplicadas y documentos no objeto. Las propuestas
reales pendientes no habilitan activación. El receptor privado rechaza
bytes que no corresponden al digest fijado. Con documento sintético,
sondas de host/versiones sustituidas y restaurador inerte, la entrada
normal alcanzó el restaurador pese a normal_installation=pending. No
se creó el destino. El digest de prueba sólo acredita identidad de los
bytes, nunca una aprobación real. Se propone un contrato de ámbito con
los cinco permisos explícitos, lote, perfil, destino, recibo, lock y árbol.
Requiere adjudicar el esquema antes de cablearlo al gate real.

A03 (intervalos): siete contratos de caracterización. Se detectó cambio
durante lectura; O_NOFOLLOW impidió un enlace sustituido después de
safe_path; un descriptor abierto conservó bytes tras renombrar el
ascendente. La copia privada conservó bytes ante sustitución posterior
del original. El nombre del original, en contraste, no queda fijado
tras retornar verify. compare_node registró el cambio de permisos y
conservó matched para bytes iguales. En el doble de subprocess, una
sustitución entre verificar árbol y consultar CLI llegó a la sonda.
El candidato reverifica antes y después de consultar el CLI y rechaza
los dos intervalos ensayados. No demuestra ejecución ligada a descriptor,
inmutabilidad ni resistencia a carreras arbitrarias. En el caso posterior,
la sonda ya se invocó; se impide exportar, no se deshace una ejecución.

A04 (licencias): siete contratos de trazabilidad. 248 registros conciliados
con el recibo, 240 nombres de aviso, dos textos README previamente
aceptados y seis exactos pendientes. Se rechazan duplicación, versión
incompatible, aviso genérico o distinto de las referencias registradas,
omisión y clasificación MIT de truncate-utf8-bytes (WTFPL). No se
recuperaron nuevos textos ni se atribuye autorización jurídica.

A05 (inventario): cinco contratos. 287 distribuciones históricas, 250
verificadas por recibos previos (248 npm y dos .NET); 37 sin recibo
verificado: analysis 4, diagnostics 2, docs 29, ILSpy 1, PlantUML 1.
Las 35 ruedas coinciden con sus identidades de uv.lock. packaging es
auxiliar transversal de los tres grupos. La restauración requiere el
lote completo y sus precondiciones propias; no se demuestra ausencia
global de los archivos ni compatibilidad operativa Python 3.13.

A06 (receptor): seis contratos de la entrada real acquire_x02.py. La
ruta receive.py de coord-0030 recibe una entrega W02, no originales
X02. Se observó éxito por bytes ante un inventario con duplicado y
población única correcta; el receptor selecciona sólo los archivos
solicitados y no acredita inexistencia de extras. Un truncado, ruta
inválida y hash ausente no se acreditaron; un informe existente no
se reemplazó. La propuesta rechaza duplicados de entrada y pertenencia
repetida. No atribuir extracción de contenedores al receptor.

A07 (persistencia): un contrato de manifiesto verifica identidad y
cobertura, incluyendo omisión, alteración y extra. Los productos se
preservan incrementalmente en Git local. No se cuentan reejecuciones
independientes como nuevos contratos funcionales.

Propuesta integrable y frontera
-------------------------------

Los 35 contratos de caracterización pasan sus oráculos; incluyen
observaciones de comportamientos no admitidos. Seis contratos RED y
un nominal se ejecutaron contra la referencia; siete GREEN contra el
candidato. 54 regresiones del código afectado resultaron satisfactorias.
El patch de tres fuentes compartidas requiere aceptación: el verificador
BLD07 vigente rechaza la nueva identidad de native_activation.py.
No se emitió transición ni se autoautorizó el digest. El modelo aislado
require_scope no está cableado a los consumidores reales. No se ejecutó
ninguna instalación normal, activación compartida ni consumidor no
admitido. No se repitieron adquisiciones, reconstrucciones históricas,
compilaciones, restauraciones o investigación del mutex.

Se conservan cuatro perfiles Roslyn, cuatro MSBuild, ocho builds MSBuild,
cuatro pares reproducibles y 682 coincidencias CIL como evidencia previa.
Seis avisos pendientes, admisión por lote y cualificación efectiva
W03-C5-04 requieren disposición externa. X01 deshabilitada, X02 P0
abierta y X03 abierta. Sin N4 integral, N5 ni promoción canónica.
