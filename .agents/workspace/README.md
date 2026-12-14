# Investigaciones recuperables

Modelo adaptado de ehangor. Las conclusiones formales permanecen en doc/. Cada manifiesto registra el SHA de entrada y el último punto de integración previo al registro. Las huellas corresponden a los archivos actuales. Para identificar el commit que añadió un registro usa git log --diff-filter=A sobre su ruta.

Desde la raíz usa `source build/env.sh` y `python3 -B .agents/tools/workspace.py --baseline HEAD --evolution-sha256 SHA256_ADJUDICADO_INDEPENDIENTEMENTE`. Para cambios ya publicados indica el ancestro que deseas comparar. La custodia local se comprueba por separado con `python3 -B .agents/tools/check_context.py --private`.

## Actividades

- [bridge-decompilation](bridge-decompilation/README.md) · Recuperar C# de Bridge
- [installer-decompilation](installer-decompilation/README.md) · Recuperar C# de Installer
- [recovery-inventory](recovery-inventory/README.md) · Recuperar investigaciones anteriores
- [audio-equivalence](audio-equivalence/README.md) · Comparar grupos de audio HLS
- [resource-lifecycle](resource-lifecycle/README.md) · Distinguir tuberías y procesos retenidos
- [connection-lifecycle](connection-lifecycle/README.md) · Comprobar salidas de error HTTP
- [artifact-qualification](artifact-qualification/README.md) · Reproducir y aislar los candidatos
- [hls-characterization](hls-characterization/README.md) · Evaluar reinicios y despacho implícito
- [workspace-integrity](workspace-integrity/README.md) · Detectar pérdidas e inclusiones indebidas

- [build-engineering](build-engineering/README.md) · Ingeniería inversa del build y perfiles declarativos

- [roku-build-reconstruction](roku-build-reconstruction/README.md) · Reconstrucción y empaquetado de ART-003/004

- [desktop-build-resource](desktop-build-resource/README.md) · Conciliación PE/CLR y contrato del recurso

- [portal-api](portal-api/README.md) · Portal, configuración, sesión y OTA
- [agent-engineering](agent-engineering/README.md) · Planificación, contexto y control de agentes

Los workspaces organizan las investigaciones por finalidad. Las ejecuciones
congeladas se reproducen desde su revisión Git de origen cuando sus arneses
dependen de la topología de esa revisión. No se modifican sus bytes.

- [playback-lifecycle](playback-lifecycle/README.md) · Intentos, observaciones, pistas y recursos
