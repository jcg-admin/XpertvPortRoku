Procedencia del anfitrión y recepción de referencias net48
==========================================================

XPR-W03-BUILD-0027-01. Propuesta para Coordinación, sobre
``xpr-integrated-0025`` (5a982c389cec4dac49448b258f5254cdfce6db62).
Complementa :doc:`operational-profiles` y :doc:`build-dependencies`.
Los expedientes de admisión de cada lote siguen pendientes.

Procedencia Node/npm
--------------------

Se localizó ``node-v22.16.0-linux-x64.tar.gz`` en la caché NVM.
Su SHA-256 coincide con el publicado en la `versión oficial de Node.js
<https://nodejs.org/en/blog/release/v22.16.0>`_ del 21 de mayo de 2025::

   fb870226119d47378fa9c92c4535389c72dae14fcc7b47e6fdcc82c43de5a547

Se compararon 4807 archivos regulares y tres enlaces simbólicos con la
instalación. No hay diferencias de contenido ni entradas adicionales en
el árbol npm (2379 archivos originales). Hay 15819 archivos o enlaces
adicionales fuera del conjunto original, sin adjudicación por este
control. Los 4807 archivos regulares permiten escritura de grupo u
otros usuarios. No se certifica inmutabilidad ni resistencia a cambios
concurrentes. No se verificó la firma criptográfica del catálogo.
Las siete bibliotecas ELF enlazadas conservan las huellas de inc-0011.
La identidad del binario original no prueba la procedencia de estas
bibliotecas nativas.

Se sustituye en las propuestas nuevas la referencia de procedencia
que apuntaba al recibo npm por la evidencia específica del anfitrión.
Las dos instalaciones privadas conservan exactamente sus identidades
adjudicadas, sin nueva restauración. No se emite autoridad de admisión
ni activación; los digests son propuestas para Dirección. No evaluar
exportaciones de fixtures ni activar con NODE_OPTIONS o NODE_PATH.

Avisos de licencia
------------------

Se preservan las referencias MIT de errno e isarray ya aceptadas.
Continúan pendientes cinco avisos del lote brs y uno de bsc. Se
mantiene la declaración WTFPL de truncate-utf8-bytes 1.0.2, sin alterar
el registro previo. Las consultas de versiones exactas no proporcionaron
bytes recuperables de avisos adicionales. No se acepta una referencia a
la rama predeterminada o un listado de terceros como prueba exacta.
Solicitar a Dirección una disposición independiente de uso interno y
redistribución; los metadatos no constituyen aprobación jurídica.

Referencias net48
-----------------

Se recibió de Library ``microsoft.netframework.referenceassemblies.net48.1.0.3.nupkg``.
El receptor X02 verifica uno de los dos originales del lote SDK/net48.
SHA-256 adjudicado y observado::

   8a7e348538e7eb91351696911689f49e3d4f63f8bab517432bbe159b8b1104a2

CRC satisfactorio, 374 miembros y 237 DLL. Se verificó la presencia y
huella de las ocho referencias explícitas únicas de build/profile.json:
seis para Bridge y siete para Installer, cinco compartidas. No se
cargaron ensamblados ni ejecutaron targets. Firma presente, no validada.
El paquete requiere disposición de custodia/licencia; SDK 8.0.428 aún
no localizado. No hubo compilación Roslyn/MSBuild ni PE emitidos.

Frontera
--------

Conservar 248 originales npm y net48 como original nuevo verificado;
la distribución de Node pertenece al perfil anfitrión operativo y no
se suma a las 287 distribuciones históricas. No transferir binarios ni
cachés a Git. Q01 y Q03 parciales, cuatro PE pendientes. X01 deshabilitada,
X02 abierta P0, X03 abierta y W03-C5-04 abierta. No N4 integral, N5 ni
promoción canónica. Siguiente operación: Dirección adjudica los lotes
y sus condiciones de uso, o aporta el SDK binario. Verificar entonces
la instalación normal y la activación en destinos nuevos.
