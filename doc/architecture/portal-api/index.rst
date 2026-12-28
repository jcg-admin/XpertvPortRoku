Portal API, External Services and Session Lifecycle
===================================================

:Estado: AS-IS recuperado y obligaciones candidatas; sin aprobación productiva.
:Responsable: XPR-COORD-01.
:Fuente congelada: ``ecbfdcffce8c2dc768519044351fabb5b9b2e40a``.

Línea NET-01–NET-09 de Coordinación. No amplía Assignments ni Ownership.
Separa el Portal de control, OTA del kit, resolución SLB, medios/CDN, imágenes,
sondas y Bridge local. Los hosts del fallback no constituyen un inventario
operativo completo. Ninguna conexión externa fue efectuada.

.. toctree::
   :maxdepth: 1

   external-destinations
   configuration
   host-selection
   ota-session
   diagrams

Vistas relacionadas: :doc:`/analysis/portal-operations`,
:doc:`/analysis/portal-session`, :doc:`/requirements/portal-trust`,
:doc:`/quality/portal-contracts`. Se preservan :doc:`/architecture/network`,
:doc:`/architecture/ota` y :doc:`/architecture/transports` como antecedentes.
El inventario verificable y la matriz de control se encuentran en
``.agents/workspace/portal-api/runs/coord-portal-consolidation/``. Las decisiones institucionales
sobre seguridad, protocolos, restauración y autorización siguen reservadas.

Evolución 0.2.0
----------------

Las siete obligaciones de evolución pertenecen a XPR-COORD-01.
Se amplían las caracterizaciones de NET-02/04/05/06/07/08 y la procedencia
NET-01, con NET-09 actualizado en fuente. La matriz de control versionada
se conserva en ``.agents/workspace/portal-api/runs/coord-portal-evolution``. No hay despachos
nuevos, cambios de producto ni nueva autoridad; las obligaciones
SEM-01–SEM-05 se concilian en versión 0.3.0 y permanecen abiertas.


Servicio compartido y contratos vigentes
----------------------------------------

Este corte de lectura se refiere a ``7f0ce7b06f00a1c729ff73c5db91bdf39f7e7e24``.
Es adicional a la fuente histórica de esta página. Se verificaron las
cargas XML y las llamadas BrightScript; no se contactó al Portal.

* **Routing.** ``PortalRouting.brs`` valida el conjunto permitido y
  su orden. ``Api_PlanPortalUrls`` admite configuración y preferencia
  explícitas; ``Api_BuildPortalUrls`` adapta la preferencia guardada.
  ``Api_PortalHosts`` aún consulta ``v4a21`` si no recibe configuración.
  Una lista explícitamente vacía no habilita destinos predeterminados
  ni recupera un origen excluido.
* **API y transporte.** ``PortalApi.brs`` ofrece ``Api_OpTask`` y
  ``Api_ParseOp`` a consumidores de SceneGraph. El primero compone la
  solicitud y devuelve una tarea o ``invalid``. La tarea ``PortalRequestTask``
  posee la transferencia y su puerto privado por intento; carga
  ``PortalRequestCandidates``, ``PortalAttemptBudget`` y
  ``PortalResponsePolicy`` por su XML. Proyecta ``rawResp`` o ``error``
  para que el consumidor valide dueño y generación. La segunda función
  valida el código de aplicación, entrega datos o ``invalid`` y puede
  notificar al dueño de renovación por ``sessionStale``.
* **Sesión e identidad.** ``PortalSessionState.brs`` posee lectura de
  configuración autorizada, caché del contexto, persistencia de sesión,
  preparación de la solicitud y clasificación de renovación. La caché
  depende del ``m`` que carga el script; no es un singleton compartido.
  ``PortalIdentityHelpers.brs`` aporta auxiliares de identidad a sesión
  y cabeceras. Esto no concede acceso al contenido ni cambia su
  autorización o protección.

Consumidores comprobados
~~~~~~~~~~~~~~~~~~~~~~~~~

* **VideoPlayer:** ``OnVodContentSet`` y ``OnChannelCodeSet`` crean tareas
  de resolución y licencia; ``OnVodSlbResp``, ``OnVodLicResp``, ``OnSlbResp``
  y ``OnLicResp`` interpretan respuestas. ``TryStartVod`` y
  ``BuildStreamRequests`` todavía consultan contexto y auxiliares
  directamente. La selección, autonomía y política de Bridge quedan
  bajo el dueño de reproducción.
* **HomeScreen:** categorías, páginas VOD, ítems, ficha, temporadas
  y episodios usan tareas y parseo; ``SearchCatalog.brs`` comparte esta
  composición desde el XML de HomeScreen. ``LiveProviderId`` lee la
  sesión vigente. HomeScreen establece propiedad/cancelación de
  sus tareas y del foco; no la cede al servicio.
