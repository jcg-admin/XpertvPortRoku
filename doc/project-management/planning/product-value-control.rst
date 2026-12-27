====================================
XPR-COORD-PRODUCT-VALUE-0001
====================================

:Versión: 1.0.0
:Emisor: XPR-COORD-01
:Ámbito: XPR-W01-A0001, XPR-W02-A0001, XPR-W03-A0001 y Coordinación.
:Referencia: 9c74fbca5a483b7c02d4a5709d0cc9e9760de469.
:Estado: directriz operativa correctiva; sin promoción institucional.

Propósito
=========

El objetivo de XpertvPortRoku es obtener el producto Roku-only,
instalable mediante Developer Mode, a partir de la comprensión del
producto original. Desktop Engineering caracteriza Bridge e Installer
para identificar responsabilidades que se deben conservar, sustituir o
retirar. El AS-IS no debe confundirse con el TO-BE. C04 sigue pendiente;
no se autoriza anticipar su adjudicación ni modificar producción.

Python y las herramientas de investigación son medios, no productos
objetivo. Se conserva todo el código auxiliar y la evidencia ya
versionados. La preparación de adaptaciones sucesoras sigue siendo una
posibilidad técnica, pero deja de ser un entregable obligatorio o una
actividad automática por cada dependencia histórica. No se requiere
crear otro lector, modelo, fixture sintético, catálogo, sucesor o prueba
si los productos existentes resuelven la necesidad. La norma de calidad
sigue vigente para código que deba mantenerse; no obliga a refactorizar
herramientas históricas por estilo cuando no aportan valor al producto.

Criterio de decisión
====================

Antes de abrir una actividad, identificar la capacidad del producto,
requisito o riesgo concreto que resolverá; la evidencia existente;
la decisión que permitirá tomar y el criterio de aceptación. Priorizar
la reutilización, la revisión directa de las fuentes y herramientas
existentes, y la actualización de documentos RST y PlantUML existentes.
Los auxiliares locales imprescindibles pueden utilizarse dentro de la
autoridad vigente, pero no se convierten en entregables permanentes.
Una nueva herramienta Python compartida requiere necesidad demostrada,
revisión de alternativas existentes y autorización específica de
Dirección. No se sustituye una obligación nativa o de aprobación por
otra campaña sintética. Si falta autoridad, conservar una decisión
concreta; no abrir una cadena indefinida de tareas auxiliares.

Worker-01: corrección de ASIS-0007
==================================

Esta sección prevalece sobre las obligaciones de crear nuevos módulos
Python del despacho XPR-COORD-W01-ASIS-0007 v1.0.0. Se conservan el
contrato original, sus hashes, el padre inc-0026 y su referencia
congelada. Se conservan los identificadores R01-08, R02-08 y R05-08;
se sustituyen sus entregables obligatorios de implementación auxiliar
por contribuciones directas a la suficiencia AS-IS y transición:

* R01-08: relacionar las evidencias HLS y multimedia existentes con
  ManifestProxy, VideoPlayer y las fuentes efectivas que intervienen en
  el ciclo de reproducción. Disponer qué contrato del producto debe
  preservarse, qué hallazgo es sólo una hipótesis y qué prueba nativa
  sigue pendiente. Actualizar media.rst o la vista pertinente sólo si
  existe una brecha concreta. No implementar media_input_resolution.py.
* R02-08: conciliar la causalidad de sesiones, SID, callbacks y
  finalización con BridgeTask y los consumidores BrightScript reales.
  Identificar las obligaciones que actualmente dependen de Bridge y
  deben conservarse o sustituirse en Roku-only. Usar session-race.rst,
  bridge-flow.rst y las vistas existentes. No implementar
  prepare_runtime_at_explicit_root.py.
* R05-08: conciliar inventario, selección y continuidad de audio con
  TsAudioProxy, CodecProbeTask y las fuentes reales pertinentes.
  Distinguir las obligaciones dependientes de FFmpeg/Bridge de las que
  pueden adjudicarse en Roku. Actualizar audio.rst y vistas existentes
  si procede. No implementar inspect_audio_transition_with_explicit_inputs.py.

Los nombres de componentes anteriores son puntos de partida de revisión,
no afirmaciones de que implementen por sí solos todos los contratos.
Vincular cualquier afirmación a fuente, revisión y evidencia auténticas.
Los cinco catálogos, los seis expedientes y las 18 disposiciones
recibidos son entradas; no repetir su generación. R01-A, R02-A y R05-A
quedan como adaptaciones posibles, no asignaciones de desarrollo Python.
R01-B, R03-A y R04-A siguen bajo Coordinación. Mantener los seis renombres
candidatos, las 80 remisiones y las restricciones de publicación.

Worker-02: ajuste de ASIS-0008
==============================

