# Q01 — Aprovisionamiento por conversación

Observado: Linux x86-64, Python 3.13.5, uv 0.10.0, Node 22.16.0 y npm
10.9.2. No satisfacen la autoridad de herramientas (Python 3.12, uv
0.13.9, Node 24, npm 11). Faltan strace, dotnet, brs, bsc, Sphinx y
PlantUML. Los comandos y fallas DNS constan en los logs. La búsqueda
por nombres de paquetes en Library no devolvió coincidencias; no es
prueba de inexistencia. No se cambió ningún lock.

## Propuesta de custodia, aún no cualificada

1. En un ambiente autorizado con acceso a proveedores, adquirir los
   archivos originales de distribución para Linux x86-64, no venv ni
   node_modules. Registrar versión, URL, tamaño, SHA-256, licencia y
   avisos de terceros. Para las versiones de plataforma sin huella
   histórica exacta, solicitar adjudicación; no sustituir silenciosamente.
2. Para Python, usar las ruedas compatibles con 3.12 y las huellas de
   uv.lock; incluir dependencias transitivas de los tres grupos. Usar
   un intérprete 3.12 y uv 0.13.9 aprobados. Exportar requisitos con
   hashes desde el lock y comprobar instalación local con un índice
   o directorio de ruedas offline. La receta concreta de uv offline
   debe probarse contra el lock intacto antes de anunciar disponibilidad.
3. Para Node, adquirir los tarballs de **todas** las entradas resueltas
   de los dos package-lock.json, comprobar integrity (SRI) de cada una
   y conservar sus licencias. Restaurar en una caché nueva mediante
   npm cache add <tarball>; probar npm ci --offline --ignore-scripts
   --no-audit --no-fund en cada directorio con los locks intactos.
   Comparar npm ls --all --json con installed.json y ejecutar las dos
   consultas --version (bsc 0.73.9, brs 0.45.0). Los dos tarballs raíz
   por sí solos no son suficientes. No se ha comprobado esta receta
   con los paquetes reales en Chat.
4. Para .NET colocar el SDK 8.0.428 y net48 1.0.3 en
   XPR_TOOLS/downloads; comprobar downloads.sha256, SHA-512 del SDK
   y compiler.sha256. Para PlantUML 1.2025.4 comprobar support.sha256;
   la ruta histórica es XPR_TOOLS/node/.roku-tools/plantuml.jar.
   Mantener la custodia ILSpy independiente y no transferir extracciones.
5. Antes de compartir, Dirección debe aprobar los derechos de
   redistribución de cada componente y sus avisos. Publicar sólo
   archivos originales aprobados en Library, con inventario de
   plataforma y hashes; cada Worker debe materializar los mismos
   archivos, verificar todas las huellas y extraer a un padre nuevo.
   No incluir cachés, entornos instalados, secretos ni archivos de
   proyecto en el paquete de dependencias. Repetir las comprobaciones
   de permisos y ubicación en cada conversación.
6. Ejecutar build/provision.sh, source build/env.sh, uv sync --locked
   --no-build y build/toolchain/verify.py con las versiones autorizadas.
   El aprovisionador requiere también strace y Node/npm correctos y
   no constituye una receta offline completa: adaptar por propuesta
   después de obtener los insumos, sin degradar controles. Reportar
   resultados por herramienta a coordinación antes de desbloquear R/D.

No se adquirió ni redistribuyó ningún paquete. No se comprobó una
instalación offline integral, ni se declara disponibilidad en otros chats.
