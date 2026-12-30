.. _xpr-architecture-target-architecture-and-evolution:

==================================
Evolución arquitectónica candidata
==================================

:Estado: Antecedentes candidatos y frontera de distribución vigente;
         no constituye aceptación física de producto.
:Base histórica: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Esta página conserva diferencias candidatas de las revisiones que
identifica. La propuesta histórica no se traslada al AS-IS por
analogía. El alcance vigente se distingue a continuación del baseline
histórico de :doc:`as-is-code-baseline`; el Modelo B ya no es sólo
una posibilidad futura.

Alcance vigente de distribución
-------------------------------

El ZIP Roku-only es el producto principal. La carga, el reemplazo y la
reversión de un ZIP verificado se prevén manualmente con el instalador
oficial de desarrollo de Roku. Bridge Desktop es opcional y no condiciona
el funcionamiento autónomo. El Installer Desktop y OTA se conservan sólo
como antecedentes y no son obligaciones de entrega. Este alcance no acepta
los candidatos históricos de abajo. Consulta :doc:`/engineering/build`
para las puertas de construcción y cualificación.

Modelo B materializado
~~~~~~~~~~~~~~~~~~~~~~

En la revisión pública ``b0e795fb116aea3a925568d4cae37710772b8616``,
la aplicación anfitriona y la biblioteca funcional poseen manifiestos
propios en ``xupertv-app/src/`` y ``xupertv-lib/src/``. La biblioteca
provee ``XuperTVLib``. El anfitrión crea ``BootstrapScene``, cuyo
``ComponentLibrary`` carga exclusivamente ``pkg:/lib/xupertv-lib.zip``.
Tras observar ``loadStatus=ready`` crea ``XuperTVLib:LibraryRoot``
y solicita su activación; existen plazos y validación del dueño de
los eventos. No es una descarga obligatoria ni una composición plana.

La receta interna ``build/ci/embedded_library_build.sh`` genera y
coteja el archivo independiente bajo la admisión supervisada exacta.
La receta exterior ``build/ci/embedded_host_build.sh`` verifica el
contrato exterior, la procedencia y los bytes de la biblioteca interna,
compone el anfitrión y vuelve a inspeccionar los inventarios y el ZIP
canónico antes de exponer un único instalable. El contrato exterior no
se concede a sí mismo por el resultado interno. La verificación de
fuentes y la proyección plana de caracterización no son estas fases.
El manual :doc:`/engineering/ci-cd` conserva las recetas y resultados
privados por corte: no se deduce ejecución en dispositivo, instalación
o publicación estable de la implementación de las recetas ni del ZIP.

Candidatos históricos
---------------------

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Cambio
     - Perspectiva
     - Resultado y límite
   * - T06/T07
     - Candidato W01 inc-0015
     - Primera PMT válida publica cero/una/múltiples pistas; T10 no acredita entrega
   * - H04/H12/H13
     - Candidato W01 inc-0015
     - Rechaza ETag contradictorios visibles; H11 no recupera colapsos
   * - SK/AT/AS
     - Caracterización W01 inc-0016
     - 58 observaciones; no cambia políticas ni interfaces
   * - D04/F04
     - Candidato W02 inc-0014
     - Validación de paquete con autoridad de prueba y control de época legacy
   * - D04 adicional
     - Reportado W02 inc-0015
     - Limpieza de provisional; fuente no recibida
   * - AP/X02
     - Candidato experimental W03 inc-0013
     - Parche de tres fuentes no aplicado; esquema de permisos pendiente

Se conservan las fuentes y pruebas originales. La propuesta histórica
reservaba a Dirección toda adjudicación de objetivo, integración o
promoción; esta reserva no describe la integración continua vigente.
Los controles actuales de integración y las admisiones privadas se
rigen por :doc:`/engineering/ci-cd`; instalación física y promoción
estable conservan sus autorizaciones independientes. Véase
:doc:`/quality/qualification-register`.

Fuentes PlantUML candidatas: ``diagrams/ts-inventory-candidate.puml`` y ``diagrams/legacy-admission-candidate.puml``. Render pendiente; no sustituyen las figuras históricas.

Fuentes PlantUML pendientes de render: ``diagrams/etag-candidate.puml``, ``diagrams/update-admission-candidate.puml``.

La situación de cada corrección debe verificarse contra la revisión
que se documenta; no se extrapola su cualificación al AS-IS actual.

Fronteras de la refactorización Roku
-----------------------------------