Conservar todo avance efectivo realizado. D01-09 deja de exigir un nuevo
lector manifest_locator_resolution.py y su suite test_locator_resolution.py
como productos permanentes. Usar los 145 localizadores existentes y
registrar sólo las obligaciones que afectan una decisión del producto.
D02-09 y D03-09 no deben ampliar topologías Python por sí mismas:
reutilizar las composiciones existentes si son necesarias para comprobar
una interfaz real. Priorizar la conciliación de comportamiento de
XuperTvBridge.cs y XuperTvInstaller.cs, dependencias efectivas, funciones
que Roku-only debe conservar/sustituir y límites de equivalencia. No
repetir los 60 expedientes ni las 33 rutas bajo Coordinación. No iniciar
trabajo auxiliar adicional en D04/D05. Si una herramienta ya fue creada,
preservarla sin reescribir la genealogía ni declararla producto aprobado.

Worker-03: ajuste del complemento ASIS-0006
===========================================

La instrucción XPR-COORD-W03-ASIS-0006-COMPLEMENT-0001 conserva su
recepción y preflight. Se difiere la generación de nuevas versiones
exclusivamente para corregir 23 líneas largas o nombres de sucesores
históricos. Conservar las tres propuestas existentes y las deficiencias
registradas como deuda técnica condicionada al uso futuro. Q01 y Q02
no se declaran terminadas automáticamente; Q03 conserva awaiting_review.
No repetir los 219 registros ni las ocho decisiones. Concentrar las
actividades viables en reproducibilidad del producto instalable,
identidades de entradas y salidas, dependencias indispensables para
construcción, y la delimitación entre aprovisionamiento documental y
construcción del paquete Roku. Usar los documentos y evidencias ya
existentes. X02 permanece exclusivamente bajo Coordinación. No se
concede permiso de adquisición, instalación, ejecución o build.

Coordinación
============

Priorizar C01-C04: adjudicar las decisiones acumuladas, resolver la
admisión y la migración de research sin exigir la reparación de toda
herramienta histórica, cerrar las brechas de las nueve vistas AS-IS,
identificar criterios de aceptación del producto y preparar la decisión
sobre suficiencia. Un archivo histórico puede preservarse como evidencia
no ejecutable con localizador Git; no exige un sucesor funcional sólo
porque cambie de directorio. C05 y C06 siguen condicionadas por C04.
No se declara Modular Monolith aprobado sin evidencia.

Mantener los Assignment Contracts, Ownership, identidades, genealogías,
Execution States históricos, BLD07, autoridad institucional coord-0031,
X01 deshabilitada, X02 abierta y X03 abierta. No se activa ninguna política,
no se autoriza retiro institucional, ejecución reservada, build,
instalación, OTA, conexiones externas o promoción. Se conservan las
restricciones de los despachos originales no afectadas por este control.

Entrega mínima
==============

No generar una nueva capa de catálogos ni expedientes para reportar esta
corrección. Usar los formatos de entrega y custodia vigentes, con el
impacto documental mínimo necesario, fuentes exactas, resultados
materiales y obligaciones pendientes. Conservar los contratos originales
sin reescritura y citar este control en el resultado. No repetir
preflight ya acreditado si las identidades permanecen intactas. No
considerar cantidad de código Python, pruebas, archivos o tareas como
medida de avance funcional. No establecer STOP general.

Decisión TO-BE: autonomía de red del canal
==========================================

Dirección autorizó XPR-REQ-TOBE-ROKU-AUTONOMY el 25 de diciembre de 2026.
Complementa el diseño adjudicado de C05 y se implementa y verifica en
C06; no modifica los resultados históricos descritos arriba.

El dispositivo usa la red disponible. El canal autentica ante destinos
autorizados, carga el catálogo y elige un stream que pueda reproducir
directamente. Ante un cambio de red o dirección, vuelve a resolver y
recupera la sesión que corresponda. Si el códec no es compatible,
intenta una variante compatible o informa el impedimento, sin exigir
un transcodificador externo.

Loopback y LAN suministran respuestas y medios sintéticos. La IP
privada del anfitrión de laboratorio no se incorpora al TO-BE. La
instalación inicial por Developer Mode y los servicios de origen no
equivalen a una dependencia de PC durante la reproducción. Se preserva
la ruta AS-IS. El arranque productivo aislado y la validación física
tienen puertas independientes; no se usa OTA real.

Matriz P0 de autonomía: alcance de la verificación
-------------------------------------------------

Obligatorias para el flujo completo son la conectividad del Roku, el acceso
autorizado al Portal y la disponibilidad del origen multimedia. Bridge,
FFmpeg externo, Installer y Windows no son requisitos de la ruta compatible.
La composición común conserva Bridge como opción explícita; la propia
Roku-only reemplaza su fábrica por una que no construye tareas. El proxy TS
para casos de audio es código Roku en loopback, no un servidor de escritorio.
Ni una dirección privada de ejemplo ni los medios de prueba constituyen
configuración o dependencia productiva.

