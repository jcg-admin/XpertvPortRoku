---
name: workspace-recovery
description: Retomar una investigación tras un cambio de entorno
---

# Retomar una investigación tras un cambio de entorno

Consulta [`doc/project-management/repository-management-detail.rst`](../../../doc/project-management/repository-management-detail.rst). Trabaja desde la raíz del repositorio.

## Entradas

SHA publicado, inventario, manifiesto, hallazgos y Frontera.

## Procedimiento

1. Contrasta git ls-remote --heads origin con las referencias recuperadas. Conserva diferencias locales.
2. Localiza padres mediante git log --follow y comprueba los objetos con git cat-file. Compara las huellas con el registro original.
3. Reproduce el último control necesario y clasifica faltantes, sustituciones y dependencias.

## Evidencia y resultado

Anota la base efectiva, objetos recuperados, diferencias y primera investigación pendiente.

## Límites

No sobrescribas revisiones previas ni atribuyas disponibilidad a una ruta sin acceso.
