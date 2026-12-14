# XPR-COORD-W03-ACQUISITION-0001 — Transferencia de originales

Este kit contiene 30 entradas exactas del inventario adjudicado: 29 wheels de `python_docs` y un JAR PlantUML. **No contiene los 30 originales**. No requiere privilegios administrativos, no instala paquetes ni ejecuta herramientas y no concede permisos adicionales.

## Ejecución en un equipo autorizado con red

Extraer el ZIP del kit en una carpeta nueva. Con Python 3.8 o posterior disponible, abrir una terminal en esa carpeta. En Windows (PowerShell):

```powershell
py -3 acquire_originals.py
```

En Linux/macOS:

```bash
python3 acquire_originals.py
```

La conexión usa la configuración normal del equipo, HTTPS y las URL fijadas. El programa verifica la identidad del inventario derivado, el tamaño cuando está fijado, SHA-256 y CRC ZIP/JAR. Conserva cada original válido en `xpr-docs-receipt/payload/` y no instala ni extrae sus miembros. Si se interrumpe, puede ejecutarse nuevamente: los originales existentes se verifican antes de descargarlos. No se sobrescriben originales incorrectos; deben separarse manualmente y conservar su diagnóstico. El límite de 128 MiB para archivos sin tamaño declarado es exclusivamente operativo del transporte, no una regla de formato ni de admisión institucional.

Para verificar archivos originales colocados manualmente en las rutas exactas, sin acceder a red:

```powershell
py -3 acquire_originals.py --verify-only
```

Cuando haya al menos un original válido se genera `xpr-docs-receipt/xpr-x02-docs-originals-NN-of-30.zip` y un archivo `.sha256`. Si la población es incompleta, el estado será `partial`; se conservan las causas individuales. El código de salida 2 indica población incompleta, no pérdida de los originales válidos.

## Transferencia

Enviar a Coordinación **únicamente el ZIP de originales generado por el programa**, completo o parcial, y comunicar su SHA-256. Si se dispone de acceso a Library, depositarlo en una carpeta separada de custodia, por ejemplo `Library/XPR-Private-Custody/toolchain/x02-docs-receipt/`, y proporcionar la ubicación exacta. No publicar los originales como productos institucionales ni compartirlos con terceros. Coordinación debe verificar el expediente contra el inventario institucional independiente y constatar la recepción antes de preparar licencias, medios y permisos de ejecución.

El kit preserva las URL exactas y no sustituye versiones ni hashes. La comprobación CRC e identidad no equivale a aprobación de licencias o autorización de instalación.
