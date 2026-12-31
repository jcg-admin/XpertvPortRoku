---
name: git-workflow
description: Recuperar, verificar y publicar incrementos de XpertvPortRoku.
---

Lee [`doc/standards/governance-detail.rst`](../../../doc/standards/governance-detail.rst) como autoridad y sigue
[`doc/project-management/repository-management-detail.rst`](../../../doc/project-management/repository-management-detail.rst). Comprueba la URL, las ramas
anunciadas y el alcance del fetch. Recupera el último incremento verificado.
Revisa pruebas, cambios y datos sensibles antes del commit. Usa las cuatro
variables explícitas y mensaje Tim Pope en inglés. Verifica cada SHA y todo
el rango con .agents/tools/git_gate.py y revisión semántica. Publica sin forzar,
vuelve a consultar el servidor y confronta los tres SHA. Si difieren,
conserva el trabajo, registra el bloqueo y no afirmes publicación.

Activa G02 con python3 -B .agents/tools/publication.py install y ejecuta check
antes de publicar. Para PR usa el subcomando pr con destino fijo.
