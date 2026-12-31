---
name: artifact-provenance
description: Identificar un original o un recurso integrado
---

# Identificar un original o un recurso integrado

Consulta [`doc/engineering/provenance.rst`](../../../doc/engineering/provenance.rst). Trabaja desde la raíz del repositorio.

## Entradas

Revisión, ruta, paquete, recurso y árbol histórico.

## Procedimiento

1. Obtén el objeto Git con git rev-parse REV:RUTA y mide sus bytes originales con git cat-file blob.
2. Ejecuta python3 -B .agents/tools/provenance.py y contrasta tamaños, SHA-256 y rutas por entrada con el historial.
3. Registra por separado nombre lógico, identidad del contenedor, contenido y primer árbol coincidente.

## Evidencia y resultado

Matriz de ubicaciones y correspondencias con revisión recuperable.

## Límites

Una coincidencia de entradas no demuestra el origen exacto de la compilación.
