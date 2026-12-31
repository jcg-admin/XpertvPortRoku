.. _xpr-portable-ci-cd:

=====================
CI/CD portable de XPR
=====================

:Estado: flujo activo con ``develop`` como línea de integración continua.
   La automatización completa de promociones y releases sigue pendiente.
:Alcance: código fuente público de jcg-admin/XpertvPortRoku.
:Base de recepción: 98a92972d45d6b61147c30afd58fcdc67669dd9d.

Recepción alojada comprobada
-----------------------------

La base pública del piloto fue ``0dafd2c8`` en ``develop``. El
controlador de recepción ``8f41cc1f`` publicó el commit original
``1e45864a`` en ``docs/caption-verification-guide``. La
`recepción 52471742389 <https://github.com/jcg-admin/XpertvPortRoku/actions/runs/52471742389>`_
y el `PR 8 <https://github.com/jcg-admin/XpertvPortRoku/pull/8>`_
documentan esa entrega de reStructuredText bajo ``doc/quality/``.
La `verificación 52471970081 <https://github.com/jcg-admin/XpertvPortRoku/actions/runs/52471970081>`_
pasó sobre ese commit: compiló app/lib y ejecutó el replay sintético.
El PR piloto #7 usó contenido sintético y se cerró sin fusionar.
La recepción del piloto, por sí sola, no equivalió a un merge del
PR #8 ni a la admisión de otros cambios. Este documento en
``doc/engineering/`` quedó fuera del alcance inicial del piloto.

Se verificaron el objeto Git original y su padre, autor, committer y
mensaje, y un reintento reconoció la entrega sin crear otra rama
o PR. PM conserva el expediente y BA delimita su alcance; Build
mantiene el receptor, Quality comprueba independientemente el
resultado y Dirección adjudica las rutas, los perfiles y la promoción.
La primera recepción real de código usó una autorización separada
para los commits originales ``8fb85f45`` y ``bec32b6e``, en
``fix/standalone-archive-guard``. El alcance exacto fue
``build/roku/embedded_archive_guard.py`` y
``build/roku/test_embedded_archive_guard.py``. La
`recepción 52474062797 <https://github.com/jcg-admin/XpertvPortRoku/actions/runs/52474062797>`_
publicó ese rango y la
`verificación 52474283120 <https://github.com/jcg-admin/XpertvPortRoku/actions/runs/52474283120>`_
pasó en el `PR 9 <https://github.com/jcg-admin/XpertvPortRoku/pull/9>`_
entonces en borrador hacia ``develop``. Esa primera recepción no
equivalía a su integración. El perfil documental v1 estaba
restringido al reStructuredText admitido de ``doc/quality/``.

La conciliación posterior conservó los 192 commits del PR #9 y
actualizó su cabeza a ``08055992f612e2fec7944880cb0d9cacb3ae889c``.
La verificación de PR
`52597952360 <https://github.com/jcg-admin/XpertvPortRoku/actions/runs/52597952360>`_
pasó; Dirección autorizó el merge original en ``develop``,
``40f30eeea01987e495c184c5fd2ef2e13bd2ef26``. La verificación
del push
`52599390907 <https://github.com/jcg-admin/XpertvPortRoku/actions/runs/52599390907>`_
también pasó, incluidas las reglas de Git Gate para el merge alojado.
Las ramas test y main no se modificaron. La recepción específica de
historias no lineales no habilita todos los perfiles de recepción.
Un PASS de PR o de integración no es admisión de release ni
prueba física.

Al corte de reanudación, Dirección confirmó la recepción de los 220
commits únicos inventariados: 170 alcanzables desde ``develop`` en
``09ce903c3108102ef7f08e338ba379b1ab83350a``, y 50 preservados sólo en
``feature/experimental-media-engine`` en
``478574c89a6a0a51e4f090913e2edcfd00d5cd9a``. Son cifras de la cohorte
inventariada, no de todos los commits alcanzables desde esas puntas.
El manual con ``5fafffc1`` se integró por separado vía PR #10; no
se suma al inventario de 220. Su controlador v5, verificado en la
`recepción 52475371367 <https://github.com/jcg-admin/XpertvPortRoku/actions/runs/52475371367>`_,
validó sólo los dos commits de este archivo. No se reactiva ese perfil
para el flujo ordinario ni se amplía su alcance. No se retransfiere
la cohorte ni se restauran ramas históricas.

El controlador confiable fija la rama y las huellas del transporte
y manifiesto revisado; el envío no se autoriza a sí mismo. Se verifica
el rango entero, incluidos los objetos y blobs modificados, en
cuarentena sin checkout. El importador debe detenerse ante divergencia
o contenido no autorizado; un filtro no reemplaza la revisión humana.
La verificación pública sigue siendo de lectura. La escritura del
piloto es una excepción acotada del receptor revisado, no un permiso
para CI común. No agregar runners, persistencia pública, secretos o
nuevos trabajos sin revisar permisos, minutos y facturación.

Si el receptor no está disponible, conservar el mismo delta y
manifiesto en custodia autorizada, validar objetos y ascendencia
localmente y reintentar tras releer el destino. La salida manual,
si Dirección la adjudica, debe conservar el mismo OID y seguir
exactamente la base y rama autorizadas, sin reescritura. Las
recetas locales de verificación y planes canary/stable siguen
disponibles sin recepción alojada; un plan no crea tags ni releases.
La preparación de versión y notas sigue separada del PR de recepción.

Modelo B y LAB quedan fuera del receptor histórico: las evidencias
privadas y los artefactos no ingresan al PR ni al runner público.
Dirección autoriza las construcciones privadas de desarrollo y
laboratorio mediante la política automatizada. Esta autorización
no es una admisión de cualquier insumo: el Quality Gate debe admitir
la revisión, el perfil y las evidencias exactas. La instalación y la
publicación estable requieren autorizaciones independientes; no hay
OTA ni promoción a partir de un PASS documental.

Objetivo y responsabilidades
-----------------------------

Git conserva la identidad de cada incremento; CI verifica el SHA,
no un ZIP de intercambio ni un resultado de una revisión anterior.
Se mantienen los roles existentes: PM prioriza y conserva evidencias
en el Sprint Backlog; BA define criterios observables; Architecture
revisa contratos app/lib; cada especialidad implementa en su worktree;
Build mantiene las recetas; Quality verifica de forma independiente.
DevOps Engineering mantiene el flujo CI/CD, el alcance de verificación,
los tiempos de ejecución y la integración de releases
(``.agents/roles/devops-engineer.md``).
Dirección conserva la aceptación y las protecciones. La política
automatizada gobierna el empaquetado privado de desarrollo y laboratorio;
Dirección conserva la autorización independiente para instalar y para
publicar estable.

