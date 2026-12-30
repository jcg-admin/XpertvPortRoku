---
name: artifact-qualification
description: Evaluar el nivel acreditado de un candidato
---

# Evaluar el nivel acreditado de un candidato

Consulta [`doc/engineering/build.rst`](../../../doc/engineering/build.rst). Trabaja desde la raíz del repositorio.

## Entradas

SHA, perfil, manifiesto, entorno y resultados de pruebas.

## Procedimiento

1. Comprueba integridad con build/candidates.py --check y aceptación negativa con build/contracts.py.
2. Compara construcciones independientes del mismo perfil antes de acreditar N4.
3. Para N5 identifica la parte realmente ejecutada en condiciones controladas, los casos omitidos y los entornos simulados.

## Evidencia y resultado

Dictamen por artefacto con evidencia, límites y próxima condición de aceptación.

## Límites

Una compilación o prueba de un fragmento no valida el ejecutable completo. N6 y N7 requieren decisión posterior.
