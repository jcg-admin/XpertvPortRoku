# X02 — Adquisición autorizada y custodia por lotes

## Alcance

Usar una máquina de Dirección con acceso a Internet, preferentemente una VM
Debian 13 x86-64 independiente (también WSL2 Debian 13 si se comprueba el ABI).
No usar Codex ni escribir en GitHub. El ambiente de adquisición no es el
ambiente de cualificación. Descargar únicamente originales de las URL fijadas.
No ejecutar instaladores ni copiar caches, node_modules, venv, extracciones
privadas o ejecutables históricos del producto a Library.

## Originales exactos del inventario

Descargar este expediente de coordinación y extraerlo. Se incluyen
`contracts/XPR-X02-LOTS-0001.json` (287 archivos únicos, URL, huellas de lock,
pertenencia a lotes y declaraciones históricas de licencia),
`contracts/XPR-X02-host-acquisition.json` (versiones de anfitrión y referencias
nativas) y `acquire_x02.py` (Python 3.11+ y curl). Comparar la identidad del
expediente con el informe de coordinación antes de ejecutarlo.

Desde ese directorio, ejecutar por lotes independientes con una ruta de
custodia nueva. Ejemplo en Bash:

```bash
umask 077
mkdir -p "$HOME/xpr-x02-originals/payload" "$HOME/xpr-x02-originals/reports"
base="$HOME/xpr-x02-originals"
python3 -B acquire_x02.py contracts/XPR-X02-LOTS-0001.json "$base/payload" acquire brs --report "$base/reports/brs.json"
python3 -B acquire_x02.py contracts/XPR-X02-LOTS-0001.json "$base/payload" acquire dotnet_and_net48 --report "$base/reports/dotnet.json"
python3 -B acquire_x02.py contracts/XPR-X02-LOTS-0001.json "$base/payload" acquire python_analysis python_diagnostics --report "$base/reports/python-core.json"
```

Después adquirir `bsc`, `ilspy`, `python_docs`, `plantuml` en informes nuevos.
Puede utilizarse `verify all` para el control agregado sin red. El programa
verifica SHA-512 SRI y las huellas SHA-256 fijadas, además de tamaños cuando
están declarados; calcula SHA-256 de transferencia. Una salida 2 significa
que no se verificó el conjunto solicitado. Los informes preservan faltantes
individuales y errores. Nunca reemplaza bytes existentes con identidad
incorrecta; aislarlos y adjudicar la discrepancia antes de continuar.

## Anfitriones

Recuperar Node `node-v24.22.3-linux-x64.tar.xz`, su lista SHA-256 firmada y
firma de publicación; comprobar `npm --version` 11.19.1. Sólo si difiere,
adquirir `npm-11.19.1.tgz` y su integridad oficial. Recuperar
`Python-3.12.14.tar.xz` y sus evidencias oficiales; es una distribución de
fuente, no un ejecutable. Construir en ambiente aislado compatible o adjudicar
una distribución binaria con versión, procedencia y hash exactos. Recuperar
la distribución Linux x86-64 glibc de uv 0.13.9 de la publicación oficial y su
checksum/atestación. No confundir la huella del ejecutable histórico con la
del archivo comprimido original.

Usar la lista histórica Debian del manifiesto de anfitriones como referencia.
En la VM registrar `uname -sm`, `/etc/os-release`, `ldd --version`, versiones
reales y `dpkg-query -W`. Para paquetes faltantes utilizar índices Debian
firmados y `apt-get download paquete=versión` sólo cuando se haya confirmado
esa versión en un repositorio autorizado. Conservar InRelease/Packages y sus
SHA-256, así como las licencias y avisos. No sustituir silenciosamente
versiones ni mezclar librerías del equipo Windows con Linux. Los 212 registros
nativos históricos no constituyen una lista cerrada de dependencias de la
VM actual. Las huellas de distribución de anfitrión siguen pendientes.

## Licencias y publicación

Los valores históricos de licencia son referencias, no autorización de
redistribución. Examinar los textos LICENSE, COPYING, NOTICE, metadata de
wheel, package.json o nuspec, licencias de terceros y condiciones específicas
por original. Conservar los originales y avisos sin modificaciones. Dirección
registra por archivo su SHA-256, licencia, referencia al aviso, autorización
de custodia y uso. Usar `approval-template.json` como base; no rellenarlo con
aprobaciones ficticias. Si una licencia requiere una modalidad de distribución
no compatible con Library, conservar el original en custodia local y entregar
sólo identidades y procedimiento de adquisición permitido. No enviar datos
privados de ingeniería inversa.

Para cada lote aprobado, crear un TAR.XZ nuevo que contenga sólo las rutas
relativas del inventario para ese lote, un manifiesto con sus SHA-256, las
licencias/avisos y la disposición. Publicar en `Library/Roku/toolchain/x02/`
mediante la interfaz de Library, por lote, conservando identidades únicas;
si el tamaño excede el límite de transferencia, dividir en partes con manifiesto
común y verificación de cobertura exacta. No publicar los paquetes de forma
individual sin control de custodia. Informar a Coordinación de la ruta exacta,
SHA-256 del archivo y del manifiesto. El hash del manifiesto debe comunicarse
por el canal de Dirección. Los 28 tarballs npm compartidos se almacenan una
vez y se referencian en ambos manifiestos. No se exige esperar el lote global.

## Recepción y ejecución en cada Chat

Recuperar únicamente el lote requerido más los anfitriones aprobados.
Verificar nuevamente los originales y contrastar las autorizaciones con el
manifiesto emitido por Dirección (no confiar en una aprobación autoemitida).
La nueva entrada explícita es:

```bash
bash build/provision.sh --offline-lot brs /ruta/payload /ruta/approval.json /ruta/nueva/brs --check-only
bash build/node-tools.sh --offline-lot brs /ruta/payload /ruta/approval.json /ruta/nueva/brs
bash build/provision.sh --offline-lot python_analysis /ruta/payload /ruta/approval.json /ruta/nueva/analysis
bash build/provision.sh --offline-lot dotnet_and_net48 /ruta/payload /ruta/approval.json /ruta/nueva/sdk
```

Los destinos son nuevos y externos al repositorio. Los lotes npm crean su
propia cache sin red; Python utiliza ruedas con hashes, entorno independiente
y `uv pip check`. El lote SDK verifica el compilador y consulta su versión;
exportar las rutas DOTNET_ROOT y XPR_NET48 indicadas antes de ejecutar
los contratos C# autorizados. ILSpy requiere SDK disponible, destino de
custodia externo y consulta de versión; no decompilar artefactos en este paso.
PlantUML requiere Java y Graphviz compatibles. No habilitar acceso de red en
la ruta offline. Las comprobaciones de versión no sustituyen las pruebas
funcionales. El cierre agregado `uv sync --locked --offline --no-build`, la
compatibilidad real de ABI, los árboles npm, Q02/Q03 y las regresiones del
producto se ejecutan por separado. Ninguna instalación está acreditada por
esta revisión. Los caminos normales de los scripts existentes se preservan.