.. list-table::
   :header-rows: 1

   * - Referencia
     - Función
   * - ``feature/*``, ``fix/*``, ``refactor/*``, ``docs/*``, ``qa/*``
     - Encargo individual desde develop, PR a develop, dueño y revisor.
   * - ``release/X.Y.Z``
     - Preparación de versión y changelog, PR a develop.
   * - ``develop``
     - Integración de incrementos revisados, CI por SHA exacto.
   * - ``test``
     - Promoción fast-forward al SHA de develop que aprobó CI alojada.
   * - ``main``
     - Código estable aprobado. La promoción queda reservada.
   * - ``feature/experimental-media-engine``
     - Investigación aislada; no se integra automáticamente a develop.
   * - Referencias históricas de recepción
     - Se preservan por OID en el respaldo de consolidación de ramas;
       no se mantienen como líneas activas de desarrollo.

Desarrollo basado en una línea de integración
----------------------------------------------

Develop es la línea de integración continua. Los agentes trabajan en
worktrees locales y publican cambios funcionales cohesionados en ramas
temporales de vida corta; no se crea una rama remota por agente ni por
entrega. PM limita el trabajo en curso y coordina los cambios que
comparten archivos. Depura sólo las ramas temporales ya fusionadas
y verificadas; conserva las tres ramas permanentes y la línea
experimental. La desaparición de una rama temporal no elimina los
commits que ya están en la línea de destino.

El PR ordinario exige el check verify de GitHub Actions en el corte
vigente y una base actualizada. Auto-merge conserva el merge commit
y los OID originales. Antes de abrir un PR, consulta si la rama ya
tiene uno hacia ``develop`` y reutilízalo. El flujo usa el conector
autenticado o la entrada POSIX ``branch_flow.sh pr`` para abrirlo.
Dirección verificó que el repositorio tiene auto-merge, merge commits
y eliminación automática de ramas habilitados; squash/rebase no están
habilitados. La configuración no inscribe un PR automáticamente.
El conector autenticado admite habilitar auto-merge por número de PR
con método merge; cotejar antes head y base exactos, revisión y checks
exigidos por las protecciones. Si CI ya aprobó, preferir merge explícito
con head esperado. Confirmar después el OID integrado y la ascendencia.
La receta POSIX no inscribe por sí sola un PR. No se abre un PR por cada commit.
El procedimiento exige revisión técnica adicional para cambios
de autorización, seguridad y publicación estable; no se exige una
adjudicación humana repetitiva de cada incremento ordinario.

En el corte de reanudación, el
`PR #14 <https://github.com/jcg-admin/XpertvPortRoku/pull/14>`_ se
fusionó como ``828ee74687246b2a69266b4aae5c7f09410cec69`` y su rama
temporal dejó de aparecer en el remoto. El
`PR #15 <https://github.com/jcg-admin/XpertvPortRoku/pull/15>`_ seguía
abierto hacia la línea experimental en ese momento. Posteriormente
se fusionó como ``a088929372c2a95ec4d81f2d5ae23acb22d9e6d6`` y su rama
temporal se retiró del remoto. Develop permaneció en ``828ee746``.
La `ejecución 52616915803 <https://github.com/jcg-admin/XpertvPortRoku/actions/runs/52616915803>`_
verificó la depuración de las cuatro referencias de staging
``intake/dot/resume-verified-ci``, ``resume-verified-ci-sync``,
``resume-verified-roku`` y ``resume-verified-experiment``: las cuatro
dejaron de aparecer en el remoto. Se preservaron las dos referencias
con contenido único de recepción/controlador: ``resume-reviewed-payload``
y ``resume-verified-source`` bajo ``intake/dot/``. No infieras la
configuración de borrado
automático a partir de la ausencia de una sola rama. Las reglas de
``develop`` exigen PR, método merge y el check ``verify`` con base al
día; los hilos pendientes deben resolverse. Las ramas permanentes
mantienen su protección frente a borrado y actualización no fast-forward.

Test conserva la promoción verificada y main la publicación estable.
Canary identifica un pre-release, no una rama permanente. Se conserva
la evidencia de cualificación física por separado de CI.

No hay una rama de producción adicional: main identifica el código
estable, los tags identifican versiones y test identifica el corte
de QA. El ambiente privado de LAB no es una rama ni un runner público.

Verificación inicial del checkout
---------------------------------

Recupera ``develop`` del fork autorizado y verifica el SHA completo
anunciado. Concilia cualquier avance local mediante Git sin alterar
los commits originales. Un bundle con manifiesto verificado se usa
sólo si falta conectividad autenticada. Configura los hooks con
el instalador vigente, sin omitirlos::

   python3 -B .agents/tools/publication.py install
   python3 -B .agents/tools/publication.py check
   anchor=98a92972d45d6b61147c30afd58fcdc67669dd9d
   git merge-base --is-ancestor "$anchor" HEAD
   XPR_EXECUTION_LANE=public sh build/ci/verify.sh "$anchor"

El modo plan consulta origin sin escribir. El modo apply comprueba Git
Gate, integridad, custodia, árbol limpio y ascendencia con autorización
por destino; el hook coteja nuevamente el SHA previo anunciado.
En ramas de trabajo ordinarias no repite las suites completas: el
preflight publica fuentes, no admite su integración; el PR exige la
CI hospedada de ese SHA. ``XPR_LOCAL_CI=full`` conserva la receta
completa local cuando se necesita. Desarrollo experimental sin PR,
creación de develop y promoción a test mantienen la CI local completa.
No omite hooks, no fuerza referencias ni escribe en upstream. No se
presupone autenticación Git ni acceso de escritura.

La ascendencia usa el objeto Git de recepción fijado por OID y la
punta anunciada de develop; no exige el nombre de la rama histórica
que publicó esa recepción. Las entradas POSIX y la lógica de Git
permanecen separadas de la integración REST de GitHub. El requisito
de portabilidad es utilizar la biblioteca estándar de Python en ese
adaptador, sin instalar ni exigir GitHub CLI. Para GitLab se sustituye
la integración REST, no los controles de Git ni las recetas de pruebas.
El adaptador GitHub lee ``XPR_GITHUB_TOKEN`` del entorno: es opcional
para consultar CI pública y obligatorio para abrir PR. Limita la
credencial al fork y a la operación; no la pases en argumentos ni la
registres. La autenticación del transporte Git se valida por separado.

Recuperación puntual del workflow experimental
---------------------------------------------

La recepción de código experimental ya publicado no acredita la
recepción del workflow. El conector rechazó la escritura en
.github/workflows/ por falta del permiso específico. Se conserva
el bundle exacto de contingencia, sin reescribir sus commits:

* SHA-256: ffbe0eacfc5a33498c933f2d081597eae0d2f355ef8e65cdae8f6ad9bf4b2091.
* Prerrequisito: a088929372c2a95ec4d81f2d5ae23acb22d9e6d6.
* Entrega original: 6a335cbd48765b2a153c24d9344dd2be2b9850da.
* Ancla experimental observada: b0b1353d76f5486dfd23c635aeaaf739fee270f3.

Desde Git Bash, en el checkout limpio que contiene la receta revisada,
descarga previamente el bundle original fuera del árbol versionado.
Usa el gestor de credenciales Git existente, sin copiar tokens a la
conversación ni guardarlos en scripts. Sustituye la ruta del archivo
por la ubicación de su descarga; ejecuta un único bloque::

   (
       set -eu

       snapshot="/d/Proyectos/XpertvPortRoku/snapshot"
       bundle="$(cygpath -aw "$snapshot/xpr-experimental-ci-6a335cbd-contingency.bundle")"

       python3 -B .agents/tools/publication.py install
       python3 -B .agents/tools/publication.py check

       anchor=b0b1353d76f5486dfd23c635aeaaf739fee270f3
       head=$(python3 -B .agents/tools/workflow_recovery.py prepare "$bundle" \
           --experimental-anchor "$anchor")
       python3 -B .agents/tools/workflow_recovery.py apply "$head"

       git ls-remote origin refs/heads/feature/experimental-media-continuity
   )

Actualiza anchor sólo con una punta experimental completa revisada,
descendiente del ancla histórica indicada.

La preparación verifica el SHA del bundle, su única ref, la topología
original y G01/G02. Sólo genera un commit de merge de dos padres
ordenados con el árbol calculado por Git: primero la punta experimental
observada, luego la entrega original, que conserva sus propios dos
padres. Si el único conflicto es doc/architecture/media.rst, admite
la unión de dos sufijos independientemente agregados al mismo
contenido base; conserva ambos. Ante otros conflictos, ediciones
del prefijo común o cambio del ancla, se detiene; no hay rebase, squash, escritura en upstream,
modificación de ramas permanentes ni force push. El modo apply prueba
primero un push --dry-run, y el pre-push vigente comprueba nuevamente
el destino permitido, el SHA previo y el rango completo. El dry-run
no garantiza permiso de modificación de workflows; el push y la
lectura remota deben confirmar el resultado.

Tras verificar la rama, abre su PR hacia feature/experimental-media-engine
mediante el conector autorizado. Comprueba la identidad exacta del head,
CI correspondiente y revisión independiente antes de integrar mediante
merge. Una recepción exitosa no es una ejecución de CI; mientras no
exista un run funcional hospedado de ese SHA, su estado es NOT_RUN.
Si GitHub vuelve a rechazar el permiso de escritura del workflow,
no se publica por otro carril sin autorización.

La cuenta propietaria del fork autorizado
https://github.com/jcg-admin/XpertvPortRoku.git debe conceder
el alcance mínimo de escritura al repositorio: Contents de
lectura/escritura y Workflows de lectura/escritura, además de
Pull requests de lectura/escritura si se requiere administrar PR.
Se recomienda una GitHub App dedicada, limitada al fork, con
credenciales de instalación de corta vida; esta receta no modifica
permisos. La credencial HTTPS existente debe cubrir los mismos
recursos; se usa el gestor seguro de credenciales, sin GitHub CLI
ni PAT pegados al chat.

El mecanismo de retiro de referencias sólo produce un plan comprobado::

   python3 -B .agents/tools/workflow_recovery.py retirement-plan

La selección contiene siete referencias de recepción ya preservadas
en develop o en la rama experimental. Se exige cada OID original
remoto y su ascendencia al destino actual, que debe conservar la
punta revisada. No borra ninguna rama. Una ref ausente se registra
ALREADY_RETIRED sólo si el destino sigue preservando su OID; una ref
modificada o una genealogía no preservada detiene el plan. El carrier del payload y el controlador conservan historia
operativa única y no se retiran por parecer temporales. Las ramas
permanentes tampoco se retiran; después de cada PR sólo se elimina
la rama temporal una vez verificada su preservación e integración.

Publicador permanente de workflows: diseño de alcance mínimo
--------------------------------------------------------------

La tarea P0 secure-workflow-publication pertenece al criterio existente
de preflight/publicación y no sustituye el receptor ordinario. El
diseño usa sólo GitHub y sus runners hospedados. El token ordinario
de Actions permanece limitado: no se le agregan permisos de
Workflows ni acceso a una clave. La App dedicada prevista se instala sólo
en jcg-admin/XpertvPortRoku y no en upstream ni en todas las
instalaciones/repositorios de una cuenta.

Permisos mínimos y autoridad
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

* Contents: lectura/escritura; Workflows: lectura/escritura para
  actualizar referencias con cambios bajo .github/workflows/.
  Metadata: lectura del repositorio. Pull requests: escritura sólo
  si el publicador también crea o modifica el PR; si lo abre el
  conector ya autorizado, el token de publicación no necesita ese
  permiso. No otorgar Administration, Secrets, Actions write,
  repositorios adicionales ni permisos de organización.
* La cuenta propietaria crea e instala la App privada. En Settings,
  limitar la instalación al fork. El ambiente de Actions de
  publicación debe permitir sólo la rama confiable exacta, no
  cualquier rama protegida, PR, fork o tag. Proteger dicha rama
  contra escritura directa y exigir revisión de cambios al
  publicador; impedir bypass de protecciones. Si Dirección exige
  aprobación del ambiente, la ejecuta el revisor autorizado; no se
  usa para sustituir la autorización de distribución o instalación.
* Para una App personal, custodiar la clave privada exclusivamente
  como secreto del ambiente protegido; ID de App/instalación son
  configuración no secreta cuando aplique. No incrustar la clave,
  token o PAT en Git, logs, artifact, bundle, argumentos de CI o
  conversación. Generar la credencial de instalación en el job
  confiable, sólo para el repositorio y permisos requeridos, con
  caducidad de una hora; revocar al concluir o fallar. La App y su
  clave se revocan/rotan ante exposición. Los permisos YAML de
  GITHUB_TOKEN no limitan el token de la App: limitar su concesión
  explícitamente.
* La federación OIDC de GitHub Apps se documenta como opción en
  vista previa para Apps privadas propiedad de una organización.
  No se presupone aplicable a la cuenta personal del fork. Si futura
  organización y política verificadas lo admiten, restringir emisor,
  repositorio, workflow, rama y evento; no habilitar OIDC ni
  migrar la cuenta sin decisión separada.

Primera etapa: carril protegido
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

La receta local propuesta para la primera etapa usa
.github/workflows/dot-workflow-publication.yml y una rama dedicada
ci/workflow-publication, evento push sólo en ese repositorio/ref.
La variable XPR_WORKFLOW_PUBLISHER_SHA debe contener el commit
confiable completo revisado externamente; el run debe coincidir
con esa identidad antes de acceder al ambiente workflow-publication.
El secreto XPR_DOT_GIT_CI se reserva al paso final de publicación.
No se concede a verify ni al checkout recibido; stage vuelve a
cotejar artefacto, merge determinista y gate G02. Una credencial
restringida de transición, si Dirección la configura desde la
interfaz segura, no equivale todavía a la emisión automática
de tokens de una App. El paso hacia la App sustituye dicha
credencial por el token de instalación de corta vida; no requiere
un servicio adicional.

La receta no puede publicarse a sí misma sin el permiso diferenciado.
La incorporación inicial del contenido revisado ya se realizó por
el conector autorizado en ci/workflow-publication. El propietario
aún debe comprobar la protección de esa rama y ambiente,
configurar el SHA revisado y sólo entonces añadir el secreto.
No debe introducir secretos en una rama de PR, en el receptor
ordinario ni en un workflow no revisado. El bootstrap de contenido
no concede permiso a una credencial ni habilita por sí mismo el
broker de App.

Verificación local de la primera etapa
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El candidato de fuentes sin workflow 2af228c638522ab86f2f61967c75d170392b0900
preserva las pruebas y el controlador separado ec29fde4515ec81111ff86cdbc2376ac3b02e68a
conserva el commit YAML 4d1929a5. Se verificaron los controles
locales del publicador/definición (7/7), recuperación (9/9) y flujo
de ramas (14/14). Las credenciales de prueba son simuladas.
Dos clones limpios reprodujeron, con el carrier exacto y los OID
originales, el mismo merge d9812d1e72a2b9d925e8bc50d70d603b42d48f95
y árbol 8527bb918ed381a21296106c8197162035ec0148; G01, G02 y
fsck estricto pasaron sin push. Una prueba local separada del
merge d2270aaa356dddd30a7247c87d68c47bf987befb (mismo árbol)
aprobó la campaña experimental, incluidas doce integraciones
reales del ejecutor en host; no acredita el run hospedado ni
otra población de pruebas. La ejecución completa del CLI
sin secreto encontró un impedimento DNS del carrier público
después de limpiar el entorno. No se concede ejecución hosted
verify ni stage; ambas permanecen NOT_RUN.

Resultado de incorporación del controlador
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El PR 26 se integró en develop 731ed10afe4ee6194844340b1b00a73f212b2f4b
con CI hospedada 52641798346 satisfactoria. El incremento de guardas
de materialización c1649cc72a4f0dcaf166f1d90d55d524a11a10b2
reprodujo tres fallos RED de siete y terminó 7/7 GREEN; el
integrado local aprobó 362 regresiones Roku y 171 controles Build/Roku.
El conector publicó el controlador operacional
b061eb749d34ef4e95df8b91e0d95ecf10352cbf en la rama dedicada,
padre c1649cc72a4f0dcaf166f1d90d55d524a11a10b2, árbol
1fbcf5358ec02d5d09f79146d50f8313ac4f93db idéntico al merge
revisado. La consulta independiente del servidor confirmó sus bytes:

* Workflow SHA-256: 085d0c0b5726d9ef96a2896ce74091401c5a1e4a00a99af30825e6b9b44b1e91
* Prueba de definición SHA-256:
  bf6987c5a2c7510aafd7cd03d5ae1697b00aed585f394fa581c5a1dc4ee641d7

No se sustituyó el historial de fuentes del producto. El controlador
de autoría ec29fde4515ec81111ff86cdbc2376ac3b02e68a (incluye
4d1929a5) permanece preservado en el bundle de contingencia del
controlador, 2942 bytes, SHA-256
f7351d4dbf53c13d68a1fb7e91b3eb433805ec1a41ed61fa960fb0f608e548c5.
No es una transferencia rutinaria a la rama productiva.

La primera ejecución hospedada 52642030623 del controlador
la rechazó intencionalmente verify por falta del pin externo;
stage quedó omitido. No se utilizó secreto ni credencial de
escritura. La siguiente acción reservada a Dirección es verificar
protecciones de ci/workflow-publication y workflow-publication,
configurar la variable XPR_WORKFLOW_PUBLISHER_SHA con el OID
operacional completo b061eb749d34ef4e95df8b91e0d95ecf10352cbf,
y proporcionar la credencial XPR_DOT_GIT_CI con alcance mínimo
mediante la interfaz de secretos del ambiente protegido. Después
de verificar estas condiciones se vuelve a ejecutar el workflow
completo. Si cambian los bytes o el OID del controlador, detener
y revisar un nuevo pin; no reusar la autorización por nombre de
rama. La publicación autenticada, PR y CI experimental funcional
siguen pendientes. Falta además implementar y verificar la
obtención y revocación automática del token App.

El PR experimental de continuación 25 permanece en borrador
con head 90d900d9; su ancla permanente 3db25ca2 se conserva
hasta recuperar el workflow original. Los resultados locales del
motor (58 pruebas de medios, nueve documentales, 26 aserciones
BRS y 17 integraciones Linux) no acreditan CI hospedada de esa
rama ni Roku físico.

Disposición posterior de la recuperación (30 de diciembre de 2026)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dirección informó la protección y configuración del publicador, la
aprobación de stage, la recuperación y corrección del workflow y la
integración manual del PR #41. Se comprobó remotamente la referencia
experimental en ``708996ac8baa3ea83e4ad1a54757d0fe314dea0e``,
la corrección ``96570e55bce96cf66ec9ed5d61fbb0daba994a9c``
y el run `52709920481 <https://github.com/jcg-admin/XpertvPortRoku/actions/runs/52709920481>`_
con éxito sobre ese head. Se preservan el workflow original
``6a335cbd48765b2a153c24d9344dd2be2b9850da``, el OID de
recuperación ``d9812d1e72a2b9d925e8bc50d70d603b42d48f95``
y el controlador congelado. No se infiere revisión independiente de
todos los controles administrativos ni una App permanente habilitada.

Dirección libera PR #25 y #28 a Coordinación: primero conciliar #25
contra la punta experimental publicada, preservar ambas extensiones
documentales de media.rst y verificar el candidato exacto; después
conciliar #28 conforme a su dependencia y la base resultante. El
candidato local de Dirección ``981eebcf792d84889366a94fc1f6f79956464e00``
no se publicó y no es una adjudicación. No intervenir en el publicador
protegido por esta autorización. Los dos PR siguen en conciliación
en este corte documental.

Git Gate de develop ya admite el merge alojado de dos padres con
identidades/formato esperados y árbol reproducible exactamente por Git;
no autentica un actor por su nombre ni admitirá un conflicto resuelto
como si fuera un merge hospedado limpio. El merge histórico #41 es
reproducible y pasa ese control. El carril experimental conserva su
Gate estricto anterior: fijar su base ancestral publicada exacta
antes de evaluar el rango de autoría; el #41 histórico pertenece a
esa base, no a los nuevos commits. La conciliación de conflictos se
crea con identidades G01, sin excepción general, y se verifican
ascendencia, diff, fsck, Git Gate y CI del head exacto. No es necesario
reescribir la genealogía ni modificar el Gate. El cierre y retiro de
referencias requieren evidencia propia de cada PR.

Secuencia de comprobación y credencial
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

La primera ejecución alojada sigue siendo evidencia de rechazo:
``verify`` no encontró el pin externo y ``stage`` no corrió. No
equivale a un despliegue ni a una verificación de permisos. Dirección
comprueba primero la protección de la rama y del ambiente y fija el
OID confiable. Ejecuta y verifica la fase sin credencial; sólo después
puede configurar el PAT transitorio en el ambiente aprobado para la
fase de escritura. No cambiar el controlador congelado ni el ancla
experimental para lograr que un control pase. Si el pin deja de
coincidir, detener la ejecución y conservar la revisión original.

Para la futura alternativa App, la
`documentación oficial de emisión <https://docs.github.com/en/apps/creating-github-apps/authenticating-with-a-github-app/generating-an-installation-access-token-for-a-github-app>`_
explica que el token de instalación caduca en una hora. La concesión
debe enumerar el repositorio y los permisos indispensables. La
`API oficial de instalaciones <https://docs.github.com/en/rest/apps/installations#revoke-an-installation-access-token>`_
permite revocarlo con ``DELETE /installation/token``. Documentar el
resultado de revocación sin conservar ni imprimir la credencial.
El broker y cualquier workflow reutilizable deben verificarse sin
ejecutar código del PR con permisos de escritura, y fijar por SHA
la definición confiable. Un control local del contrato no prueba
la política efectiva del ambiente alojado.

Piloto local de broker y transporte
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

En el corte ``c5c52cfb`` se verificaron 20 controles Linux (15 del
broker y su entrada integrada, dos de contrato y tres de transporte)
con y sin las variables de identidad Git exportadas. La prueba
integrada usa cuarentena real, un portador sintético y API/push
simulados. Rechaza claves heredadas al intérprete no confiable;
la entrada limita el entorno y carga sólo módulos de confianza.
Verifica identidad y etapa antes de emitir, revoca al terminar y
reconoce el reintento exacto sin emitir otro token. La plantilla
permanece inerte, fuera de los workflows activos.

Este piloto limita la admisión a candidatos nombrados de workflow,
con contenido JSON dentro del subconjunto YAML permitido, revisión
externa fijada y un destino desechable. No admite por defecto nuevos
historiales multi-padre o nuevos pines suministrados por la carga.
Falta una política que emita admisiones mediante revisión confiable
independiente y pruebas alojadas con una App realmente instalada.
El controlador ya publicado y su ancla no se modificaron. No se usó
una credencial real ni consta publicación autenticada del piloto.

Estado de la segunda comprobación alojada
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El PR 29 (punta ``43ee3bc9``, 52 commits) pasó la
`verificación 52658607013 <https://github.com/jcg-admin/XpertvPortRoku/actions/runs/52658607013>`_
y se integró en ``develop`` en
``bb6163d95589e973b64990cfd47fb166c1a6cde4``. La verificación
Linux independiente y el replay terminaron con código cero:
362/362 casos Roku y 171 controles Build. Esto no acredita
el publicador privilegiado ni una instalación.

El reintento del
`workflow 52642030623 <https://github.com/jcg-admin/XpertvPortRoku/actions/runs/52642030623>`_
sí verificó el pin externo y la reconstrucción exacta:
el job ``162959767284`` terminó PASS. Su log registra la
asignación de la salida ``head``, pero no imprime su valor.
El OID esperado ``d9812d1e72a2b9d925e8bc50d70d603b42d48f95``
se obtuvo de la reconstrucción determinista en dos clones, no
de ese log. El job stage ``162959928147`` espera y no ejecutó
pasos. No hay publicación autenticada ni evidencia de token App.
Dirección ya puede configurar el PAT de transición en la interfaz
protegida; sólo la ejecución y relectura posteriores acreditarán
la publicación. El piloto local ``c5c52cfb`` mantiene su alcance
independiente y no sustituye ese resultado alojado.

Contrato del publicador y riesgos
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El componente de verificación sin secretos coteja alcance público,
SHA-256 del bundle, todo el historial, commit/árbol, raíz y padres,
Git Gate y fsck, rutas autorizadas y referencia original. No ejecutar
scripts, hooks, herramientas o workflows del contenido recibido
con credenciales de escritura. El publicador consume sólo la
identidad de entrega verificada bajo una política/receta confiable;
admite destino de rama temporal específico y exige ancla remota
exacta. Un cambio en el ancla, árbol, datos, permisos o manifiesto
detiene el procesamiento. No acepta force push, squash/rebase que
sustituya OID, ni escribe directamente ramas permanentes.

Separar el job que valida del que obtiene token, y comprobar de
nuevo los datos antes del único efecto remoto. Usar una referencia
de controlador protegida revisada, no checkout de un PR ni
script del payload. Evitar ejecución de artefactos recibidos
incluso tras autenticación. Rechazar rutas divergentes, secret/ID
ausente, token de otro repo o permisos adicionales, y registrar
sólo identidades públicas/resultados depurados. Revocar el token
al terminar y conservar retorno verificable del servidor. El
contenido recibido inicia su CI pública posterior sin el secreto
del publicador. La PR conserva controles y protección del destino;
retirar rama temporal sólo tras verificar OID alcanzable.

Definition of Done: contrato y pruebas locales (incluidos negativos),
revisión independiente, bootstrap autorizado de la receta confiable,
configuración efectiva de App/secreto/ambiente, prueba hospedada
controlada con publicación verificada, PR/CI y registro de OID
originales. Un PASS local no implica permisos efectivos,
publicación o CI hospedada. Al planificar, los tres últimos
controles siguen NOT_RUN; la ejecución no modifica configuración
de GitHub ni expone secretos. Mantener alternativa de recuperación
Git Bash anterior hasta verificar el nuevo mecanismo.

Fuentes oficiales consultadas el 29 de diciembre de 2026:

* Permisos de archivos y Workflows:
  https://docs.github.com/en/rest/repos/contents
* Token de instalación y alcance:
  https://docs.github.com/en/apps/creating-github-apps/authenticating-with-a-github-app/generating-an-installation-access-token-for-a-github-app
* Protección de ambientes:
  https://docs.github.com/en/actions/reference/workflows-and-actions/deployments-and-environments
* Federación OIDC y disponibilidad:
  https://docs.github.com/en/actions/how-tos/secure-your-work/security-harden-deployments/workload-federation-in-github-apps
* Ejecución de CI por eventos:
  https://docs.github.com/en/actions/concepts/security/github_token

Trabajo concurrente
-------------------

Los agentes recuperan develop, crean worktrees separados y reservan
rutas en el backlog. Después de un incremento G01, cada dueño ejecuta
el plan y la publicación de su propia rama. Ejemplo::

   git fetch --no-tags origin refs/heads/develop:refs/remotes/origin/develop
   git worktree add -b feature/video-owner ../xpr-video origin/develop
   cd ../xpr-video
   # Implementar, verificar y crear los commits G01 en ese worktree.
   revision=$(git rev-parse HEAD)
   sh build/ci/branch_flow.sh plan feature/video-owner "$revision"
   sh build/ci/branch_flow.sh apply feature/video-owner "$revision"
   sh build/ci/branch_flow.sh pr feature/video-owner "$revision" \
       "Preserve video event ownership"

El subcomando ``pr`` usa la API fija del fork y abre un PR a
``develop`` con autoría y punta remota exactas. GitHub ejecuta auto-merge
sólo al cumplir los checks y las protecciones vigentes. La revisión
independiente adicional se reserva para cambios de autorización,
seguridad o publicación estable; no sustituye la CI. La receta no
simula la aprobación del servidor. Si el PR
diverge, conciliar en el worktree de integración con commits G01 y
revalidar el candidato completo; no aceptar un merge sintético ni
cambiar commits publicados para satisfacer CI. Los commits de autoría mantienen las identidades y el mensaje de G01.
Se admite el merge automático de GitHub con el mensaje predeterminado
del PR, autor de XPR y committer de GitHub, exactamente dos padres y
árbol idéntico al resultado de ``git merge-tree --write-tree``.
Las reglas del servidor deben exigir PR y CI; el nombre del committer
no autentica al actor. Squash y rebase no sustituyen los OID originales.
Los merges con resolución de conflictos se realizan primero en la rama
de trabajo y se verifican como commits de autoría.

Selección de verificación por impacto
--------------------------------------

La CI pública mantiene un único check ``Public verification`` aun
cuando el delta sea sólo documental. El selector
``build/ci/verification_scope.py`` compara objetos Git exactos:
para PR usa el ancestro común único; para push, la base ancestral.
Sólo altas y modificaciones de texto regular reStructuredText o
Markdown dentro de doc/ pueden usar el perfil ``documentation``
hacia develop. Renombres, bajas, cambios de modo, archivos de
control, datos, código y cualquier caso no reconocido usan
``full``. Las promociones a test y main usan siempre full.

El perfil documental ejecuta diff-check, fsck, Git Gate, la
clasificación repetida dentro de verify.sh, lectura UTF-8 de los
blobs modificados y comprobación de estructura y recursos. No
descarga ShellCheck ni Node, no compila el producto y registra
las pruebas de producto como NOT_RUN. El perfil completo
conserva todas las suites actuales. Se mantiene TDD local por
responsabilidad antes de publicar; el preflight no sustituye
la verificación funcional ni la CI requerida del PR.

PM y DevOps registran los tiempos de cola, ejecución y perfiles;
Quality verifica con cambios controlados que un delta documentado
no puede ocultar un cambio productivo. Los cambios de CI, permisos
y reglas de integración requieren una revisión técnica específica.
Las reglas de develop exigen PR y CI para habilitar auto-merge. No se considera integrado un commit por un
preflight local.

Promoción a test
----------------

El último run del workflow ``verify.yml`` de tipo push debe estar
completado y exitoso para el SHA exacto publicado en develop.
Una aprobación de PR o un resultado anterior no es suficiente.
La API de GitHub se consulta de nuevo en el hook; develop se coteja
otra vez antes de escribir test. Las dos refs no forman una transacción
atómica: si develop avanza después, test conserva el SHA ya verificado.
En una copia limpia
del candidato, con los objetos remotos correspondientes disponibles::

   revision=$(git rev-parse HEAD)
   sh build/ci/branch_flow.sh plan test "$revision"
   sh build/ci/branch_flow.sh apply test "$revision"

Las acciones CI en GitHub verifican por separado el push a test. El
primer push de develop/test tiene ``before=000...000``; se emplea
la base de recepción fija en lugar de enviar ese valor a verify.sh.
Los pushes posteriores conservan la base anunciada. Para un PR se
verifica el delta del autor contra su ancestro común único; no se
toma ese resultado como autorización de promoción.

Preparación de versión y canal canary
-------------------------------------

La receta versiona app y lib de manera coordinada. Se prepara una
rama release desde develop, con notas revisadas en ``CHANGELOG.rst``.
Con árbol limpio y el nombre de la rama correspondiente::

   sh build/ci/release.sh prepare 2.0.58
   git diff --check
   git diff -- xupertv-app/src/manifest xupertv-lib/src/manifest CHANGELOG.rst

La preparación sólo cambia las tres rutas declaradas; requiere una
versión mayor a la presente, conserva los demás bytes de los
manifiestos y no crea un commit automáticamente. Revisar, confirmar
con G01, publicar la rama release y abrir PR a develop. No se cambia
2.0.57 por el mero hecho de introducir la automatización.

La verificación de test produce automáticamente un plan canary
ligado al commit y a ambas huellas de manifiesto. El plan es ejecutable
localmente, incluso sin GitHub::

   sh build/ci/release.sh plan canary "$(git rev-parse HEAD)"
   sh build/ci/release.sh plan stable "$(git rev-parse HEAD)"

El tag propuesto canary-vX.Y.Z-SHA es inmutable, en vez de borrar y
reutilizar un tag mutable. El tag estable propuesto es vX.Y.Z.
Un tag existente con otro commit causa rechazo. Ninguna receta de
este incremento crea tags, releases, ZIP, paquetes firmados, OTA
o despliegues. El plan stable se ejecuta sólo para una revisión
autorizada en main.
Un plan generado por CI no crea una release ni concede permisos.

Ensayo reproducible de promoción
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Selecciona la base y el candidato por OID completo en un historial
Git no superficial. La base debe ser un ancestro estricto del
candidato. Conserva el borrador y el recibo JSON fuera del checkout;
el ensayo y su cotejo exigen HEAD exacto y árbol limpio::

   sh build/ci/release.sh draft-changelog "$baseline" "$candidate"        >"$changelog_draft"
   sh build/ci/release.sh rehearse "$baseline" "$candidate"        >"$rehearsal"
   sh build/ci/release.sh check-promotion "$candidate" "$rehearsal" "$baseline"

El borrador identifica los commits y asuntos del intervalo, ordenados
por OID. No modifica ``CHANGELOG.rst`` ni sustituye su revisión manual.
El ensayo registra el borrador y el plan canary reproducible. El
cotejo regenera ambos contra Git, exige igualdad JSON tipada y devuelve
el plan stable propuesto y el SHA-256 del recibo observado. La variante
anterior, sin argumento de base, sólo coteja el plan canary individual.

Estas comprobaciones no requieren red ni ``gh``. Verifican fuentes e
identidades, no adjudican QA ni crean una etiqueta, release o artefacto.

QA debe comprobar el artefacto específico de app/lib, el contrato de
biblioteca embebida y sus huellas, primero en la ejecución privada
adjudicada y después en el dispositivo autorizado. Sólo un canary
conforme, con autorización separada, puede promoverse a estable
usando los mismos bytes; no reconstruir para sustituir la evidencia.
La receta privada de LAB existente conserva sus dos gates y no se
usa desde Actions. La verificación fuente de la primera biblioteca integrada en
``a231213d49e80629c6a859bfaead1862268d95f0`` coteja los insumos
proyectados desde Git con el inventario del plan. El inventario del
corte comprende 122 miembros de biblioteca; no acredita un ZIP ni
la carga en Roku. No existe admisión productiva por este control.

Criterios para aplicar la política privada
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Para LAB-0010, la política aprobada sustituye la adjudicación manual
rutinaria de la construcción privada, no las comprobaciones. Las
siguientes condiciones son criterios de aceptación, no un recibo de
admisión ni constancia de que ya se produjo un artefacto:

* Fijar la revisión de fuentes y su línea base, el checkout de
  herramientas y la versión. Conservar tres evidencias independientes
  de comportamiento RED/GREEN, loopback de medios y delta reproducible,
  con su alcance y SHA-256 exactos. Las evidencias sintéticas no cuentan
  como playback físico.
* Resolver el perfil desde una política Git de confianza y revisar que
  cada evidencia, plan de fuentes, receta y contrato corresponda a la
  revisión indicada. La entrada privada no se autoriza a sí misma.
  Un resultado que falta, no coincide o no cumple detiene el proceso
  sin escribir paquetes. Preparar o validar una propuesta no modifica
  por sí solo el Quality Gate en el checkout.
* Admitir y comprobar la fase interna antes de preparar la externa.
  Conservar el recibo y los bytes del ZIP interno; identificar su
  procedencia y contrastarlos con el contrato exterior. La fase
  exterior exige sus propios controles ``packaging`` y
  ``supervised_lab``, incluso si la fase interna ya pasó.
* Registrar el resultado y los SHA-256 del ZIP y de los recibos en
  custodia privada. No enviar evidencias privadas, contratos,
  credenciales ni ZIP al runner público. Una construcción admitida y
  un paquete válido no autorizan instalarlo, habilitar OTA ni publicar
  una versión estable. La autorización separada no reemplaza la
  cualificación en Roku físico.

Resultado privado de LAB-0010
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

En el corte de fuentes ``828ee74687246b2a69266b4aae5c7f09410cec69``,
con herramientas ``a8160467532cc8f1a17169a7d58b60db2a959320``,
la ejecución privada pasó las admisiones automatizadas de ambas fases.
La evidencia registró dos fallos RED esperados, 66 aserciones GREEN,
cuatro formatos de medios y 72 solicitudes loopback. El delta de
fuentes desde ``09ce903c`` se reconstruyó dos veces con resultado idéntico.
Se comprobaron CRC e inventario de los 122 miembros de la biblioteca
interna y los 10 miembros del paquete anfitrión, incluida la identidad
exacta de la biblioteca embebida. Se verificó el retorno de custodia
privada de los artefactos.

Este resultado documenta una construcción privada del modelo embebido,
no una cualificación nativa. Los contratos, recibos, hashes de custodia
y archivos quedan en el expediente privado; no se incorporan al
repositorio público. Al emitir este resultado, instalación, ejecución
física y publicación estaban NOT_RUN. Posteriormente Dirección informó
instalación, inicio y acceso al catálogo, las fichas y el reproductor
en 3940MX, Roku OS 16.0.4 build 853: cualificación física PARTIAL,
sin aceptación funcional. Los defectos SRT, VOD-002 y de presentación
se conservan abiertos en :ref:`xpr-lab0010-physical-return`.
No se habilita OTA ni se modifica el alcance de los productos oficiales.
La instalación y publicación de cada sucesor siguen sujetas a autoridad
independiente. LAB-0011 requiere su propio corte, admisión y expedientes;
la matriz :ref:`xpr-lab0011-physical-matrix` no otorga admisión ni
constituye ejecución.

Endurecimiento de la admisión reutilizable
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

En el incremento 0437536a1093e4ac5bda0d8b55f8a600319e151a,
el generador exige un OID de herramientas revisado externamente
mediante la opción --tools-revision. Una evidencia de PASS o un
OID autodeclarado no constituye confianza. El plan inicial restaura
Node, npm, brs y BrighterScript desde insumos verificados offline.
La fase interna parte de la política sin admisión; la externa sólo
puede derivar de un hijo directo que cambió el slot de admisión,
sin alterar el resto de la política. Ambas fases conservan el mismo
OID de herramientas. Las 160 pruebas de Build pasaron, incluidas
las negativas por cambios ajenos a la política o el ancla.
El generador histórico de LAB-0010 sigue acotado a sus fuentes exactas.
En 67dc4f47de83b40a393eaaf3bc7a86fe4a125606 se admite una receta
adicional mediante el perfil versionado de LAB-0011. El perfil debe
coincidir con el OID productivo y un RED distinto y ancestral, receta
nombrada y huella de baseline aprobada. Un perfil pendiente (revisiones
nulas) deniega. El orquestador histórico acepta --source-revision sin
cambiar el valor por defecto del corte histórico. El OID de herramientas
se selecciona y verifica fuera del informe entrante. Se cotejan por
identidad y orden los 19 casos de parser/selección; 13 fallos RED
esperados y 19 GREEN, sin afirmar visibilidad física. Las otras dos
evidencias requieren loopback y reconstrucción independiente del
delta por fase. Las 169 pruebas de Build pasaron; no se construyó
un paquete nuevo en ese incremento. La aprobación no se extiende a
otro corte ni a una instalación.
El incremento 98a39886396998f41a0edddca88356b829aefc2e
contrasta el recibo del ejecutor con el OID de autoridad, herramientas
y SHA-256 de cada receta en el árbol Git exacto antes de escribir la
admisión; conserva el informe crudo sólo dentro de custodia local.

Resultado privado de LAB-0011
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

La construcción privada Modelo B del corte productivo
a96de4d9c7893300acdf9b39b021ad15b641cc16, con herramientas de
ad16176ed9c8cb13745e701919df6deb856ab41c, pasó ambas admisiones.
Los cuatro controles (packaging y supervised_lab por fase) fueron
positivos; la prueba de instalación física sin autorización fue
denegada con código 2. En cada fase se ejecutaron, por separado,
13 fallos RED previstos, 19 aserciones GREEN, cuatro formatos
multimedia, 72 solicitudes loopback y diez casos de rango.
Las dos reconstrucciones offline del delta produjeron planes
idénticos por bytes. La biblioteca interna contiene 122 miembros,
el anfitrión diez; se comprobó CRC, inventario e identidad de
los bytes de la biblioteca incorporada. El retorno de cinco
archivos desde custodia privada aprobó.

El PR 21 integró las fuentes y herramientas públicas mediante
00044746100210af829022a01aa5c85d52fc19c3 con CI hospedada aprobada.
Los contratos y recibos privados, hashes de custodia y paquetes no
se publican en Git. No se alteró LAB-0010. Todos los casos físicos
de LAB-0011 permanecen NOT_RUN; la construcción y entrega privada
no conceden instalación, aceptación funcional, OTA ni publicación
estable. Bridge queda fuera de este corte.

Preparación de admisión para LAB-0012
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Dirección reconoce para LAB-0011 la instalación y arranque físicos
parciales del artefacto anterior; no transfiere su aceptación al
nuevo corte. La política de admisión y los contratos de LAB-0010
y LAB-0011 permanecen intactos. LAB-0012 tiene su propio perfil
versionado, pendiente mientras la revisión de fuentes y el RED
principal no estén fijados. El perfil no autoriza por sí solo.

La receta nombrada de continuidad exige cohortes con etiquetas y
orden exactos. En el corte de preparación se reprodujeron los dos
RED independientes originales (seek y estado de carga), con tres
fallos esperados, y en verde siete casos de seek, 22 de estado y
12 de progreso persistido (41). Leer progreso no demuestra que la
interfaz lo consuma. La ejecución no acredita reloj, audio, subtítulos
o navegación físicamente observados. El loopback multimedia y el
delta Git se vuelven a comprobar por fase; esta muestra dirigida
no constituye la admisión integral del laboratorio.

En el sucesor de preparación ``6c4bf325``, se añadieron 21
controles GREEN de elección explícita de continuidad: identidad del
título/temporada, propiedad y retiro de diálogo, opción de principio
y rechazo de una elección no disponible. La repetición dirigida
completa produjo 62 GREEN y los mismos tres fallos RED esperados
de seek y carga. La evidencia RED de la elección no se integra a
la receta como otro commit ancestral: la última corrección combina
cambio y pruebas. No se atribuyen fallos adicionales a un objeto Git
que no los contiene.

Para la ejecución privada futura, seleccionar externamente el OID
completo de herramientas revisadas, que debe incluir el perfil,
receta nueva y fuente productiva ancestral. Verificar checkout
limpio y política inicial sin admisión. La custodia de herramientas
local fija ``node.tgz``, ``cache/_cacache`` y los lockfiles
``brs/`` y ``bsc/``; la receta los contrasta con Git, restaura
Node 22.16.0/npm 10.9.2 sin red ni scripts npm y verifica brs 0.45.0.
El ejecutor interno utiliza el ambiente privado, no el runner público.
El paquete baseline es el original identificado por la política,
no una nueva construcción ni un ZIP elegido por nombre.

Una vez verificado el corte combinado exacto, sus controles de
fuente y las identidades anteriores, la receta existente recibe los
localizadores absolutos y directos. El directorio padre pertenece
al operador, la custodia nueva no existe y el checkout confiable
se encuentra en la revisión de herramientas. El siguiente comando
es para la futura ejecución ya admitida por los gates internos,
no una instrucción para construir ahora. El lanzador mantiene el
directorio del script versionado para resolver sus módulos, ignora
variables de Python y el sitio de usuario; la opción aislada ``-I``
elimina ese directorio y detuvo el primer intento antes de la admisión.
La invocación corregida no cambia política ni controles::

   XPR_EXECUTION_LANE=private python3 -B -E -s build/roku/lab0010_private_build.py \
      --source-revision "$revision" --tools-revision "$tools_revision" \
      --toolchain "$toolchain" --baseline-package "$baseline_package" \
      --custody "$custody" --through inner

La fase exterior verifica adicionalmente la procedencia y huella
real de la biblioteca interna, con una admisión separada y el mismo
ancla de herramientas. No se generan paquetes de LAB-0012 mientras
el perfil siga pendiente o falte la prueba integral. Instalación,
aceptación física y promoción estable siguen siendo decisiones
independientes.

Resultado de LAB-0012 y separación de cortes
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

La ejecución privada posterior empleó fuentes
``2629b7a427c972ae896fead63403c9171c53f213`` y herramientas
``06d7791b56c1eea6793a5b98209cfd7e89a6ddb0``. Se verificaron
cuatro admisiones, la compilación de 10 entradas host y 123 de biblioteca,
62 controles GREEN y los tres RED esperados, 402 controles completos y
362/362 de replay. La construcción y custodia privadas quedaron
verificadas para ese corte, no para los sucesores de desarrollo.

PR 33 quedó integrado a ``develop`` en
``3f5cf6c82688e0bdaa0e00c8965f4f3bf538ecf1``. La integración de código
no constituye publicación del instalable ni aceptación física. VM
permanece NOT_RUN; instalación, cualificación y promoción siguen
separadas. Los registros de custodia se mantienen privados; aquí no se
incluyen identidades del paquete, enlaces de custodia ni datos de usuario.

El nuevo alcance de diseño visual se planifica sobre el siguiente corte;
no modifica el artefacto LAB-0012 ni acredita las funcionalidades futuras.

Receta interna supervisada
~~~~~~~~~~~~~~~~~~~~~~~~~~

Desde un checkout limpio de la revisión exacta de herramientas,
registra la identidad reproducible de la receta en custodia,
fuera del checkout. Este paso no escribe un ZIP ni autoriza
la construcción::

   sh build/ci/embedded_library_build.sh recipe >"$recipe_proof"
   sha256sum "$recipe_proof"

La revisión productiva debe ser un OID completo disponible localmente
y ancestro del HEAD de herramientas (puede ser el propio HEAD).
Conserva por separado el plan de fuentes observado para esa revisión,
la evidencia exacta del Quality Gate y el contrato interno adjudicado.
El contrato debe corresponder a la fase ``inner`` y vincular la revisión
y las huellas de esos tres insumos: evidencia, plan y receta. No edites
un contrato para que coincida con una ejecución distinta.

Sólo cuando la política automatizada y el Quality Gate admitan la
revisión y el contrato interno para ``supervised_lab``, en el carril
privado y con custodia POSIX aprobada::

   XPR_EXECUTION_LANE=private sh build/ci/embedded_library_build.sh \
      build "$revision" "$gate_evidence" "$inner_contract" \
      "$source_plan" "$custody/xupertv-lib.zip" >"$build_receipt"

Usa un directorio de custodia existente, absoluto, directo, privado
(sin permisos para grupo ni otros), fuera del checkout y con destino
nuevo. El UID efectivo debe ser el propietario del directorio.
Conserva el recibo junto con la identidad Git, versión, inventario
y huellas; no subas los insumos ni el ZIP a CI público.
La receta coteja los insumos adjudicados y vuelve a leer el ZIP
interno antes de exponerlo sin sobrescribir. El escritor rechaza plataformas
no POSIX. En Windows sigue pendiente verificar el aislamiento vía
ACL de NTFS; una verificación de fuentes o simulación no lo habilita.

La autorización general de Dirección no reemplaza una admisión positiva
para esos insumos. Ante decisión ausente o negativa, no ejecutes el
escritor ni materialices contratos mediante este runbook. La receta
interna no genera el paquete anfitrión ni altera LAB-0004.

Auditoría de procedencia interna
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Antes de la inspección exterior, vuelve a verificar la procedencia
interna con el OID de admisión histórica confirmado por Dirección,
seleccionado fuera del recibo y alcanzable desde el HEAD local::

   sh build/ci/embedded_inner_provenance.sh \
      "$revision" "$inner_admission_revision" "$inner_gate_evidence" \
      "$inner_contract" "$source_plan" "$recipe_proof" \
      "$inner_zip" "$build_receipt" >"$inner_provenance"

Conserva la secuencia sin autorreferencia: parte del OID de fuentes
y de la receta con huellas Git; fija después el contrato interno
y adjudícalo en una revisión de admisión que descienda de las
fuentes. El contrato no contiene el OID de ese commit de admisión.
Después de una construcción autorizada, el recibo identifica la
revisión de herramientas usada, que en esta auditoría debe coincidir
con el OID de admisión seleccionado externamente. Sólo entonces se
pueden fijar los bytes observados de la biblioteca en el contrato
exterior independiente.

La auditoría reaplica los predicados actuales de ``packaging`` y
``supervised_lab`` a la política Git retenida en el commit de
admisión; coteja también receta, contrato, plan, ZIP y recibo.
Conserva ambos resultados (procedencia interna e inspección
exterior). El auditor no autentica a Dirección, no adjudica
permisos y no genera un ZIP.

Inspección exterior sin escritura
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Con insumos previamente adjudicados, coteja la composición propuesta
del anfitrión y de un ZIP interno existente, sin escribir un paquete::

   sh build/ci/embedded_outer_readiness.sh \
      "$revision" "$outer_contract" "$source_plan" "$outer_gate_evidence" \
      "$inner_zip" "$build_receipt" >"$outer_readiness"

Usa el OID completo de la revisión que contiene los insumos
productivos y la receta de verificación exterior. El contrato
``outer`` es distinto del contrato ``inner`` y vincula las huellas
de la receta exterior, el plan de fuentes, su evidencia Gate y
el ZIP interno exacto. Conserva el JSON fuera del checkout.

Usa el recibo interno completo, no un resumen: ámbito, rol,
revisión de fuentes, revisión de herramientas, versión, SHA-256,
tamaño, número de miembros y huellas del contrato, plan interno y
receta; deben constar el estado de la inspección interna, su
alcance de autorización, la ausencia de paquete anfitrión y de
publicación, y ejecución nativa ``NOT_RUN``. El verificador coteja
el recibo y los bytes observados contra los insumos de la fase
exterior, valida los inventarios y la URI canónica local y devuelve
el mapa de miembros con huellas. No concede autorización ni
demuestra por sí mismo la procedencia histórica de la construcción
interna: para ese alcance usa la auditoría separada de arriba.
La construcción exterior real y la carga en Roku permanecen
``NOT_RUN``; el cotejo no genera ni publica un ZIP.

Cotejo estricto de admisión exterior
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Para revisar conjuntamente la admisión exterior y la procedencia
interna, usa el cotejo estricto de sólo lectura::

   sh build/ci/embedded_outer_admission.sh \
      "$revision" "$outer_contract" "$source_plan" "$outer_gate_evidence" \
      "$inner_zip" "$build_receipt" "$inner_contract" "$recipe_proof" \
      "$inner_gate_evidence" >"$outer_admission_review"

El cotejo valida el Gate exterior vigente para la revisión exacta y
el contrato exterior, y reaplica los controles a la política
histórica del corte de admisión interno. El contrato exterior fija
``inner_authority_commit`` e ``inner_receipt_sha256``, además de la
huella de la biblioteca. No acepta un OID histórico indicado
libremente en la línea de comandos ni permite recurrir al contrato
exterior anterior sin esos campos. Después del cotejo de procedencia,
verifica la composición e inventario proyectados del anfitrión con
la biblioteca observada en la URI local.

El informe no adjudica la autorización efectiva de Dirección ni
construye, instala o publica un paquete. El escritor exterior
requiere un paso separado de autorización y, cuando aplique, un
entorno de ejecución supervisado y aprobado. El cotejo canónico
contrasta los registros ZIP y rechaza discrepancias aun cuando
coincidan el contenido y el CRC; no acredita que el ZIP provenga
de una ejecución autorizada, no ejecuta el paquete y no lo firma.

Escritura exterior supervisada
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El escritor exterior se verificó sólo con insumos sintéticos.
Para preparar una adjudicación real de Modelo B, identifica primero
la revisión de fuentes y la de herramientas; registra la receta
del escritor desde el checkout exacto, sin crear un ZIP::

   sh build/ci/embedded_host_build.sh recipe >"$writer_recipe"
   sha256sum "$writer_recipe"

En la primera fase la política debe admitir la construcción interna
y el resultado debe conservar su ZIP y recibo verificados. En la
segunda, fija esos bytes y la procedencia interna en un contrato
exterior distinto, con
``inner_authority_commit`` e ``inner_receipt_sha256``. Distingue
``recipe_sha256``, que identifica la receta del auditor en la
revisión de fuentes, de ``writer_recipe_sha256``, que identifica el
cierre de herramientas del escritor. El cotejo estricto no sustituye
la admisión exterior. Exige ambas decisiones positivas del Quality Gate,
``packaging`` sobre el contrato exterior exacto y ``supervised_lab``,
antes de ejecutar lo siguiente::

   XPR_EXECUTION_LANE=private sh build/ci/embedded_host_build.sh \
      build "$revision" "$outer_contract" "$source_plan" \
      "$outer_gate_evidence" "$inner_zip" "$build_receipt" \
      "$inner_contract" "$recipe_proof" "$inner_gate_evidence" \
      "$custody/XuperTV-Roku-$version.zip" >"$host_receipt"

Usa un checkout limpio y custodia POSIX privada fuera del checkout,
con directorio directo, propiedad del UID efectivo y sin permisos
para grupo ni otros. El nombre debe coincidir con la versión
adjudicada y el destino no puede existir. El escritor vuelve a
verificar la admisión estricta, el ZIP compuesto canónico, los
inventarios y los bytes de la biblioteca embebida antes de exponer
el resultado sin sobrescribir. No hay ruta de respaldo a la
composición plana ni a descargas. Conserva el ZIP y su recibo
privado junto con los OID, huellas y decisiones que permiten
adjudicar su construcción. LAB-0004 permanece histórico e
inmutable: no uses ese paquete ni su aceptación como evidencia del
modelo embebido. La construcción real, instalación, publicación y
cualificación física aún no están acreditadas.

Referencia Playlet 0.48.11
-------------------------

Se inspeccionó el archivo de referencia disponible en Library, en
particular ``.github/workflows/lint.yml``, ``release-trigger.yml``,
``release.yml``, ``update-deps.yml``, ``stats.yml`` y
``docs/RELEASING.md``. Se adapta la secuencia de versión, PR,
canary, QA y release estable, sin copiar sus automatizaciones.

* Lint y pruebas: conservar cambios explícitos de G01; no adoptar
  commits automáticos del linter que omitan hooks.
* Release trigger: preparación POSIX de versión y PR controlado.
* Build y publish: plan separado del constructor privado y la
  autorización de release. No instalar un runner conectado a Roku
  ni trasladar secretos, firmas o insumos privados al runner público.
* Dependencias: evaluar Dependabot alerts y PR de actualización
  revisados cuando el default branch y las protecciones estén
  definidos. Los locks y las versiones fijadas no cambian solos.
* Estadísticas: no habilitar correo, telemetría ni publicación
  automática de información de usuarios; no se necesita para CI.

Presupuesto y seguridad
-----------------------

Se utiliza un runner estándar ubuntu-24.04 del repositorio público,
un job por evento, timeout de 15 minutos y cancelación de ejecuciones
obsoletas de la misma referencia. No se ejecuta en un fork distinto ni
en un repositorio privado, no se usan runners grandes, servicios de
terceros, cron, upload-artifact, Packages o tokens PAT en workflows.
Se habilita sólo la caché de paquetes npm públicos con setup-node.
No se guardan credenciales, node_modules, resultados de pruebas,
paquetes LAB ni artefactos privados. Sólo lectura de contenidos,
checkout fijado a commit
completo y ShellCheck 0.11.0 con verificación de SHA-256. La CI
pública verifica fuentes, contratos y pruebas locales. El job restaura
Node 22.16.0 y npm 10.9.2 con brs/BSC desde locks públicos en un
directorio efímero. No usa scripts de instalación de npm; se
exige integridad SHA-512 y origen registry.npmjs.org. La caché se
asocia a los dos locks de brs/BSC; npm ci restaura y verifica una
instalación nueva en cada ejecución completa. En un runner sin caché
se usa la restauración normal. Localmente la caché es efímera salvo
directorio explícito ``XPR_NPM_CACHE_DIR``.
Compila app/lib por separado y el árbol transitorio, y reproduce
las suites BrightScript con el adaptador existente. No acredita
carga por ComponentLibrary, BLD07, Windows/net48 ni Roku físico.
Puede repetirse con herramientas ya restauradas, sin red::

   sh build/ci/roku_verify.sh --existing /ruta/absoluta/herramientas

GitHub documenta que los runners estándar son gratuitos en
repositorios públicos. Si cambia visibilidad, plan o política de
facturación, revisar antes de habilitar nuevos jobs. Revisar Actions
y Billing en la cuenta; esta receta no garantiza el costo de usos
ajenos al proyecto.

Referencias oficiales:

* https://docs.github.com/en/actions/concepts/billing-and-usage
* https://docs.github.com/en/actions/reference/security/secure-use
* https://docs.github.com/en/actions/reference/workflows-and-actions/dependency-caching
* https://docs.github.com/en/rest/actions/workflow-runs

Las mismas entradas POSIX sirven en Git Bash o en un runner Linux
de otro proveedor, incluyendo GitLab CI. La consulta alojada de
promoción y el PR están aislados en el adaptador GitHub; otro proveedor
deberá implementar esos dos contratos sin reescribir las pruebas.

Conciliación posterior del PR #25 (30 de diciembre de 2026)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El PR #25 fue integrado en la rama experimental: merge
f8ccce6612d6661e1969bae09db5e59d33e89320, padres en
orden 708996ac8baa3ea83e4ad1a54757d0fe314dea0e y
425f02e51e0e786b4cf5394695cea90966a0fc10.
Se verificó el objeto y la referencia publicada mediante Git;
el candidato 425f02e5 conserva el head original del PR y la
punta recuperada, y resuelve únicamente el conflicto documental
media.rst preservando las dos extensiones. La ejecución hospedada
52716941219 confirmó verify-experiment SUCCESS; la ejecución
52717303258 confirmó verify y cleanup SUCCESS. No es CI de
develop ni cualificación Roku. PR #28 queda como dependencia
siguiente; su disposición se registra sólo al verificar su
propio corte. No se reabre el publicador ni se altera su controlador.

Conciliación final del PR #28 (30 de diciembre de 2026)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

La etapa de recepción del head original 65166f0d rechazó el
conflicto contra la base experimental nueva; se preservó el OID
sin alterar la referencia mediante fuerza ni sustituir el original.
Se creó la conciliación separada
be025f251390bb040515f313c9dff9aec3615707, padres en orden
65166f0d590b7b3073b189b92d7131f766d0392a y
f8ccce6612d6661e1969bae09db5e59d33e89320. El carril distinto de
recepción 52718211958 verificó verify/stage SUCCESS. Se conservó
el rechazo anterior como evidencia de la compuerta.

PR #28 se integró con merge
1fe67699ac5d828365cd5da1108f0329c3a84635, padres f8ccce66 y
be025f25 en ese orden. Git confirma que 65166f0d sigue siendo
ancestro de 1fe67699. CI 52718420380 verify-experiment SUCCESS;
limpiezas 52718754332 y 52718997880 verify/cleanup SUCCESS.
Los cuatro resultados hospedados fueron comprobados mediante
el conector. Se cierra la recuperación puntual #25/#28 sin
extender privilegios, cambiar el controlador ni adjudicar App
permanente. La línea experimental no se integra al producto.


Auditoría de preparación de PR ordinarios
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

En la disposición posterior a LAB-0013, los cambios
630855d7fa3ebfbcdf48629fe3d558adc1d58b86 y
77bc2b1f631a6c086a6925f3c47726743341c2d3 incorporan un plan de
auditoría de sólo lectura. La capacidad descrita anteriormente de
habilitar auto-merge por número de PR no equivale a inscripción
automática cualificada. El control de identidad al inscribir tampoco
demuestra que el head permanezca inmutable mientras se esperan los
checks. Por ello la auditoría no inscribe ni fusiona un PR, no
publica ni elimina referencias y no se presenta como automatización
de auto-merge operativa.

Desde el checkout completo y limpio del head revisado, con el objeto
base local disponible y la configuración Git/G02 comprobada, usar::

   sh build/ci/branch_flow.sh pr-audit "$branch" "$head" "$base" "$pr_number"

Los parámetros son la rama ordinaria sin el prefijo refs/heads,
el OID completo del head revisado, el OID completo de develop
revisado y el número positivo del PR existente. No se admite una
base abreviada, una base divergente ni un head distinto del checkout.
No ejecuta fetch, push ni crea otro PR; las consultas remotas son
lecturas de referencias y de endpoints fijos REST del fork autorizado.

La auditoría compara el PR abierto no borrador con base y head
exactos y repositorio de origen/destino, consulta la punta remota
correspondiente y verifica la genealogía completa por cada padre,
Git Gate, integridad y custodia. Exige una base ancestral y distinta
del head. Observa los ajustes del repositorio para método merge
(sin squash/rebase), auto-merge y borrado automático configurados.
Observa el ruleset de develop activo, sin bypass, con merge, hilos
resueltos y check verify estricto. Repite las comprobaciones de
estado y referencias antes de devolver el plan; no acredita
inmutabilidad después de retornar ni todas las políticas de otras
ramas.

Sólo clasifica como ordinarias las ramas feature/fix/refactor/docs/qa
con nombre admitido y sin el prefijo experimental. Los cambios
históricos de fuente experimental, evidencias/custodia, normas
de gestión, controles de Git, CI, toolchain, publicación y
cualificación requieren revisión de alcance separado, aunque
desaparezcan en el diff final. No se amplían los perfiles G02 ni
la recepción privilegiada. La corrección del filtro conserva
fuentes de producto, regresiones funcionales de Roku y
documentación ordinaria como candidatos de revisión.

La consulta de CI identifica el run del workflow verify.yml por
head exacto, rama, evento pull_request y repositorio. HEAD_PASS
sólo expresa que la ejecución identificada concluyó correctamente:
no establece asociación exclusiva con un PR ni conformidad de
todos sus requisitos. mergeable y mergeable_state son observaciones
del servidor, no una autoridad de integración. El resultado
distingue las siguientes disposiciones:

* WAIT_FOR_HOSTED_VERIFICATION si falta una ejecución satisfactoria.
* WAIT_FOR_GITHUB_REQUIREMENTS si no se observa mergeable y clean.
* REVIEW_EXISTING_ENROLLMENT si ya existe una inscripción; no la
  cambia ni afirma que sea segura.
* EXACT_HEAD_MERGE_AFTER_INDEPENDENT_REVIEW únicamente como
  siguiente acción de revisión, nunca como merge realizado.

En todas las disposiciones devuelve
BLOCKED_HEAD_IMMUTABILITY_UNVERIFIED, independent_review_required
verdadero, remote_write falso, método merge y los OID esperados.
No autorizar una inscripción automática mientras exista esa
dependencia. Para una integración ordinaria ya autorizada se
prefiere un merge explícito del head esperado tras CI y revisión
independiente; confirmar también la base vigente, las protecciones
y el alcance antes de actuar. Si cualquier identidad cambia,
detenerse y reevaluar el corte exacto; un plan previo no es una
credencial ni un bloqueo transaccional del head/base.

Después del merge, consultar el OID integrado, verificar los
dos padres y el árbol, el alcance preservado y la ascendencia
del head original. Verificar la CI posterior por separado. Retirar
una referencia temporal sólo tras comprobar su preservación;
la configuración de borrado automático no acredita una
eliminación concreta ni permite borrar las ramas permanentes,
experimental o publicador protegido. No reactivar referencias
históricas ni utilizar este plan para promover test/main.

Verificación local: se reprodujeron quince subcasos negativos
de alcance faltante y se endureció el filtro sin retirar oráculos
previos; 20 pruebas de la auditoría y 62 de la suite Git completa
(que incluyen las 20) PASS. Quality independiente reprodujo
rechazos de fuente experimental, controles Git y evidencia,
así como un caso positivo de fuentes funcionales, prueba Roku
y documentación ordinaria: plan únicamente, inscripción
bloqueada y ninguna escritura remota. Los resultados son
locales/simulados; no acreditan inscripción real, merge alojado,
borrado ni cambio de protecciones. No requieren introducir
credenciales en el expediente.

Integración ordinaria exacta, sin inscripción mutable
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El incremento posterior a PR #55 introduce un mecanismo POSIX
que no inscribe un PR en una espera con head mutable::

    sh build/ci/branch_flow.sh pr-merge WORK_BRANCH FULL_HEAD \
        FULL_BASE PR_NUMBER REVIEWER CONFINEMENT_RULESET

Sin --apply devuelve el plan observado y no escribe. Con --apply,
sólo procede una solicitud REST de merge con SHA esperado, método
merge y previa aprobación decisiva del revisor independiente sobre
el mismo head, CI y aplicación verificadora vinculadas al PR/base,
política strict y actor confinado. Una respuesta incierta sólo
habilita lectura del estado real, nunca reintento ciego, rollback
o eliminación manual. La confirmación comprueba dos padres, árbol
exacto, ascendencia hacia develop y retiro nativo de rama; una
referencia cambiada se conserva.

La cualificación local de 67e71f02 obtuvo 22/22 controles dirigidos,
84/84 suite Git (incluye esos 22) y 4/4 entradas POSIX. Revisión
independiente de Quality aprobada. El mecanismo no sustituye la
autorización del publicador privilegiado.

Activación administrativa pendiente
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

La configuración observada al verificar el incremento no satisface
todavía las precondiciones para una escritura automatizada. Dirección
debe disponer una identidad de integración dedicada, sin bypass en
las reglas, distinta del revisor y del autor del PR. Permisos mínimos
a comprobar: Contents escritura, Pull requests lectura, Actions y
Checks lectura, Metadata lectura; el actor debe poder identificarse
mediante GET /user, sin entregar el valor de la credencial a chat.
El revisor independiente deberá tener autoridad real de escritura
sobre el repositorio y aprobar el head exacto; no se inventan
identidades independientes cuando varios agentes usan una cuenta.

En el Ruleset develop 30831070, verificar al menos una aprobación,
dismiss stale approvals y require approval of most recent push;
conservar merge único, verify de la aplicación 15368, base al día,
resolución de hilos y ausencia de bypass. Mantener intactos el
Ruleset permanente 30762239 y el publicador protegido.

La API REST de merge no ofrece comparación atómica de la rama base.
Para evitar que una retarget concurrente alcance otro carril, se
requiere una regla de actualización activa para todas las ramas
(~ALL), excluyendo sólo refs/heads/develop, con
update_allows_fetch_and_merge desactivado y el actor integrador sin
bypass. Antes de activar debe verificarse que las identidades
existentes expresamente autorizadas del receptor, experimentación
y publicador conserven su operación legítima. No se concede bypass
al integrador ni se reduce otra protección. Proporcionar el ID real
de ese ruleset al comando; un ejemplo no es autoridad.

Finalmente, la metadata nativa de GitHub Actions del run
52771941535 observado para PR #55 devolvió pull_requests vacío,
aunque el check verify aprobó. El integrador requiere asociación
única exacta de PR, base, head y suite. Si la API no la expone en
el carril autorizado, se necesita un recibo hospedado verificable
del evento PR (repositorio, número, base, head, run/intento, suite),
con revisión de la escritura privilegiada correspondiente. No se
habilita el flujo automático sólo por HEAD_PASS.

Hasta acreditar esas condiciones la escritura automatizada se
rechaza; las revisiones y merges ordinarios con SHA esperado
siguen bajo el carril ya autorizado y su revisión independiente.
Este incremento no modifica rulesets, configuración remota,
workflows ni el publicador, y no acredita ejecución hospedada
del comando de integración automática.

Incidente de integración del PR #58
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Registro de discrepancia histórica, pendiente de adjudicación de
Dirección. El run 52801249455 aprobó el head de autoría
284b0cf4932b528e0b8a9e513adeb3afa79c9e0f antes del merge.
GitHub creó el commit firmado
56b162a6e74d121a8870551f2ec3a0976bbed418, con padres ordenados
d265d0c8a3217d7d841b363bbcd1c53f110f117e y
284b0cf4932b528e0b8a9e513adeb3afa79c9e0f, y árbol
9ab202d815c239c5bc7111e8a9b22dc59280b07d. La firma fue
reportada válida por GitHub y se verificó igualdad exacta del
árbol con el head de autoría. Esto acredita integridad y
preservación de genealogía, no conformidad con Git Gate.

El run posterior 52801953267 falló en la verificación del corte
integrado. El mensaje personalizado «Integrate verified ordinary
PR tools» no coincide con el formato hospedado reconocido
«Merge pull request #N from jcg-admin/<rama>»; por ello Git Gate
aplica la política de autores ordinarios y reporta literalmente
«Autor incorrecto | Committer incorrecto». El mismo rechazo
se reprodujo localmente sobre el OID exacto. Los pasos Roku
posteriores quedaron omitidos en esa ejecución, no PASS.

No se cambia el commit firmado, no se reescribe historial, no
se reduce el control ni se omite una ejecución fallida. No
promover ni admitir un corte que requiera ese control mientras
la discrepancia no haya sido adjudicada por Dirección. En los
merges futuros autorizados, conservar el formato predeterminado
de GitHub admitido por Git Gate, sin personalizar el título ni
eludir su verificación. Validar siempre el resultado post-merge
por separado; la CI de autoría no lo sustituye.

Continuidad del receptor y restricción de escritura
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

En la reanudación del 30 de diciembre, DevOps verificó mediante
lectura la genealogía de recepción de los PR #56–65: el workflow
de recepción utilizado en esas entregas corresponde al blob
54d250a8ce5bc9085eabeb4076d2b9882ecae54a, SHA-256
e2bb4edd1f46a8c30b92a7374959594c45bd01d7b80ff85a78acd58aa3f62317.
Sus ejecuciones históricas verify y stage terminaron correctamente.
La identidad binaria coincide con el workflow cuya creación
en la nueva sesión rechazó el control de escritura del conector.
Los resultados anteriores permanecen válidos para aquellos cortes;
no demuestran que la nueva operación esté disponible. No se ha
establecido la causa del cambio de disponibilidad.

La referencia remota intake/dot/resume-verified-source conserva
el OID 2d61ba9f4e300f6c1b0c377c9f39eca973a71f0a y el blob
3eec825ab7e32947e20ea6a8750511498eb251c4. Su función actual es
únicamente verificar/retirar el staging preservado del PR #65, con
destino, identidad y ascendencia fijados. El código no acepta una
nueva entrega como receptor de fuentes. No cambiar este controlador
para evitar el rechazo vigente ni atribuirle una recepción no
ejecutada. La preservación de estas referencias históricas no
constituye autorización de publicación privilegiada.

Continúa vigente el destino autorizado jcg-admin/XpertvPortRoku y
la operación ordinaria mediante ramas y PR cuando los controles
efectivos lo permitan. Autorización de Dirección y disponibilidad
efectiva de un mecanismo de escritura son condiciones diferentes.
No se crea un receptor alternativo para eludir el control; DevOps
evalúa las opciones de autenticación Git y verifica su alcance sin
exponer credenciales. Mientras no haya un carril admitido, mantener
los commits y las pruebas en local, con genealogía íntegra y
custodia reproducible. Verificar el candidato y su base remota
antes de la publicación, sin force push. La restricción de entrega
no suspende los trabajos independientes ni dispensa G01, G02,
Quality Gate o la adjudicación del incidente del PR #58.


Dirección confirma el diagnóstico y mantiene como prioridad la
recuperación de la entrega ordinaria mediante Git y Pull Requests.
DevOps debe delimitar la intervención mínima realmente necesaria:
primero verificar el acceso de escritura y el destino autorizado;
si no existe un mecanismo autenticado disponible, identificar el
paso que sólo Dirección puede ejecutar. No introducir otro publicador,
otro mecanismo de credenciales ni modificar referencias protegidas
por esta actividad. Cualquier comprobación de autenticación debe
evitar revelar secretos. Acreditar el carril efectivo antes de
transferir el corte exacto; después, exigir CI hospedada y revisión
independiente del PR. Esta continuidad no requiere una aprobación
humana rutinaria por cada incremento local.

Comprobación de DevOps: el dry-run HTTPS sin interacción terminó
con código 128 por falta de autenticación; no escribió ninguna
referencia. El checkout autorizado no tiene helper de credenciales
ni extraHeader configurados. La consulta de los OID locales de
producto eacfc621 y experimental c9eb9f4f devolvió 422 sin commit
en GitHub, mientras que el ancla experimental publicada sí quedó
localizada. El conector no proporciona una operación create_commit
que acepte todos los campos y bytes del objeto original, por lo
que crear commits nuevos no garantiza preservar sus OID.

Intervención mínima propuesta: Dirección usa una sesión Git propia
ya autenticada para importar el bundle verificado, cotejar SHA-256,
base, punta y Git Gate, y publicar exclusivamente la rama temporal
de trabajo por la vía ordinaria. No usar force push, no actualizar
ramas permanentes, publicador ni referencias protegidas. No se
solicitan credenciales ni un workflow nuevo. Una vez accesibles
los objetos originales, Dot podrá continuar la revisión, PR y CI
del corte exacto por el carril ordinario autorizado. La cualificación
del merge automatizado conserva sus condiciones previas.

Carril experimental de encargos
-------------------------------

Las ramas temporales ``feature/experimental-*``, ``fix/experimental-*``,
``refactor/experimental-*``, ``docs/experimental-*`` y
``qa/experimental-*`` parten de la punta publicada de
``feature/experimental-media-engine``. La receta
``branch_flow.sh plan/apply`` verifica su ascendencia sin exigir que
desciendan de ``develop``. El PR de estas ramas apunta únicamente a
la línea experimental. Las demás ramas conservan ``develop`` como
destino. El nombre por sí solo no autoriza publicación o integración:
se mantienen el Git Gate, la comprobación del OID remoto previo y
las reglas de revisión del destino. No se publica directamente sobre
la línea experimental. Los merges alojados deben conservar el mensaje
estándar y el árbol reproducible de sus dos padres; no se reescribe
la genealogía para cambiar de carril.

Incidente histórico del PR 58: adjudicación individual
-----------------------------------------------------

El merge ``56b162a6e74d121a8870551f2ec3a0976bbed418`` ya pertenece
a la genealogía de ``develop``. No es un commit nuevo de autoría. El
`PR 58 <https://github.com/jcg-admin/XpertvPortRoku/pull/58>`_ tuvo
`CI del candidato <https://github.com/jcg-admin/XpertvPortRoku/actions/runs/52801249455>`_
aprobada y `CI posterior <https://github.com/jcg-admin/XpertvPortRoku/actions/runs/52801953267>`_
fallida. El job 163441405950 reportó «Autor incorrecto | Committer
incorrecto» para el merge con asunto personalizado. Se conserva ese
FAIL; no equivale a un fallo del candidato ni a una aceptación de
la operación histórica.

La API Git de GitHub identifica el autor como ``jcg-admin`` y el
committer como ``GitHub <noreply@github.com>``. GitHub informó firma
PGP válida al verificar el objeto. Los padres ordenados son
``d265d0c8a3217d7d841b363bbcd1c53f110f117e`` y
``284b0cf4932b528e0b8a9e513adeb3afa79c9e0f``; el árbol
``9ab202d815c239c5bc7111e8a9b22dc59280b07d`` coincide con el del
segundo padre, que desciende del primero. El árbol de merge
reconstruido localmente coincide. La firma informada por GitHub no
se presenta como verificación criptográfica local.

Para comprobar el objeto sin modificar Git Gate::

    python3 -B .agents/tools/audit_historical_merge.py

El recibo anterior conservó ``DIRECTION_REVIEW_REQUIRED``.
El verificador exige el OID exacto, padres en orden, árbol, identidades,
mensaje y cabecera de firma. No autoriza merges ni modifica el Gate.
La adjudicación individual posterior reconoce exclusivamente el OID
indicado como merge alojado válido. El recibo actual informa
``DIRECTION_ADJUDICATED_EXACT_MERGE``; el resultado histórico y el FAIL
post-merge permanecen en el historial. Git Gate exige el objeto exacto,
metadatos y estructura comprobados antes de aplicar esa decisión.
Los nuevos rangos se verifican contra su base
integrada y conservan el control de autoría; los merges alojados con
forma estándar mantienen su control específico. No se admite una
dispensa general para mensajes personalizados.

Comprobación no interactiva del transporte Git
----------------------------------------------

``branch_flow.sh check-transport BRANCH FULL_COMMIT`` reutiliza el plan,
la comprobación de ascendencia, Git Gate y el hook G02. Ejecuta únicamente
``git push --dry-run`` al destino de trabajo previsto. No actualiza refs,
no abre PR y no imprime la salida del gestor de credenciales. Un resultado
``TRANSPORT_DRY_RUN_PASS`` no acredita las reglas del servidor, revisión,
CI ni una publicación efectiva. Si el transporte falla, devuelve
``TRANSPORT_UNVERIFIED`` sin divulgar la salida de Git. No sustituye
``apply`` ni habilita excepciones.

El conector GitHub de la conversación no configura por sí mismo Git HTTPS.
Para ejecución desatendida, el administrador debe habilitar en un entorno
persistente un gestor de credenciales Git aprobado, respaldado por el
almacén seguro del sistema, y autenticar allí el acceso al repositorio
``jcg-admin/XpertvPortRoku`` con escritura de contenido. Los cambios de
workflows requieren además su permiso específico y revisión separada.
No se copian credenciales al repositorio, los argumentos ni el chat.
En un entorno efímero, la autenticación no se presupone persistente:
compruébese en una sesión nueva con el comando anterior. La revisión,
la CI y la autorización del servidor siguen siendo independientes.

Diagnóstico del corte consolidado posterior a LAB-0029
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El PR #68 está integrado en ``develop``, merge exacto
``959b0d51d1a67028316f8661208f4207dd7ff260``. DevOps comprobó
la continuidad del candidato local
``73d8ae747cc38a1c0af3126d4569a65b35ef3b8e``: el plan canónico
de ``check-transport`` y Git Gate pasaron. La simulación de push
HTTPS no interactiva devolvió código 128 por falta de credenciales
(``CREDENTIAL_UNAVAILABLE``); la receta informó
``TRANSPORT_UNVERIFIED``. Ninguna referencia remota se escribió.
La consulta del objeto local anterior ``b0e625bd`` en el conector
devolvió HTTP 422: no existe ese commit en el repositorio remoto.
Aunque el conector tiene permisos de escritura, su operación
de creación de commit no admite autor, committer y fechas exactas;
no puede transportar los objetos originales conservando sus OID.

Este impedimento de transporte es independiente de la política de
integración. La comprobación del rango con
``verify_flow_range(..., ordinary=True)`` rechazó los cambios bajo
``build/`` y ``doc/project-management/``: el filtro exige revisión de
alcance separado de controles y gestión. No es una regresión de
Git Gate ni se resuelve habilitando la autenticación Git. No se
reduce el filtro para admitir la automatización ordinaria.

El carril existente para un rango de este alcance es:

#. Acreditar la escritura Git mediante el gestor de credenciales
   administrado indicado arriba y repetir ``check-transport``;
   conservar el candidato y su genealogía mientras falte acceso.
#. Publicar la rama temporal mediante ``branch_flow.sh apply``,
   conservando G01, G02 y el OID exacto.
#. Reutilizar o abrir un PR hacia ``develop``; verificar el alcance
   especializado de Build, DevOps, Security, PM y Quality de manera
   independiente, incluidos los cambios históricos de cada padre.
#. Exigir CI hospedada del corte exacto y las protecciones vigentes,
   realizar el merge normal del head verificado y comprobar los
   padres, el árbol, la ascendencia y la CI posterior al merge.
   La eliminación de una referencia temporal exige comprobar
   antes que se preservaron sus commits.

El automatismo ``pr-merge`` ordinario no sustituye dicha revisión:
además de excluir rangos sensibles, requiere evidencia de identidad
del integrador confinado, aprobación independiente del head, CI
vinculada inequívocamente al PR/base/head y las comprobaciones de
política descritas arriba. La revisión técnica y la publicación
de este corte aún no acreditan CI hospedada ni integración.
No se modifica el publicador privilegiado ni las protecciones.
La intervención administrativa pendiente para el transporte
consiste en configurar el gestor de credenciales Git persistente
para este repositorio, sin compartir valores de secretos.
