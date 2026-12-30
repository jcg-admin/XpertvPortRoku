Cartera operativa de Coordinación
==================================

:Autoridad local: XPR-COORD-01, Assignment XPR-COORD-A0001.
:Línea base aceptada para continuidad: 963a2d4.
:Límite histórico: no se reactivan Workers, no hay push, cambios a BLD07, OTA real ni sustitución del libro operativo.

Esta cartera conserva el corte 963a2d4. Para la delegación actual, el alcance
de operaciones Git y su autoridad, consulta :doc:`coordination-continuity`.
Los criterios y estados vigentes del sprint se registran en
``backlog/own-distribution-sprint.json``.

Universo y reglas de ejecución
-------------------------------

El inventario de obligaciones se lee de
``backlog/direct-obligations.json``: D05, D02/R02, perfiles, traslado
documental y cualificación nativa. ``backlog/product-backlog.json`` define
los PBI; ``backlog/execution-register.json`` y Task Board conservan las 108
tareas históricas y sus dependencias. El corte contiene 94 en revisión,
nueve en refinamiento, tres en curso por ejecución parcial observada y
dos bloqueadas. Ninguna se reasigna ni se declara aceptada por haber sido
inventariada. El programa sólo activa trabajo que se derive de
la autoridad de Coordinación. Los 13 PBI de infraestructura y las 58
líneas de fuente del control de coordinación no son despachos ni
autorización de ejecución.

Carriles de trabajo y criterios
--------------------------------

.. list-table::
   :header-rows: 1
   :widths: 23 34 43

   * - Responsabilidad
     - Resultado o siguiente unidad ejecutable
     - Dependencia y límite
   * - Gestión, Dashboard y RTM
     - Acreditar cada denominador contra la bitácora y el control de poblaciones; conciliar oráculos individuales de los próximos requisitos.
     - Único escritor de las fuentes de gestión. Un enlace de alcance no demuestra cobertura. Requiere autoridad y artefacto por oráculo. Portal conserva vínculos agrupados pendientes.
   * - Revisión semántica
     - Agrupar por familia, cotejar preimagen y escribir un dictamen explícito por unidad; avanzar después de audio/reproducción sobre transporte y contratos de sesión.
     - Puede investigar en paralelo en modo lectura. Fusionar el expediente y actualizar la misma fuente de revisión en una sola pasada; no transferir dictamen a un hash cambiado.
   * - Audio y revisión técnica
     - Conciliado el traslado histórico y tres ediciones posteriores. Siguiente frontera: inventario, pista seleccionada y continuidad audible no son lo mismo.
     - Control Git acotado, sin reapertura del traslado ni relajación de BLD07. Los oráculos brs no acreditan señalización efectiva en dispositivo.
   * - D05 y Windows/NTFS
     - Preparado el arnés reproducible; ejecutar sólo tras verificar escritorio conectado, volumen y .NET Framework. Preservar resultados por caso.
     - No se detectó cliente de escritorio conectado. No se ejecuta Installer distribuido. En WinForms/STA quedan callbacks, cierre de handles y recuperación bajo interrupción.
   * - D02/R02 y correlación
     - Mantener diferenciadas la regresión Roku y la relectura de bytes. Siguiente frontera: propietario, SID y época para confirmación tardía bajo runtime real.
     - Sin arranque de servidores o dispositivos externos. La simultaneidad con D05 es admisible con directorios y artefactos separados; aceptación nativa no se infiere.
   * - Perfiles y X02
     - Repetición con Node 22.16.0, npm 10.9.2, brs y BrighterScript; SDK/Roslyn y referencias net48; ILSpy sobre el arnés local. Siguiente paso: conciliar receptores de distribuciones restantes.
     - Ejecución y hashes no sustituyen autorización de consumo, comprobación de firma, licencias ni X02. Cualificación nativa distinta.
   * - Custodia y publicación
     - Antecedente de entrega: Git Gate, árbol limpio, bundle con padre conocido, materialización independiente y verificación del archivo.
     - Antes de contar con Git remoto se serializaba cada lote. Hoy Git y PR revisados son el mecanismo ordinario autorizado; el bundle conserva su función de contingencia cuando falta conectividad autenticada. Library no concede promoción.
   * - Riesgos y cualificación física
     - Vigilar falsos verdes por duplicación, datos congelados o compilados; distinguir reinicio del diario de evidencia de continuidad de pista/sesión.
     - Si no hay hardware autorizado se conserva NOT_RUN. No convertir limitaciones locales en bloqueos de ingeniería independiente.

Responsabilidades recurrentes propuestas
----------------------------------------

* En cada incremento: validar poblaciones y Git Gate, conservar la
  identidad y recuperar el padre; usar el PR adjudicado o, si falta
  conectividad, el bundle de contingencia verificado. No publicar
  fuera de los carriles revisados.
* Al cambiar requisitos, tareas, pruebas o evidencias: auditar el
  diferencial de trazabilidad. Registrar denominador y alcance.
* Al evaluar una dependencia, herramienta o perfil contractual, o recibir
  un hallazgo de compatibilidad: contrastar fuentes oficiales con el
  perfil fijado. No adoptar versiones automáticamente.
* Al confirmar un cambio operativo, actualizar el Dashboard y conservar
  la línea base. Al recibir un resultado auxiliar, cotejar evidencia y
  límites antes de adjudicar. Al terminar una actividad o variar prioridad
  o capacidad, volver a seleccionar trabajo ejecutable.
* Un riesgo nuevo, un prerrequisito satisfecho o un impedimento activa la
  revisión de los elementos enlazados. Conservar responsable, residual y
  condición de cierre. No hay programaciones recurrentes de calendario.
* Al conectar equipo o recibir evidencia nativa: verificar precondiciones
  y reconciliar el acta. Reservar confirmación para una ampliación de
  alcance, una excepción de autoridad o un bloqueo real.

Coordinación conserva las fuentes oficiales, la adjudicación y Git Gate.
Se admiten auxiliares en laboratorios aislados sin restablecer los
Assignments históricos. No se modifica BLD07 ni el libro operativo, no
se realiza push remoto u OTA real y no se infiere cualificación nativa.
Un corte confirmado conserva el comprobante y la próxima actividad
ejecutable, y no equivale a detener el trabajo.

Referencias metodológicas aplicadas: PMBOK octava edición, 4.5.3–4.5.6
y 2.1.6.4/6/7; BABOK v3, 5.1–5.5 y 10.1/2/26/27. Se adapta el
control por evento, el seguimiento individual hasta cierre y la
selección de trabajo al liberar capacidad. El material de referencia
no cambia la autoridad contractual de XPR.
