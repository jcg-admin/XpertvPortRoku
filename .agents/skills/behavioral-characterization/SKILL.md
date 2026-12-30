---
name: behavioral-characterization
description: Contrastar un comportamiento observado con su hipótesis
---

# Contrastar un comportamiento observado con su hipótesis

Consulta [`doc/quality/experiments/lab.rst`](../../../doc/quality/experiments/lab.rst). Trabaja desde la raíz del repositorio.

## Entradas

Datos sintéticos, caso nominal, variante adversa y umbral observable.

## Procedimiento

1. Fija versión, entorno y condición de salida. Ejecuta primero el control y cambia una variable por ensayo.
2. Para sesiones locales usa python3 -B .agents/tools/lab.py --cycles 3. Separa inicio, carga, cancelación y reposo.
3. Repite con más ciclos y mide cierres, procesos, temporales y clases de descriptores.

## Evidencia y resultado

Tabla de valores esperados y observados con contraejemplos y condiciones de repetición.

## Límites

El crecimiento inicial o una muestra de memoria no demuestran una fuga.
