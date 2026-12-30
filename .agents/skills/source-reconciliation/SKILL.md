---
name: source-reconciliation
description: Resolver diferencias entre las tres líneas base
---

# Resolver diferencias entre las tres líneas base

Consulta [`doc/engineering/build.rst`](../../../doc/engineering/build.rst). Trabaja desde la raíz del repositorio.

## Entradas

Fuentes históricas A, distribución B y candidato C del mismo perfil.

## Procedimiento

1. Ejecuta python3 -B build/reconcile.py DIR con el directorio candidato validado.
2. Compara AB, AC y BC por firma y por efectos observables. Identifica cambios de compilador y nombres sintéticos.
3. Propón conservar, corregir o diferir cada divergencia y vincula una prueba discriminante.

## Evidencia y resultado

Matriz con contratos, evidencia y cambios propuestos a la autoridad técnica.

## Límites

Coincidencia CIL normalizada y equivalencia funcional son mediciones distintas.
