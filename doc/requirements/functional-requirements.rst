.. _xpr-requirements-functional-requirements:

==================================
Requisitos funcionales recuperados
==================================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

Identificadores REC son candidatos de especificación para trazabilidad, no requisitos aprobados ni sustitutos de contratos históricos.

.. list-table::
   :header-rows: 1
   :widths: auto

   * - ID
     - Comportamiento recuperado
     - Origen y verificación
   * - REC-01
     - Conservar página pendiente ante error de catálogo
     - :doc:`/analysis/catalog`; F-01
   * - REC-02
     - Recuperar consulta vigente al renovar sesión
     - :doc:`/analysis/catalog`; F-02
   * - REC-03
     - Distinguir inventario desconocido, vacío y conocido
     - :doc:`/architecture/ts-proxy`; T06/T07 candidato
   * - REC-04
     - No publicar resultado de rango contradictorio
     - :doc:`/architecture/duration`; H04/H12/H13 candidato
   * - REC-05
     - Preservar propietario sucesor ante admisión antigua
     - :doc:`/architecture/session-race`; F04 candidato
   * - REC-06
     - Rechazar actualización sin autoridad vigente
     - :doc:`/architecture/desktop-delta`; D04 candidato

SK05, AT03, AT04 y AS01–AS03 son caracterizaciones que requieren adjudicar expectativas; no se presentan como nuevos requisitos aprobados.

Requisito arquitectónico autorizado del TO-BE
=============================================

**XPR-REQ-TOBE-ROKU-AUTONOMY**: el canal inicializa el acceso técnico
autorizado al proveedor, consulta el catálogo y reproduce contenido
compatible mediante la red disponible en el Roku.
Durante la reproducción no requiere computadora externa, IP privada
fija, Bridge, FFmpeg ni Installer. El registro estructurado
roku-operational-autonomy.json conserva la decisión, sus cinco criterios
y los vínculos con C05 y C06. La autorización no constituye aceptación.

Condiciones de observación en el Modelo B
----------------------------------------

Revisión de fuentes ``bb6163d95589e973b64990cfd47fb166c1a6cde4``.
Los cinco criterios del registro
``doc/project-management/planning/requirements/roku-operational-autonomy.json``
conservan su identidad y autoridad. Los siguientes son vínculos de
verificación, no nuevos criterios ni una adjudicación:

* ``without_computer``: distinguir arranque del anfitrión, carga y
  activación de LibraryRoot, acceso autorizado, catálogo e imagen,
  audio y avance físicos con Desktop apagado.
* ``no_bridge``: una variante compatible no inicia tareas de Bridge ni
  accede a una IP histórica, incluso con preferencia antigua; no
  confundir ese control con decodificación física.
* ``network_and_address_change``: repetir el recorrido en dos redes
  distintas sin IP fija ni reinstalación. No se cubre con un doble.
* ``connectivity_recovery``: perder y recuperar conectividad tanto en
  consulta como en reproducción; preservar dueño vigente y distinguir
  la renovación de sesión de los resultados retirados.
* ``incompatible_content``: seleccionar alternativa compatible cuando
  exista; ante rechazo confirmado de todas las variantes mostrar
  impedimento recuperable. Capacidad desconocida no equivale a rechazo.

La ruta de ejecución experimental en Linux queda excluida de estos
casos nativos. Preparar o verificar un paquete embebido tampoco
demuestra los cinco resultados. La campaña LAB-0010 y su adjudicación
se conservan en :doc:`/quality/recovery-verification`; no se transfiere
aceptación de un laboratorio anterior.

Límite de identidad de producto (Dirección, 30 de diciembre de 2026)
------------------------------------------------------------------

