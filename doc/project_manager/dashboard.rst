Actividades al 12 de diciembre de 2026
======================================

Base de trabajo
---------------

Rama work, HEAD inicial b8451e9ab3b62111b64c7273ae7943d42a4fefa9,
árbol limpio. Se verificaron las ocho huellas anteriores. No había autoridades
locales ni tablero previo. Las rutas de evidencia parten de research/runs/.
El informe :doc:`../channel/baseline` describe 8656d3b, anterior a los cambios.

Entregas verificables
---------------------

* T01 · O1 · Canal. Corrección local de B-01. Requiere bsc y brs.
  Aceptación en escritorio: cero diagnósticos y las mismas once salidas
  esperadas en ambas revisiones. Evidencia en before.log, current/static.log
  y current/regression.log. Véase :doc:`lessons-learned/quality`.
* T02 · O2 · Distribución. Requiere las reglas del publicador y los dos ZIP.
  Aceptación: reproducir las inclusiones y exclusiones en datos sintéticos,
  conservar los originales y explicar cada diferencia nueva. Ver
  current/auxiliary.log, build.log y compare.log dentro de current.
  El candidato tiene 72 archivos y ninguna entrada de directorio. Frente a
  Manguangua cambia únicamente el reproductor. Frente a v3 hay diez archivos
  distintos, el mismo conjunto que en la línea base. Sin publicación.
* T03 · O3 · Documentación. Migración de cinco informes a reStructuredText,
  diagrama PlantUML y SVG, tablero y verificador. Aceptación: compilación
  estricta sin advertencias y registros independientes en current/status.json
  y current/docs.log. Véase :doc:`continuity/verify`.

Pendientes por responsable
--------------------------

* T04 · O1 · Pruebas Roku. Bloqueada por falta de equipo autorizado.
  Confirmar T01 con altura entera, selección manual y automática y cambio
  de pista. Registrar modelo, firmware y resultado de cada etiqueta.
* T05 · O1 · Multimedia. Abierta. Para M-02 probar ventanas desplazadas
  con una marca por transición antes de modificar el analizador HLS.
  Para M-01 simular respuestas en orden inverso y exigir la última selección.
* T06 · O1 · Datos. Abierta. Preparar dobles de tareas para F-01, F-02 y
  N-01. Exigir paginación continua, una recarga tras renovar y diagnóstico
  explícito del rechazo. Casos en :doc:`../channel/flows` y :doc:`../channel/network`.
* T07 · O2 · Windows. Pendiente de entorno Windows aislado y procedencia
  verificable del puente. Resolver B-02 y ejecutar D-01 a D-05 según
  :doc:`../channel/desktop`. Exigir identificación de versión, resultado
  real de descarga y cierre, pistas previstas y retorno al conteo inicial
  de procesos. No se ejecutaron binarios distribuidos.
