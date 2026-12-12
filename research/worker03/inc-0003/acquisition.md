# X02 — Adquisición por lote en equipo autorizado

Referencia del inventario original SHA-256:
`166094ff310abd8f7852468d04152e073d62a26412e499d5c8d5d037711585e0`.
No se vuelve a generar. Los seis lotes de Dirección se contrastan con la
cobertura de consumidores y con el total de 287 originales. El mecanismo
admite coincidencias compartidas entre brs y bsc, sin duplicar archivos.

## Acción de Dirección/Coordinación

Adjudicar un equipo con acceso HTTPS a registry.npmjs.org,
files.pythonhosted.org, builds.dotnet.microsoft.com, api.nuget.org y
repo.maven.apache.org. Puede ser el equipo local de Dirección; para la
adquisición basta Python >=3.11 con certificados válidos. La instalación
requiere Linux x86-64 y las versiones adjudicadas. No se afirma que el
acceso exista. En un árbol que contenga los tres archivos de adquisición:

```bash
python3 research/worker03/inc-0003/provisioning.py acquire brs /ruta/originales
python3 research/worker03/inc-0003/provisioning.py acquire bsc /ruta/originales
python3 research/worker03/inc-0003/provisioning.py acquire dotnet_and_net48 /ruta/originales
```

Después adquirir `python_wheels`, `ilspy` y `plantuml` independientemente.
Se conservan archivos completos verificados y se detiene ante error; al
reanudar se verifican los ya adquiridos. No se relajan TLS ni hashes.
`receive lote /ruta/originales` verifica la cobertura y bytes; `receive all`
exige los 287. No instalar ni redistribuir por el solo resultado de recepción.
Cada lote requiere manifiesto adjudicado con `inventory_sha256`, `host`
(platform=linux-x86_64, abi_disposition, versión exacta de node/npm/python/uv,
python_path de un intérprete base) y `files` por ruta, con `sha256`, `license`,
`notice` y `license_disposition` (`authorized_install` o
`authorized_redistribution`). El SHA-256 del manifiesto debe ser comunicado
por Coordinación independientemente. No emitir aprobaciones ficticias.

En cada conversación independiente, usar destino nuevo:

```bash
bash build/node-tools.sh /ruta/nuevo-brs --offline brs /ruta/originales /ruta/adjudicacion.json SHA256_ADJUDICADO
bash build/node-tools.sh /ruta/nuevo-bsc --offline bsc /ruta/originales /ruta/adjudicacion.json SHA256_ADJUDICADO
bash build/provision.sh --offline dotnet_and_net48 /ruta/originales /ruta/nuevo-sdk /ruta/adjudicacion.json SHA256_ADJUDICADO
bash build/provision.sh --offline python_wheels /ruta/originales /ruta/nuevo-python /ruta/adjudicacion.json SHA256_ADJUDICADO
```

Las rutas npm y SDK son independientes de documentación e ILSpy. La ruta
Python verifica WHEEL metadata y tags reales del CPython 3.12 anfitrión,
instala por hashes y luego exige `uv sync --locked --offline --no-build`.
La prueba sintética demuestra por qué `--find-links` solo no basta para URLs
registradas en el lock y que la verificación posterior funciona con un
intérprete base; falta comprobar uv 0.13.9 y las 35 ruedas reales. Si falla,
no se cambia el lock. ILSpy y PlantUML solo tienen recepción en este
incremento; su instalación queda pendiente. El SDK se verifica contra
compiler.sha256, versión y presencia de referencias; falta cualificar
compilaciones y enlace con env.sh/consumidores.

Propuesta (no adjudicada): `Library/Roku/toolchain/linux-x86_64/`, separados
originales, manifiestos y avisos. Publicar solo lo autorizado para
redistribución; verificar bytes después de recuperar. No cachés, venv,
node_modules, ni extracciones privadas. Conservar el origen de cada original.

Versiones anfitrionas históricas: Python 3.12.14, uv 0.13.9, Node 24.22.3,
npm 11.19.1. Solicitar origen y hashes de las distribuciones exactas,
licencias y avisos; no deducirlos de support.sha256 (ejecutables instalados).
Consultas de ABI y dependencias nativas: tools.tsv histórico contiene 212
paquetes Debian observados; glibc, libgcc, libstdc++, OpenSSL, ICU y zlib
requieren verificación de plataforma y enlace dinámico; strace y ss requieren
permisos efectivos. No sustituir versiones ni afirmar equivalencia de ABI.