En el TO-BE vigente, el canal no exige login, registro, cuentas
propias, perfiles de usuario ni autenticación adicional. La sesión del proveedor es
un contrato técnico de operación, no identidad humana. Los cinco
criterios históricos mantienen sus IDs y evidencia; UX-01 se
observa por inicialización técnica, disponibilidad y recuperación
de red/proveedor. Para SEC-01, conservar autorización técnica,
privacidad y restricciones parentales sin convertir un ID técnico
en cuenta de usuario.

Progreso, historial, favoritos, ajustes, último canal, caché y
Continuar viendo funcionan sin login. Si falta identificador
verificable, la identidad de persistencia prevista es un contexto
estable de proveedor/configuración; nunca credencial, token,
identificador volátil de sesión ni URL privada. La implementación se comprueba por corte exacto,
contrato, aislamiento y regresión; la persistencia física
requiere evidencia separada. No crear un requisito ni un ID paralelo.

La ausencia de userId no debe impedir las operaciones locales.
Un campo homónimo requerido por un protocolo de proveedor se
evalúa únicamente dentro de esa frontera, no como contrato
de todos los consumidores. La solución vigente es el contexto
local predeterminado; perfiles, preferencias por perfil, infantil,
sincronización y autenticación propia sólo serían evolución
conceptual sujeta a autorización independiente. No introducir
servicios, entidades ni interfaces futuras en la implementación
actual. Véase :doc:`/architecture/roku-task-domains`.

Criterios observables posteriores a LAB-0061
============================================

La observación de Dirección sobre LAB-0061 (2.0.104) y la
directiva de rediseño posterior delimitan los recorridos siguientes.
La falta de resultados efectivos de búsqueda permanece abierta
(P0 CAT-02/03). El corte de inspección de fuentes es
``038f8c27``; no es el corte instalado del laboratorio.
Las etiquetas corresponden a la especificación integral ya
autorizada y a :doc:`/requirements/traceability`. Esta precisión
no crea IDs, cambia prioridades ni acepta resultados.

Búsqueda y catálogo (CAT-02/03, UX-02/05, SEC-01)
-------------------------------------------------

* Desde Buscar, una pantalla propia presenta la consulta, filtros y
  resultados navegables. Una búsqueda de película y una de serie
  conocidas deben recuperar contenido autorizado, mostrarlo y permitir
  abrir la ficha correcta. Verificar tanto textos con acentos como sin
  ellos, y un título inexistente con resultado vacío válido.
* Conservar el texto introducido. El intento normalizado es único y
  únicamente ante los dos grupos válidos vacíos; error, resultado
  parcial, restricción o respuesta de dueño retirado no lo autorizan.
  Distinguir vacío, carga y error; no reemplazar filas válidas por un
  fallo de página. Cancelación, cambio de consulta y retorno deben
  preservar foco y excluir respuestas antiguas.
* El contrato de fuente se observa en SearchScreen, SearchRequestOwner
  y SearchCatalog. Teclado visible, compilación, JSON válido y dobles
  de transporte no acreditan una búsqueda exitosa con el proveedor.

Continuidad de episodios (SER-01/02, RES-01/02, VID-05)
-------------------------------------------------------

* Identificar serie, temporada, episodio y sucesor real admitido.
  Mostrar el capítulo seleccionado, duración y progreso únicamente
  cuando exista evidencia válida; no atribuir una miniatura genérica
  al episodio ni marcarlo Visto sin finalización confirmada.
* Con reproducción automática habilitada, avanzar al sucesor permitido
  al terminar efectivamente el episodio, sin diálogo de confirmación.
  Con la preferencia deshabilitada o cancelación explícita, no iniciar
  reproducción automática. Cuando no exista destino confirmado, no
  inventar episodio ni cambiar temporada a espaldas del usuario.
* La opción manual Continuar de serie debe abrir el episodio identificado
  y respetar el progreso válido; los controles anterior/siguiente deben
  actuar sobre el episodio correcto, no reiniciar ni duplicar un
  reproductor. Comprobar límites de temporada, último episodio, cambio
  de contexto, retorno de detalle y ausencia de audio oculto.
