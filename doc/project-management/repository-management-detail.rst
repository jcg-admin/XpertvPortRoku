Persistencia incremental
========================

Publicación vigente
------------------

El flujo ordinario usa Git y PR al ``develop`` del fork autorizado
``jcg-admin/XpertvPortRoku``, conforme a G01/G02. Integra únicamente
con CI sobre el SHA exacto y revisión independiente. El flujo de
promoción a ``test`` y la reserva de ``main`` se describen en
:doc:`repository-branches` y :doc:`/engineering/ci-cd`.

El integrador de bundles queda como mecanismo alternativo de
recuperación si falta conectividad autenticada. Verifica el bundle,
su manifiesto, la ascendencia y la integridad en un checkout aislado.
No vuelvas a transferir commits ya alcanzables por Git ni tomes la
recuperación del bundle como autorización de publicación.

Habilitación y verificación de la entrega
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

* Build comprueba por separado la credencial Git del host y el alcance
  de la aplicación GitHub. Leer el repositorio público o consultar refs
  no demuestra permiso de escritura. La instalación de la aplicación
  no autentica automáticamente al cliente Git del host. No registrar
  secretos ni considerar la autenticación confirmada sin una prueba
  acorde con el permiso necesario.
* Coordinación confirma el destino efectivo de lectura y escritura,
  el árbol de trabajo, el SHA completo de la rama de trabajo y el SHA
  remoto de ``develop``. Arquitectura revisa alcance y dependencias;
  Build verifica ascendencia, identidades, integridad y diff. Si hay
  divergencia, preservar ambas genealogías y preparar conciliación
  explícita en rama temporal, sin reescribir commits ni hacer push
  directo a ramas permanentes.
* Publicar sólo la rama de trabajo autorizada en el destino exclusivo
  indicado abajo. No hacer push sin verificar previamente el ref y su
  ancestro. Cotejar el SHA remoto anunciado y presentar el PR a
  ``develop``. Calidad debe verificar CI y revisión independiente para
  el mismo SHA; una calificación anterior no se transfiere.
* Promover a ``test`` sólo el corte seleccionado y exacto, y a ``main``
  únicamente con las adjudicaciones aplicables. CI aprobada no
  sustituye autorización de construcción ni publicación. Registrar en
  el backlog el estado efectivo: local, rama publicada, PR, CI, revisión
  y promoción, según corresponda.
* Si no se puede verificar permiso Git, conservar la rama y confirmar
  si el historial ya es alcanzable por Git. Para un faltante real,
  conservar como contingencia el bundle verificado con referencias
  exactas, base, SHA-256 e integridad comprobada; recuperar primero en
  un checkout aislado. El bundle no sustituye CI ni las adjudicaciones.

Receta histórica, no operativa
------------------------------

El ejemplo siguiente conserva la práctica anterior con ``work`` y PR
hacia ``main`` exclusivamente como antecedente. No ejecutar sus
comandos como procedimiento vigente.

G02 · Recuperar GitHub, planear un incremento, ejecutarlo, verificar,
documentar, crear el commit según :doc:`/standards/governance-detail`, publicar, verificar
en servidor y continuar. Revisar el diff y los archivos agregados para
excluir credenciales, capturas y temporales. Usar ramas propias y preservar
cambios locales. En jcg-admin/XpertvPortRoku comprobar el origen HTTPS::

   git remote -v
   git ls-remote --heads origin
   git fetch --prune origin
   git branch -avv
   git status --short

Si el servidor anuncia work y la configuración sólo recupera main,
agregar work una sola vez con git remote set-branches --add origin work,
ejecutar git fetch origin y comparar historiales antes de avanzar.
En una sesión nueva recuperar origin/work si aún contiene avances
pendientes de integrar. Evitar mezclar trabajo divergente automáticamente.

Tras la revisión G01, publicar el incremento y comparar los tres SHA::

   git push -u origin work
   git ls-remote --heads origin refs/heads/work
   git fetch origin
   git rev-parse HEAD origin/work
   git branch -avv

Detener la publicación ante divergencia y registrar el impedimento.
Proponer PR hacia main. Con aprobación, comprobar de nuevo que main sea
ancestro de la punta revisada y que la protección permita avance directo.
Preferir avance rápido al SHA exacto aprobado. Si se requiere otro método,
validar primero identidades y mensajes resultantes. Evitar commits
automáticos que sustituyan el committer. Verificar main con ls-remote
tras la integración y conservar la rama mientras sea necesaria.

Destino exclusivo de escritura
-------------------------------

G02 autoriza toda escritura remota, incluidas ramas, push, PR y llamadas
de API, exclusivamente en **jcg-admin/XpertvPortRoku** de github.com.
hgarpersonal-ops/XpertvPortRoku y cualquier otra referencia externa son
de sólo lectura. La norma incluye agentes, scripts y automatizaciones.
Al iniciar un clon y tras cambiar remotos, revisar los hooks según
:doc:`/standards/governance-detail` y ejecutar desde la raíz::

   python3 -B .agents/tools/publication.py install
   git remote -v
   python3 -B .agents/tools/publication.py check
   python3 -B -m unittest discover -s .agents/tools/tests -p test_publication.py

Se exige origin con una sola URL efectiva de lectura y escritura,
https://github.com/jcg-admin/XpertvPortRoku.git. El instalador local
elige origin por defecto y sustituye todos los destinos push de otros
remotos por file:///dev/null. Conserva las URL de lectura. Revisar
cualquier rechazo antes de continuar. El hook pre-push comprueba el
nombre y la URL efectiva y rechaza destinos adicionales y reescrituras.
Se prohíbe omitir los controles. El siguiente comando de PR se conserva
como referencia de una capacidad histórica, no como ruta de publicación
habilitada ni como autorización::

   python3 -B .agents/tools/publication.py pr "$(git branch --show-current)" "Título" < descripcion.txt

Los hooks locales no interceptan clientes de API independientes.
Limitar también los permisos de escritura de las credenciales al
repositorio propio. No probar el bloqueo mediante envíos externos.


Entrada explícita del nuevo flujo
---------------------------------

Consulta :doc:`/engineering/ci-cd` para la transición controlada.
El modo plan de ``build/ci/branch_flow.sh`` no escribe referencias.
El modo apply requiere revisión de Dirección y ejecuta las guardas
G02 antes del push explícito de una sola referencia. El permiso
de producto, la habilitación de main y la instalación permanecen
independientes de este mecanismo.