Esta sección histórica toma como punto de inspección local
``d3b2a314a1a1c7da3c710245981a27cb159142fb``. Los nombres de rutas
reflejan esa revisión, no el árbol actual de la biblioteca. Los nombres de la
primera columna describen responsabilidades. No prescriben archivos nuevos
ni sustituyen las interfaces que ya funcionan.

El contraste se apoya en el :doc:`/engineering/multiplatform-reference-custody`
y su inventario de cinco originales. webOS es la primera referencia para
comparar qué hace el cliente y qué delega durante la resolución de VOD.
Hisense sirve para estudiar la separación entre catálogo y procesamiento
multimedia. Windows sirve para contrastar contratos de transporte; una ruta
TS no identifica el códec efectivo. Jixen orienta el estudio de interacción
en TV, pero el contraste versionado de Jixen sólo acredita su lógica de
proveedor y selección TS/MP4, no su foco ni navegación. macOS es un contraste
complementario de selección. No se importan configuraciones, identificadores,
código, dependencias, direcciones ni recursos de los clientes de referencia.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Responsabilidad
     - Dueño en el corte histórico
     - Frontera que se debe preservar o verificar
   * - ``ProviderConfig``
     - ``PortalSessionState.brs`` carga la configuración;
       ``PortalRouting.brs`` selecciona sólo destinos admitidos.
     - La planificación recibe configuración y preferencia; una lista vacía
       explícita no reactiva las rutas por omisión.
   * - ``PortalClient``
     - ``PortalApi.brs`` crea y decodifica operaciones;
       ``PortalRequestTask.brs`` ejecuta los intentos.
     - El transporte devuelve un resultado o error, no cambia catálogo ni
       reproductor. Cada intento conserva puerto, plazo y dueño.
   * - ``CatalogService``
     - ``HomeScreen.brs`` posee solicitudes y foco;
       ``VodCatalogPageData.brs`` transforma páginas y
       ``CatalogViewport.brs`` calcula la ventana visible.
     - Admisión y paginación no deciden foco. Un resultado inválido no
       borra filas existentes; sólo el dueño vigente actualiza el catálogo.
   * - ``StreamResolver``
     - ``VideoPlayer.TryStartVod`` prepara candidatos;
       ``VodSourceProbe.brs`` y ``VodProbeTask`` eligen y transfieren la fuente.
     - Entregar al reproductor sólo una fuente del intento vigente, con su
       formato y contexto. No marcar reproducción por el resultado de la sonda.
   * - ``CodecProbeTask``
     - ``components/Tasks/CodecProbeTask.brs`` recoge señales de formato y
       compatibilidad.
     - Distinguir una contradicción o evidencia insuficiente de una
       incompatibilidad confirmada. El metadato no acredita decodificación.
   * - ``ManifestProxy``
     - ``components/Tasks/ManifestProxy.brs`` interviene en las listas HLS
       que requieren adaptación.
     - Mantener la ruta nativa cuando no se necesita adaptación; una lista
       servida no significa que ``Video`` la haya reproducido.
   * - ``VideoPlayer``
     - ``PlayUrl`` entrega el contenido al nodo nativo y ``OnVideoState``
       acepta eventos del dueño vigente.
     - Separar instalación de fuente, buffering, estado ``playing`` y
       confirmación física de imagen o audio.
   * - ``NetworkDiagnostics``
     - ``SettingsScreen.brs`` y ``SettingsConnectionPresentation.brs``
       proyectan el estado guardado de conectividad.
     - Sólo mostrar señales observadas. Una conexión general no acredita
       DNS, Portal, CDN o reproducción y no debe iniciar una renovación.

Comprobación local de la frontera VOD
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Se repitieron cuatro controles dirigidos en el corte de inspección: entrega
desde Portal (10), error antes de instalar fuente (4), entrega directa a
``Video`` (8) y plazos del intento instalado (10). Son aserciones del
intérprete con dobles, separadas de las regresiones generales y de C06.

Para una prueba posterior, la cadena debe distinguir tres resultados:
sin fuente y sin orden ``play``; fuente entregada y orden emitida pero sin
``playing`` vigente; y ``playing`` del dueño vigente. Los plazos de Portal y
del reproductor no se intercambian. La última etapa tampoco acredita por
sí sola primer cuadro ni audio físico. Véase
:doc:`/quality/recovery-verification` para el procedimiento y su límite.

