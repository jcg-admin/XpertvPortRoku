.. _xpr-analysis-capabilities:

=====================
Modelo de capacidades
=====================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Capacidad describe una habilidad del sistema, independiente de la clase que la realiza. Las siguientes capacidades se derivan de las fuentes, no equivalen a aceptación de producto.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - ID candidato
     - Capacidad
     - Evidencia
   * - CAP-01
     - Sesión y renovación
     - :doc:`/analysis/catalog`
   * - CAP-02
     - Navegación y catálogo
     - :doc:`/architecture/flows-detail`
   * - CAP-03
     - Reproducción y recuperación
     - :doc:`/architecture/media`
   * - CAP-04
     - Selección de audio y subtítulos
     - :doc:`/architecture/audio`; :doc:`/requirements/subtitle-contracts`
   * - CAP-05
     - Estimación de duración y seek
     - :doc:`/architecture/duration`
   * - CAP-06
     - Preparación de paquete y destino
     - :doc:`/requirements/installer-contracts`
   * - CAP-07
     - Relevo multimedia opcional
     - :doc:`/architecture/bridge-flow`

La madurez de cada capacidad depende de su contrato y plataforma. No se infiere N4 integral ni N5.

Contraste entre capacidad y valor observado
-----------------------------------------

Para CAP-01 y CAP-03, separa la capacidad recuperada del objetivo
autorizado de operar sin computadora externa. Cuando Dirección informa
una observación, identifica el comportamiento, su fuente y su límite;
confirma la interpretación antes de convertirla en una expectativa.
No conviertas una necesidad inferida en un requisito aprobado.

En CAP-01, una respuesta sintética puede comprobar que se recupera la
consulta vigente; no demuestra una renovación con Portal real. En
CAP-03, imagen, audio y avance en una película sólo acreditan esa
ejecución: no prueban independencia de Bridge, otro recurso ni
recuperación ante un cambio de red. Cuando falte una condición,
distingue una limitación del canal de una condición del entorno o una
brecha de observación. Como siguiente comprobación, relaciona el caso
controlado con el criterio exacto de autonomía, su revisión y el
registro existente; no suma casos locales a la cualificación física.

El contraste toma como referencia el candidato es-MX de BABOK v3:
gobierno e información (§3.3–3.5, pp. 37–47), confirmación y
colaboración (§4.3–4.5, pp. 65–71), estrategia y transición
(§6.1–6.4, pp. 103–124) y evaluación de la solución
(§8.1–8.5, pp. 166–182). Usa el razonamiento y la comunicación
del capítulo 9 y las perspectivas ágil, de TI y de arquitectura
(§11.1, §11.3 y §11.4) como lentes de revisión, no como cambios
de autoridad. El glosario y la correspondencia de técnicas de los
apéndices A y B ayudan a elegir términos y controles; los apéndices
C y D aportan contexto, no compuertas de XPR. Las páginas indicadas
son los inicios de sección consignados en el índice del documento.
