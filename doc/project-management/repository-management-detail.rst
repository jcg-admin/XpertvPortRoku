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


Recepción sintética mediante GitHub
-----------------------------------

El conector GitHub crea un blob de bundle, un árbol de transporte y
un commit portador bajo ``intake/dot/``. El OID portador no es el
OID del código entregado. El receptor verifica el SHA-256 del
bundle, la referencia anunciada, la base y el único padre, Git
Gate y ``git fsck --strict`` en cuarentena. La salida segura sólo
conserva los objetos alcanzables autorizados. Ningún script del
bundle se ejecuta, ni siquiera en el trabajo con permiso de escritura.

El piloto está restringido a una prueba pública de texto exacto:

* Portador: ``6a261dffacbae891f2ecc8dacc82238e52352678``.
* SHA-256: ``070624dc740772d263e249346f317eebca4252c7fdb0c6ba1d16b91708096beb``.
* OID original: ``222992cad3fd627a8ab7b0efcffe57e470c7ef45``.
* Receptor hospedado: ejecución
  `52470564014 <https://github.com/jcg-admin/XpertvPortRoku/actions/runs/52470564014>`_.
  Verificación de sólo lectura y promoción aislada aprobadas.
* Destino verificado: ``qa/dot-intake-smoke``. El
  `PR 7 <https://github.com/jcg-admin/XpertvPortRoku/pull/7>`_ es
  borrador de diagnóstico y no se debe fusionar. La ejecución
  `Public verification 52470706871 <https://github.com/jcg-admin/XpertvPortRoku/actions/runs/52470706871>`_
  concluyó correctamente sobre el OID exacto. Un fetch aislado
  confirmó bytes de objeto commit idénticos y fsck estricto.

Se usa una referencia intermedia exclusiva de esta ejecución para
transferir los objetos. La referencia final se crea mediante la API
desde el commit ya importado; si existe, la creación falla en vez de
sobrescribirla. No se utiliza force push ni se modifican ramas
permanentes. El token del publisher tiene alcance de escritura del
repositorio y se emplea sólo en el trabajo que revalida los bytes
admitidos. El controlador de este piloto se mantiene en una rama
de prueba, no en ``develop``, ``test`` o ``main``.

La CI se dispara desde el PR abierto por el conector, no desde el
push que usa ``GITHUB_TOKEN``. Las pruebas locales negativas del
receptor se reproducen con
``sh build/ci/test_git_bundle_intake.sh``; exigen rechazar la
huella alterada, un destino divergente, una rama protegida y
contenido distinto incluso si viene con nuevas huellas válidas.

Activar entregas reales exige adjudicación específica, una política
de archivos y objetos aprobados para todo el rango entrante, una
revisión del historial que será visible, y controles confiables
del receptor. No se reutilizan rutas de diagnóstico para publicar
código, evidencias privadas ni binarios. El resultado de la prueba
no habilita la recuperación de los incrementos acumulados.


Primera recepción operativa de documentación
--------------------------------------------

El carril revisado admite, por ahora, únicamente cambios de texto
reStructuredText en ``doc/quality/`` y una cadena lineal de commits
explícitamente revisados. Rechaza otras rutas, tipos de objeto no
admitidos, commits no declarados, referencias protegidas, contenido
sensible reconocible y huellas distintas. No se acepta un reemplazo
a partir del tip: se valida cada delta histórico y el contenido
completo de cada blob cambiado antes de llevar el bundle al repositorio
público. La revisión humana y el manifiesto confiable siguen
siendo obligatorios; un filtro de texto no demuestra ausencia de
información privada.

El transporte no es la fuente de autorización. El controlador
confiable fija la huella del manifiesto, el portador y la rama
admitida. El importador vuelve a validar en repositorios bare sin
checkout, repaqueta el delta alcanzable y coteja de nuevo su
ascendencia, Git Gate y fsck. Git conserva el objeto commit literal;
Git Gate comprueba las convenciones, no sustituye la firma de autor.

La primera entrega fue sólo
``doc/quality/recovery-verification.rst``, sobre
``0dafd2c842a21f559068396d4282ee3add857904``, con OID original
``1e45864a4e1f0a73b13059653150ba6c33d28b23`` y bundle SHA-256
``5702f512fd1e9e30a5a8e8893ae4b5d69ac53f8a14ec22d5e6e2770d93117f89``.
El destino fue ``docs/caption-verification-guide``.
La `recepción 52471742389 <https://github.com/jcg-admin/XpertvPortRoku/actions/runs/52471742389>`_
publicó el OID exacto; una lectura independiente cotejó los bytes
del objeto con el original. El `PR 8 <https://github.com/jcg-admin/XpertvPortRoku/pull/8>`_
se abrió en borrador contra ``develop``. Su
`Public verification 52471970081 <https://github.com/jcg-admin/XpertvPortRoku/actions/runs/52471970081>`_
concluyó correctamente sobre el OID original, con compilación app/lib
y replay Roku sintético; no corrió una construcción de distribución
ni Roku físico. El PR 7 se cerró sin merge.

La creación mediante REST no actualiza un destino existente. Si
el destino ya señala el OID revisado, el reintento lo reconoce sin
volver a publicar ni crear otra referencia intermedia. Si existe
otro OID, se detiene y conserva ambos lados. Se probó la pérdida
de una cuarentena temporal y su reconstrucción local; esto no
equivale a un ensayo de caída de GitHub. La relectura del remoto
con la primera publicación ya hecha devolvió ``ALREADY_PUBLISHED``
sin cambios en las referencias. Para un PR se busca primero la
misma rama y base; su creación no se repite ciegamente ante un
resultado incierto.

El flujo ordinario no queda habilitado por esta recepción. Para
ampliarlo se requiere adjudicar perfiles, manifiestos y ramas
concretos, revisar todas las revisiones incorporadas y conservar
carriles privados fuera del repositorio público.