La documentación de Roku sobre `reproducción Video
<https://developer.roku.com/dev/docs/playing-videos>`_ y
`especificaciones multimedia <https://developer.roku.com/dev/docs/media>`_
distingue el contenedor, las pistas, el protocolo y la capacidad efectiva.
`ifDeviceInfo <https://developer.roku.com/dev/docs/ifdeviceinfo>`_ distingue
el soporte declarado de un formato y el estado de Internet en caché.
El VOD de las referencias multiplataforma declara MP4 o TS y el Vivo se
ofrece como HLS; que una referencia haga remux o recodifique audio fuera
de Roku no lo convierte en requisito del canal.

La copia ``Library/Roku/References/dev-doc-v2.0.tar.gz`` se cotejó con
la especificación vigente (SHA-256
``aefa38bf32fe14e05dc840d79e8945ba846eb3bf3a34fcc23cc44bd645cf4aa2``).
El archivo histórico ``docs/SPECIFICATIONS/media/index.md`` separa
contenedor, protocolo y códecs. La referencia `Content metadata
<https://developer.roku.com/dev/docs/content-metadata>`_ establece que
``StreamFormat=mp4`` acepta MP4, MOV y M4V. HLS con segmentos TS no
equivale a un archivo TS progresivo. Para HLS/fMP4, el perfil y la
organización CMAF también importan; un fixture fMP4 local no garantiza
todas las variantes del formato. Roku documenta HEVC en equipos con
capacidad 4K y AV1 para DASH, no para cualquier origen. AVC con AAC
estéreo es el control de referencia, no una promesa de decodificación.
``CanDecodeVideo`` no sustituye la verificación de audio, subtítulos,
perfiles ni eventos efectivos del nodo ``Video``.

.. list-table::
   :header-rows: 1
   :widths: 27 39 34

   * - Escenario
     - Evidencia local
     - Criterio aún pendiente
   * - Bridge no instalado
     - La composición Roku-only ejecuta los callbacks reales sin crear
       tareas Bridge y conserva la posición solicitada.
     - Arranque, pista, primer cuadro y continuidad en Roku con medios
       independientes y computadora apagada.
   * - Bridge detenido o computadora inaccesible
     - La política real de VOD prioriza compatible, luego desconocido.
       Un host guardado no antepone el helper a esas variantes. STOP exige
       host y SID originales; sin datos completos sólo retira localmente.
     - Probar servicio detenido y preferencia obsoleta con instrumentación
       que confirme ausencia de solicitudes a la computadora.
   * - Cambio de red o dirección IP
     - Ajustes no repinta estando oculto y al reabrir lee una vez el nuevo
       estado guardado por Roku, con doble. El evento de
       `roDeviceInfo <https://developer.roku.com/dev/docs/rodeviceinfoevent>`_
       refleja enlace o acceso a servicios de Roku, no a Portal o CDN.
     - Cambio real de red/IP y recuperación de cada servicio por separado,
       incluso cuando los indicadores de Roku no cambian.
   * - DirectPlay compatible
     - HLS y MP4 se entregan al nodo Video con su formato, contexto
       independiente y orden de arranque con dobles. MOV recibe la
       indicación MP4 y conserva la URL. Cuatro medios sintéticos (MP4,
       TS progresivo, HLS/TS y HLS/fMP4) pasan por HTTP local y FFmpeg del
       arnés, no del producto ni del dispositivo.
     - Decodificar AVC/AAC, alternativas disponibles, audio y subtítulos
       en el dispositivo; una orden play no demuestra reproducción.
   * - Interrupción y recuperación
     - Los controles del reproductor, catálogos y callbacks prueban
       límites específicos; HTTP de loopback acredita transferencia.
       En Vivo el proxy retirado no reabre la fuente anterior una vez
       elegido el reemplazo directo. Una lista maestra con variantes
       I-frame se distingue de una lista multimedia I-frames-only
       (`RFC 8216 <https://www.rfc-editor.org/rfc/rfc8216.html>`_).
     - Confirmar reproducción real de variantes normales y continuidad
       al recuperar origen y Portal en distinto orden, sin Desktop.
   * - Formato incompatible sin Bridge
     - La selección manual no retira la fuente que funciona y muestra el
       códec incompatible. Lo desconocido no se declara compatible.
     - Aviso y continuidad observados en Roku, con un formato realmente
       incompatible y una fuente compatible de control.
   * - Navegación y persistencia
     - Historial local descarta filas malformadas y conserva las válidas
       y su orden con un doble del registro. Búsqueda conserva los
       grupos válidos, distingue listas malformadas de un resultado
       vacío y conserva la exclusión parental. Una respuesta malformada
       de Vivo libera el panel en espera sin deshacerse de filas válidas
       ni sobrescribir la caché.
     - Navegación, favoritos e historial tras cierre y reapertura
       físicos, sin servicio Desktop.

Los controles portables C#5 y el preflight net48 pertenecen al complemento,
no a la cualificación física del canal. Ningún escenario local cambia
`native=NOT_RUN` ni acredita la admisión de construcción.
