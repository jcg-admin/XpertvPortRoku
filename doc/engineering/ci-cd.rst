.. _xpr-portable-ci-cd:

=====================
CI/CD portable de XPR
=====================

:Estado: implementación local; activación por Dirección y CI alojada pendientes.
:Alcance: código fuente público de jcg-admin/XpertvPortRoku.
:Base de recepción: 98a92972d45d6b61147c30afd58fcdc67669dd9d.

Objetivo y responsabilidades
-----------------------------

Git conserva la identidad de cada incremento; CI verifica el SHA,
no un ZIP de intercambio ni un resultado de una revisión anterior.
Se mantienen los roles existentes: PM prioriza y conserva evidencias
en el Sprint Backlog; BA define criterios observables; Architecture
revisa contratos app/lib; cada especialidad implementa en su worktree;
Build mantiene las recetas; Quality verifica de forma independiente.
Dirección conserva la aceptación, las protecciones y las autorizaciones
de empaquetado, instalación y publicación de productos.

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
   * - ``xpr-dot-delivery`` y ``xpr-integration-03651b0d``
     - Referencias históricas de recepción, sin modificaciones posteriores.
   * - ``xpr-coord-operational-milestone``
     - Referencia operativa previa; no se sobrescribe para iniciar develop.

No hay una rama de producción adicional: main identifica el código
estable, los tags identifican versiones y test identifica el corte
de QA. El ambiente privado de LAB no es una rama ni un runner público.

Activación inicial
------------------

Verifica el bundle y su manifiesto, en un checkout limpio cuya base sea
el SHA de recepción publicado. Después de aplicar el bundle, usa un
worktree nuevo para la verificación nativa. Revisa el cambio y configura
los hooks con el instalador vigente, sin omitirlos::

   python3 -B .agents/tools/publication.py install
   python3 -B .agents/tools/publication.py check
   revision=$(git rev-parse HEAD)
   XPR_EXECUTION_LANE=public sh build/ci/verify.sh \
       98a92972d45d6b61147c30afd58fcdc67669dd9d

El modo plan consulta origin sin escribir. El modo apply es una decisión
explícita del operador: comprueba Git Gate, integridad, rutas de custodia,
árbol limpio y ascendencia; ejecuta las pruebas; el hook vuelve a
comprobar el destino y el antiguo SHA anunciado. Un rechazo conserva
la rama. Nunca usa force push ni deshabilita hooks. Sólo opera sobre el
fork de Dirección; autentícate con Git y, para consultas de CI y PR,
GitHub CLI, mediante las credenciales autorizadas del operador.

Después de la revisión técnica y la confirmación de Dirección::

   sh build/ci/branch_flow.sh plan develop "$revision"
   sh build/ci/branch_flow.sh apply develop "$revision"

La primera publicación exige el ancestro de recepción exacto. El
script sólo crea develop en ausencia de esa ref o la actualiza por
avance rápido. No mueve main ni las referencias de recepción. Si un
objeto remoto necesario no está en el clon, recupera exclusivamente
su rama con ``git fetch --no-tags origin <rama>`` y repite el plan.
No se presupone autenticación ni acceso de escritura.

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

El subcomando pr usa la API fija del fork y abre únicamente un PR a
develop con autoría y punta remota exactas. El operador debe revisar
el PR y registrar aceptación del incremento antes de aplicar a
develop; la receta no simula una aprobación del servidor. Es necesario
configurar revisores y protección de ramas por separado. Si el PR
diverge, conciliar en el worktree de integración con commits G01 y
revalidar el candidato completo; no aceptar un merge sintético ni
cambiar commits publicados para satisfacer CI. No utilizar auto-merge
de GitHub con mensajes o identidades incompatibles con G01.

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
o despliegues. El plan stable se ejecutará en el push a main sólo
cuando se haya autorizado ese destino.

QA debe comprobar el artefacto específico de app/lib, el contrato de
biblioteca embebida y sus huellas, primero en la ejecución privada
adjudicada y después en el dispositivo autorizado. Sólo un canary
conforme, con autorización separada, puede promoverse a estable
usando los mismos bytes; no reconstruir para sustituir la evidencia.
La receta privada de LAB existente conserva sus dos gates y no se
usa desde Actions. La integración del constructor inner/outer y la
publicación real de releases se mantienen como trabajo pendiente.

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
terceros, cron, cachés remotas, upload-artifact, Packages o tokens PAT
en workflows. Sólo lectura de contenidos, checkout fijado a commit
completo y ShellCheck 0.11.0 con verificación de SHA-256. La CI
pública verifica fuentes, contratos y pruebas locales. El job restaura
Node 22.16.0 y npm 10.9.2 con brs/BSC desde locks públicos en un
directorio efímero. No usa scripts de instalación de npm ni cache
remota; se exige integridad SHA-512 y origen registry.npmjs.org.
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
* https://docs.github.com/en/rest/actions/workflow-runs

Las mismas entradas POSIX sirven en Git Bash o en un runner Linux
de otro proveedor, incluyendo GitLab CI. La consulta alojada de
promoción y el PR están aislados en el adaptador GitHub; otro proveedor
deberá implementar esos dos contratos sin reescribir las pruebas.