* **MainScene:** ``OnSessionStale`` coordina el ciclo
  ``RegisterAccount`` → ``OnRenewSnToken`` → ``OnRenewActive``;
  persiste la sesión sólo en la etapa válida. La escena conserva
  registro, activación, temporizador y transición de interfaz.
* **CodecProbeTask:** carga los cuatro scripts de Portal, pero
  ``ProbeOp`` usa las entradas de solicitud/rutas/cabeceras con su
  propia espera y selección. Los dos lanzamientos comprobados
  pertenecen a HomeScreen. No equiparar su contrato con la tarea
  interactiva ni transferir evidencia entre ambos.
* **Settings y Debug:** ``SettingsScreen.xml`` no carga estos scripts:
  su instantánea de conectividad no observa Portal, DNS, medios ni
  licencia. ``DebugScreen.xml`` sí carga los cuatro y ``Fill`` consulta
  contexto; las acciones de diagnóstico pasan por MainScene.

Ciclos y próxima separación
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Hay dos acoplamientos diferentes. La **dependencia de símbolos** es
bidireccional: ``PortalApi`` llama sesión/configuración/preparación/
renovación, mientras ``PortalSessionState`` usa ``JsonEsc`` y
``CoerceInteger``, definidos en ``PortalApi``. ``PortalRouting`` depende
del acceso a configuración y de la preferencia guardada; no se
observó una llamada inversa de ``PortalSessionState`` a Routing.
La carga conjunta de los XML no prueba por sí sola otro ciclo.

El **bucle de ejecución** es deliberado: MainScene o un consumidor
inicia y analiza una respuesta; el parser puede señalar ``sessionStale``;
MainScene decide si inicia registro y encadena activación. La
notificación respeta el contexto adjunto y el intervalo vigente.
No es una segunda capa de reintento de transporte.

1. Primero caracterizar los auxiliares de formato usados en ambas
   direcciones con entradas sintéticas y comparar salida exacta,
   incluido escape y entero. Sólo entonces evaluar una dependencia
   utilitaria que rompa el ciclo de símbolos sin cambiar la API.
2. Conservar la separación ya existente entre planificador y lectura
   de preferencias. Comparar membresía, orden, lista vacía y cambio de
   preferencia; antes de unificar la sonda con la tarea, comparar
   tiempo, cancelación, estado HTTP y escritura de preferencia.
3. Sólo después evaluar separar el resultado del parser de la entrega
   de ``sessionStale``. Reproducir respuesta malformada, rechazo y
   expiración válidos, escena ausente, cooldown y callback de dueño
   retirado; conservar la política y el dueño actual mientras falte
   esa evidencia.

La ubicación sigue en ``source/`` y no se introduce una API nueva ni
se extrae una biblioteca por número de scripts. Las restricciones de
privacidad, acceso autorizado, credenciales, destinos permitidos y
autonomía Roku siguen vigentes. Las pruebas dirigidas de rutas,
preferencia, presupuesto, puerto retirado y recuperación de escena
siguen siendo sintéticas: no adjudican servicio real ni Roku físico.

Propiedad de los auxiliares de formato
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El ciclo de símbolos descrito arriba corresponde al corte de lectura.
En el siguiente corte, JsonEsc y CoerceInteger pasan sin cambios de
implementación a PortalValueFormatting.brs. PortalSessionState y
PortalApi consumen ese mismo módulo neutral; sesión ya no carga API
para obtener esos auxiliares. El archivo queda en source/ porque
BrighterScript requiere la definición tanto en el ámbito global como
en los cinco XML consumidores. Los callbacks de renovación, la
propiedad de las tareas y la política de acceso siguen intactos.

El paso siguiente evalúa el separador entre el resultado de parseo
y la entrega de sessionStale, con controles de respuesta válida,
rechazo, expiración, escena ausente y propietario retirado.

Clasificación de la respuesta
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Api_ReadReturnCode recibe la envoltura ya parseada y entrega un código
o invalid. No lee una escena, no modifica el estado ni activa la
renovación. Api_ParseOp sigue siendo el coordinador: conserva la
comprobación de escena, el intervalo de renovación, la entrega del
aviso y el tratamiento de datos. Los controles con dobles ejercen un
código válido, un rechazo, una sesión vencida, tipos no admitidos y
la ausencia de escena; sus resultados coinciden antes y después.

El aviso no se ha externalizado todavía. Una extracción posterior
debe conservar los controles y la propiedad actuales, sin inferir
cualificación de un proveedor o un Roku físico.