Vista Inicio de filas simultáneas
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Diseño propuesto para HOME-01, posterior al corte de integración en curso.
No constituye evidencia de implementación del muro, cualificación física
ni un nuevo criterio autónomo de admisión del laboratorio.

``HomeScreen`` conserva la propiedad de las filas, su foco y el origen de
navegación. Un colaborador de presentación cohesionado podrá proyectar
las siguientes filas a partir de los consumidores productivos existentes:

* ``HomeContinueWatchingRows``: posiciones efectivas y pares de identidad
  título/temporada admitidos, sin porcentajes o estados inferidos.
* ``HomeRecentWatchingRows``: historial VOD en el ámbito vigente.
* ``FavoriteVodRows``: películas y series separadas, con sus claves
  tipadas y las restricciones existentes.
* ``HomeRecentLiveRows``: canales efectivamente confirmados por el
  propietario Live, nunca intentos de reproducción ni registros legados
  ambiguos.

Se omiten filas vacías. Sin datos locales admitidos, se conserva el
recorrido real Explorar catálogo. No se infieren popularidad, novedades,
recomendaciones ni categorías remotas; estas filas sólo se incorporarán
si el proveedor entrega información verificable. No se solicitan páginas
remotas adicionales sólo para poblar la vista.

La composición propuesta muestra hasta dos filas simultáneas, cada una
con hasta cinco tarjetas visibles y una ventana horizontal desplazable.
El límite de diez referencias visibles debe reconciliarse con el
presupuesto de propietarios de imágenes vigente; no acredita una caché
binaria ni elimina solicitudes HTTP. En el espacio de coordenadas FHD
de Inicio, la región de contenido comienza en el x definido por el menú
lateral y el y definido por la cabecera. Una ventana de fila de
aproximadamente 300 píxeles permite cabecera, tarjeta, etiqueta y margen
sin recortes; la medida efectiva deberá derivarse del contenedor
disponible, incluida la variante de menú compacto. Se reutiliza
``FocusFrame`` rectangular azul, sólo en la tarjeta enfocada. La
proyección de ilustraciones prioriza fuentes panorámicas explícitas y
preserva proporción en la alternativa de retrato.

La propiedad del foco se representa por tipo de fila e identidad
estable de la tarjeta, no por índice global. Desplazarse entre filas
restaura la última identidad seleccionada cuando continúa admitida;
izquierda y derecha no saltan de fila ni inician reproducciones.
Si desaparece la selección, la recuperación elige una posición vecina
dentro de la fila admitida, o la siguiente fila visible; nunca inicia
contenido de forma implícita.

OK vuelve a resolver el descriptor bajo el ámbito vigente y usa la ruta
de la colección real, en lugar de introducir una segunda implementación
de reproducción o detalle. Un origen de retorno acotado conserva fila,
clave seleccionada y desplazamiento. El propietario se retira si cambia
el ámbito o la sección. Al cerrar verdaderamente una ficha o reproducción
Live directa, se restaura el origen válido; la pausa retenida entre
minirreproductor y pantalla completa no se interpreta como salida final.
Las acciones contextuales reutilizan los contratos de la colección
seleccionada y no presentan botones que carezcan de implementación.

La implementación requerirá pruebas RED/GREEN de los renderizadores y
sus consumidores productivos antes de aceptar este diseño: coexistencia
de filas reales y ocultamiento de vacías, claves homónimas con padres
diferentes, estado de almacenamiento incierto, retiro de ámbito, foco y
desplazamiento entre ventanas, imágenes limitadas y retiros de sus
propietarios, apertura explícita de ficha o canal, retorno desde detalle,
reproductor y Ajustes, y modificación de favoritos/historial sin dejar
tarjetas huérfanas. Las pruebas de geometría sintética no sustituyen la
comparación física HD/FHD con el mando.

La implementación candidata usa una sola lectura del historial para
componer las colecciones, dos filas y cinco tarjetas visibles por fila,
y revalida únicamente la colección elegida antes de entregarla a su
ruta existente. Respeta el filtro VOD seleccionado por el usuario sin
aplicarlo a Live ni sustituir la evaluación nativa del reproductor.
Los controles dirigidos separan composición y mando (17), retorno
efectivo de ficha (3), lectura y selección (2), y filtro (2).
No representan una medición de almacenamiento o latencia física ni
aceptación de una campaña Roku. La integración y la cualificación
posteriores deberán confirmar estos resultados en el corte combinado.
