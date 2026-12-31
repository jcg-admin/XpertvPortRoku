---
name: reverse-engineering
description: Recuperar comportamiento de un ensamblado autorizado
---

# Recuperar comportamiento de un ensamblado autorizado

Consulta [`doc/engineering/managed-inventory.rst`](../../../doc/engineering/managed-inventory.rst). Trabaja desde la raíz del repositorio.

## Entradas

Binario identificado, herramientas verificadas, alcance de custodia y configuración.

## Procedimiento

1. Analiza estáticamente con .agents/tools/managed.py. Registra firma, token, módulo y huella del cuerpo.
2. Genera C# en un destino privado nuevo por ejecución. Conserva bytes originales, diagnósticos, versiones y configuración.
3. Contrasta cada cuerpo con los símbolos recuperados. Distingue métodos generados, agrupados, ausentes y ambiguos.

## Evidencia y resultado

Índice por método, huellas y procedimiento de recuperación verificado sin exponer extracciones.

## Límites

No ejecutar el original ni trasladar la salida a las fuentes mantenibles por inferencia de permisos.