* Los contratos de detalle/episodios en HomeScreen y VodDetailLayout
  distinguen selección, progreso y destino. Verificar en el Roku el
  final natural, la reproducción siguiente y el retorno al foco propio.

Fichas y favoritos (CAT-01, UX-03/04/05, RES-01, SEC-01)
--------------------------------------------------------

* En película, disponer información legible y acciones a la izquierda
  y panorama del título o video retenido a la derecha. Conservar la
  legibilidad sobre arte real; sin panorama, usar una portada válida
  sin estirarla como si fuera panorámica. En serie, mostrar temporadas
  horizontales y tarjetas de episodio; sin miniatura propia usar
  presentación compacta, no fabricar arte. Probar títulos largos,
  sinopsis expandible y navegación completa por mando.
* La estrella de favorito debe distinguir agregado de no agregado y
  tener foco identificable sin texto permanente sobre el arte.
  Activarla agrega o quita el título seleccionado; comprobar el
  resultado en Favoritos, al regresar a la ficha y tras reiniciar.
  Una escritura fallida no debe simular el nuevo estado; las
  restricciones y el aislamiento local permanecen vigentes.
* VodDetailLayout y VodFavorites son fronteras de presentación y de
  operación respectivamente; una estrella dibujada no demuestra
  persistencia ni protección del registro.

Inicio y Ajustes (HOME-01, RES-01, LIVE-01, SET-01/02, UX-02/05)
----------------------------------------------------------------

* Inicio es acceso rápido: banda destacada del título real, Continuar
  viendo horizontal, vistos recientes y favoritos de películas y
  series cuando contienen datos válidos. Mostrar barra proporcional
  sólo con posición y duración confirmadas del mismo título/episodio;
  si falta duración, no inventar un porcentaje. Seleccionar por mando,
  abrir la acción correspondiente y restaurar el elemento exacto.
* El panorama explícito sólo procede de metadatos vinculados al
  contenido y al contexto vigente. Películas y series relacionadas
  o recomendadas necesitan datos reales y autorizados; si no existe
  una fuente comprobada, no simular recomendaciones ni rellenar una
  fila con títulos arbitrarios. Verificar también la experiencia sin
  registros locales y sin requerir cuenta propia.
* HomeOverview proyecta filas reales y progreso, y reutiliza arte
  admitido de la caché de detalle. Esto no demuestra disponibilidad
  de recomendaciones, panorama físico o reanudación visible.
* Ajustes presenta categorías identificables mediante iconos y filas
  separadas de nombre y valor efectivo. Cambiar opciones disponibles,
  incluidas preferencias de reproducción, y comprobar su efecto y
  conservación tras salir y reabrir. Cancelar sin modificar el valor;
  volver al foco anterior. La limpieza de caché es una acción
  explícita y no borra progreso, historial ni favoritos por defecto.
  SettingsScreen y sus colaboradores de navegación/presentación
  conservan esta separación; no atribuir un diagnóstico a red, DNS,
  HTTP o CDN sin observación de esa etapa.

Frontera común de aceptación (QUAL-01)
--------------------------------------

Para cada recorrido registrar revisión exacta, versión de candidato,
modelo y firmware Roku, precondición, acción, resultado y disposición.
Distinguir los dispositivos y variantes autorizadas; comprobar
legibilidad, foco y geometría con mando, imagen en movimiento,
audio audible, subtítulos visibles, persistencia después del reinicio
y recuperación de red cuando sean aplicables. No extrapolar distintos
contenedores, códecs, resoluciones ni firmware por etiquetas de UI.

Las pruebas dirigidas son evidencia técnica para sus casos concretos.
Construcción, admisión, instalación y cualificación física se adjudican
por separado. No se incorpora captura privada, credencial ni URL
firmada en estos criterios. Se conserva LAB-0061 y su evidencia
histórica; la adjudicación de los recorridos posteriores y sus
pendientes pertenece a Calidad y Dirección.
