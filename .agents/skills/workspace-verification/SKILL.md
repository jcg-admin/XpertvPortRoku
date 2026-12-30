---
name: workspace-verification
description: Detectar pérdidas al revisar un incremento
---

# Detectar pérdidas al revisar un incremento

Consulta [`doc/quality/recovery-verification.rst`](../../../doc/quality/recovery-verification.rst). Trabaja desde la raíz del repositorio.

## Entradas

Clon independiente, SHA anterior aceptado y candidato.

## Procedimiento

1. Consulta .agents/workspace/README.md para ejecutar el verificador de actividades contra la base anterior.
2. Ejecuta sha256sum -c research/checksums.sha256 y la batería .agents/tools/verify.py en un destino nuevo.
3. Prueba en una copia la eliminación de una actividad y la alteración de un byte. Verifica el motivo de rechazo en ambos casos.

## Evidencia y resultado

Conserva códigos por control, diagnóstico y resultado intacto. Separa comprobación local, remota y externa.

## Límites

Regenerar las huellas de un candidato no detecta por sí solo pérdidas históricas.
