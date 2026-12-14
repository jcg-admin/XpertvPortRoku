.. _xpr-semantic-baseline:

====================
Línea base semántica
====================

:Estado: candidata, sin migración física ni aprobación independiente.
:Fuente activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Fuente candidata inventariada: ``510cd22fbec4db40d01f155efb8811b284abccc0``.
:Responsabilidad: determinar qué conocimiento existe, dónde está y qué
   falta antes de cambiar su representación.

Población y fronteras
---------------------

La población congelada consta de 83 archivos: 60 RST, 11 PlantUML,
11 SVG y un archivo Python de configuración. Las dos revisiones contienen
las mismas rutas. Cinco RST tienen bytes distintos en el candidato:
``desktop_delta``, ``duration``, ``player_integration``, ``reach`` y
``ts_proxy``. Los 78 restantes conservan su identidad de archivo.
El inventario de encabezados identifica 303 secciones o títulos; sus
localizadores permiten revisar los cortes sin asumir que cada encabezado
representa un producto de trabajo independiente. Las rutas y hashes de
las dos revisiones están en la matriz y en
``research/runs/coord-doc-consolidation/semantic-baseline.json``.

Inventario semántico por familia
--------------------------------

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Familia propuesta
     - Fuentes existentes
     - Disposición y brecha
   * - Negocio y producto
     - :doc:`/business/objectives-detail` y :doc:`/project-management/succession/baseline`
     - O1--O3 son objetivos documentados del proyecto; no existe aquí una
       validación de usuarios o autoridad de modelo comercial. La visión
       y el alcance futuros requieren Dirección.
   * - Análisis
     - :doc:`/architecture/flows-detail`, :doc:`/analysis/catalog`,
       :doc:`/analysis/epochs-detail`, :doc:`/architecture/media`
     - Hay componentes, eventos, capacidades e interacciones; faltan
       modelos de contexto, actores, dominio y comportamiento que separen
       la perspectiva del problema de la implementación.
   * - Requisitos
     - :doc:`/requirements/installer-contracts`, :doc:`/requirements/audio-selection`,
       :doc:`/requirements/subtitle-contracts`, :doc:`/architecture/transports`
     - Contratos recuperados y escenarios comprobables; no un catálogo
       aprobado de requisitos. Separar flujos básicos, alternativos y
       excepciones; enlazar los oráculos.
   * - Arquitectura
     - :doc:`/architecture/structure-detail`, :doc:`/architecture/desktop`,
       :doc:`/architecture/bridge-flow`, :doc:`/architecture/installer-flow`,
       :doc:`/architecture/player-integration`, :doc:`/architecture/upstream`
     - Reconstrucciones estáticas y experimentales. Clasificar original,
       reconstruida, AS-IS y candidata sin promover el objetivo.
   * - Ingeniería
     - :doc:`/engineering/decompilation-detail`, :doc:`/engineering/provenance`,
       :doc:`/engineering/build-engineering`, :doc:`/engineering/toolchain`
     - Métodos, herramientas, procedencia, recetas y dependencias.
       Separar recepción de bytes, admisión y construcción.
   * - Calidad
     - :doc:`/quality/desktop-check`, :doc:`/quality/experiments/lab`,
       :doc:`/quality/experiments/probe`, :doc:`/quality/experiments/windows-hls`
     - Experimentos y pruebas existentes. Construir un modelo de
       verificación con alcance, revisión, oráculo y limitaciones.
   * - Gestión y estándares
     - :doc:`/project-management/dashboard-detail`, :doc:`/standards/governance-detail`,
       :doc:`/standards/workspace-evolution-detail`
     - Autoridades y registros conservados. Diferenciar estado vigente,
       historia, propuesta y aprobación; no sustituir BLD07.
   * - Base de conocimiento
     - :doc:`/project-management/recovery-detail` y habilidades bajo ``.agents/skills/``
     - Recuperar fundamentos y prácticas; no duplicar obligaciones ni
       convertir resultados de ejecución en metodología sin revisión.

Flujos prioritarios y actualización de evidencia
------------------------------------------------

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Flujo / frontera
     - Documento de partida
     - Contratos y estado
   * - PMT, inventario, selección y entrega
     - :doc:`/architecture/ts-proxy`
     - T06/T07, T10, AT05 y AS01--AS03; corrección candidata y
       caracterización con dobles. El diagrama anterior no contiene
       la publicación de la primera PMT válida de cero o una pista.
   * - Seek, generación y campos Task
     - :doc:`/architecture/player-integration`
     - SK01--SK05, AT01--AT04, AS04; ocho conformes y seis
       caracterizaciones en la población completa SK/AT/AS.
       No se acredita atomicidad nativa ni se cambia interfaz.
   * - Rangos, identidad de entidad y duración
     - :doc:`/architecture/duration`
     - H04/H12/H13 corregidos en el candidato; H11 no recupera
       cabeceras colapsadas. Continuidad PTS pendiente.
   * - Sesión y propiedad Bridge
     - :doc:`/architecture/bridge-flow`, :doc:`/architecture/session-race`
     - F04 inc-0014 cualificado y candidato. La respuesta legacy tardía
       de inc-0015 se conserva como resultado reportado, no reproducido.
   * - Admisión de actualización
     - :doc:`/architecture/installer-flow`, :doc:`/architecture/desktop-delta`
     - D04 inc-0014 candidato; inc-0015 reporta invalidez posterior
       a escritura provisional y un byte sobrante DEFLATE. El bundle
       permanece privado. OTA real y autoridad productiva no acreditadas.
   * - Admisión y aprovisionamiento
     - :doc:`/engineering/operational-profiles`, :doc:`/engineering/package-admission`
     - AP01--AP05; caracterizaciones inc-0013 de W03 y parche
       verificado en copia aislada, no aplicado a la revisión candidata.

Las evidencias reproducidas de Roku están en
``.agents/workspace/playback-lifecycle/runs/playback-contracts-inc-0016/qualification-results.json``; las de Build
están en ``.agents/workspace/build-engineering/runs/provisioning-inc-0013/activities.json`` y sus contratos.
Los documentos externos de Desktop están preservados en
``research/runs/coord-doc-consolidation/``; no sustituyen el bundle.

La :doc:`matriz de disposición <document-disposition>` es la vista
navegable del inventario. La coincidencia de rutas y hashes no prueba
cobertura semántica exhaustiva; las secciones, nuevos modelos y destinos
son propuestas de trabajo. No se inicia el traslado físico.

La revisión de navegación detectó dos confirmaciones históricas X01
fuera del índice. Se añadieron sus enlaces en el candidato, sin modificar
su contenido ni habilitar X01.
