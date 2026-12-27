Construcción y recuperación de candidatos
==========================================

Preparación vigente de distribuibles propios
--------------------------------------------

Ninguna comparación contra los cuatro originales es un requisito de
admisión. Los originales se conservan en el historial Git, no como
insumos del flujo vigente. Antes de autorizar la construcción sólo se
prepara y verifica el alcance de entrada::

   python3 -B .agents/tools/packages.py plan
   python3 -B build/desktop/crossbuild.py
   python3 -B .agents/tools/verify.py --check structure

Para las dos comprobaciones de estructura sin compilador, usa
``sh build/check_sources.sh``. Invoca los controles existentes sin
duplicarlos. Si Git Bash expone Python con otro nombre, usa por ejemplo
``PYTHON=python sh build/check_sources.sh``.

Para preparar sólo el árbol del canal desde la revisión adjudicada, usa
``python -B build/roku/prepare_sources.py --revision OID --proof RECIBO DIRECTORIO``.
Usa dos destinos directos, nuevos y separados: el recibo no puede estar
dentro del árbol y ninguno debe estar en ``dist/``. La preparación
rechaza un recibo existente antes de tocar la salida. Si falla, elimina
la reserva que abrió para este intento. Una interrupción abrupta exige
reconciliar ambos destinos antes de repetir; no hay transacción entre dos
archivos. La operación no empaqueta ni sustituye la cualificación.

Para comprobar las fuentes con el compilador fijado, sin escribir staging,
generar ZIP ni desplegar, usa ``node build/roku/compile_sources.mjs
--toolchain DIRECTORIO``. Es una verificación de fuentes; la generación
de los tres distribuibles sigue pendiente de autorización.

El primer comando inventaría las fuentes de ``xupertv-roku/`` sin generar
un ZIP ni acreditar funcionamiento Roku-only. La preparación de fuentes
Roku-only parte de un SHA Git completo, comprueba los constructores
excluidos e incluye ``xupertv-roku/NOTICE.txt`` como ``NOTICE.txt`` en el
árbol preparado. Conserva su SHA-256 en el inventario de esa preparación.

Bridge e Installer tienen fuentes y proyectos Desktop separados del árbol
Roku: ``xupertv-desktop/bridge/XuperTvBridge.csproj`` y
``xupertv-desktop/installer/XuperTvInstaller.csproj``. Ambos apuntan a
``net48`` y a su fuente C# local. El segundo comando sólo identifica
esas fuentes y el perfil esperado: no compila ni activa un SDK. Bridge
no incorpora el canal. Installer exige la ruta y el SHA-256 del paquete
propio adjudicado, aunque conserva el nombre lógico histórico del recurso. El Installer sólo
lee el recurso embebido; no busca archivos con ese nombre en disco ni abre
la selección manual o consultas OTA. La versión que muestra la ventana
es la del propio ensamblado, separada de la compilación del canal.

Los inventarios, la estructura y las pruebas de entradas propias alimentan
el Quality Gate; no lo sustituyen ni autorizan construir. Registra el
resultado del Gate y las pruebas dirigidas del mismo corte. La construcción
de los tres distribuibles requiere autorización explícita; el preflight no
genera ninguno. Sólo cuando existan salidas autorizadas, ``desktop_check.py``
comprueba archivos explícitos mediante el contrato PE/CLR. La cualificación
en Roku físico y en Windows/net48 se acredita por separado, sin inferirla
del inventario ni de las pruebas locales.

Lista de decisión para las tres recetas propias
----------------------------------------------

1. **Fijar la entrada.** Registra el OID completo, versión de cada
   producto, herramientas y dependencias, pruebas del mismo corte y
   rutas de salida nuevas. Los comandos de la sección anterior
   comprueban insumos y fuentes: no construyen ni certifican ejecución
   nativa.

2. **Resolver el Gate sin construir.** Para Roku, valida el expediente
   concreto con ``python -B build/roku/verify_qualification_gate.py
   EVIDENCIA_JSON --action packaging``. Verifica las pruebas funcionales
   RED/GREEN, multimedia loopback y delta de fuentes reproducible. La
   política vigente ``build/roku-only/qualification_gate.json`` tiene
   ``admission: null``; el corte no admite empaquetado. Un rechazo detiene
   la receta. Un PASS del Gate tampoco sustituye la autorización explícita
   de Dirección ni la revisión de insumos Desktop.

   El envoltorio POSIX ``sh build/roku/plan_package.sh plan OID``
   produce un recibo JSON de fuentes en stdout y elimina su árbol temporal.
   ``sh build/roku/plan_package.sh check-authority OID EVIDENCIA_JSON``
   verifica el mismo Gate y fija la revisión solicitada; no escribe un
   paquete ni concede autoridad. Con la política vigente, devuelve
   código 2 y ``direction_admission_absent``. Ambas operaciones usan Git y
   Python; ``PYTHON`` permite señalar el ejecutable disponible. El control
   del envoltorio se ejecutó en Linux; no equivale a cualificación del
   envoltorio en Windows o macOS.

3. **Construir sólo en el alcance autorizado.** Las entradas siguientes
   identifican cada receta; no son una orden para ejecutarla.

   * **Roku:** ``build/roku/prepare_sources.py`` prepara el árbol propio,
     con recibo y ``NOTICE.txt``; ``build/roku/compile_sources.mjs``
     comprueba fuentes sin generar un ZIP. Ambos son controles previos,
     no un constructor de entrega. El inventario ``.agents/tools/packages.py
     plan`` tampoco construye. No recurrir a una receta histórica como
     sustituto del empaquetado propio autorizado.
   * **Bridge:** entrada SDK/MSBuild
     ``xupertv-desktop/bridge/XuperTvBridge.csproj``, para ``net48``.
     Exige la propiedad ``XprDesktopBuildAuthorized``, cuyo valor técnico
     sólo puede fijarse en el contexto de una decisión autorizada. No recibe
     el ZIP Roku ni necesita tener un Installer construido.
   * **Installer:** entrada SDK/MSBuild
     ``xupertv-desktop/installer/XuperTvInstaller.csproj``, para ``net48``.
     Además del mismo guard de construcción exige ``XprChannelPackage``
     (ruta exacta del ZIP propio ya construido y adjudicado) y
     ``XprChannelPackageSha256`` (SHA-256 de esos bytes). El recurso
     embebido conserva su nombre lógico histórico, no la dependencia del
     archivo heredado. Así, el ZIP propio precede al Installer, mientras
     Bridge tiene su propia entrada independiente.

   Para obtener ambos planes Desktop sin ejecutarlos, usa
   ``python -B build/desktop/crossbuild.py --revision OID --version A.B.C``
   desde una copia limpia del OID exacto y con la versión adjudicada.
   El plan calcula nombres de salida y argumentos MSBuild, pero declara
   ``execution: NOT_AUTHORIZED``: no restaura, compila ni escribe
   distribuibles. Define rutas de salida e intermedios aisladas por
   producto y requiere por separado las referencias net48 y la
   configuración NuGet offline verificadas. Los marcadores de autorización,
   ruta y SHA del ZIP Roku no son credenciales ni permisos.

4. **Verificar salidas y cualificar.** Reúne los tres distribuibles de la
   sección siguiente y verifica el manifiesto y sus SHA-256 contra los
   bytes e identidades del corte. Para los ejecutables, el lector
   ``.agents/tools/desktop_check.py`` recibe por separado ``--bridge``,
   ``--installer``, ``--channel``, ``--authorization``,
   ``--authorization-sha256``, ``--revision`` y ``--profile``.
   El lector verifica PE/CLR y el canal embebido sin ejecutar los archivos.
   Después registra aparte los resultados sobre Roku físico y
   Windows/net48/NTFS cuando corresponda. Las pruebas locales, los
   hashes y la presencia del recurso no demuestran uso nativo correcto,
   ni autorizan publicar o sustituir los originales.

Arquitectura objetivo del Sprint
--------------------------------

Las rutas anteriores son las vigentes para el preflight. El objetivo físico
separa los productos y las herramientas de construcción:

* ``xupertv-roku/``: fuentes del canal autónomo.
* ``xupertv-desktop/bridge/`` y ``xupertv-desktop/installer/``: fuentes y
  proyectos Desktop. Las fuentes y sus proyectos ya se trasladaron sin
  cambiar los bytes; los recibos históricos conservan las rutas originales.
* ``build/roku/`` y ``build/desktop/``: el verificador de cualificación
  Roku, el compilador de fuentes sin paquetes y el preflight Desktop
  ya se ejecutan desde estas rutas. El perfil de preparación versionado
  y los verificadores que aún tienen consumidores o recibos pendientes
  de migrar conservan sus rutas actuales.
* ``tests/roku/`` y ``tests/desktop/``: verificaciones por producto;
  ``doc/`` y ``.agents/`` conservan documentación y controles compartidos.

Una construcción autorizada deposita en ``dist/`` las tres salidas propias:
``XuperTV-Roku-<version>.zip``, ``XuperTV-Bridge-<version>.exe`` y
``XuperTV-Installer-<version>.exe``, con ``build-manifest.json`` y
``checksums.sha256``. El manifiesto identifica versiones, revisión Git de
fuentes, herramientas de construcción, dependencias y resultados de
verificación. ``build/distribution-layout.json`` declara los nombres,
campos y orden de autorización; es un contrato de entradas y salidas,
no un manifiesto de ejecución. Generar ``checksums.sha256`` después del
manifiesto con los tres distribuibles y el manifiesto, usando nombres
relativos a ``dist/``. Verificar ambos registros contra los bytes exactos
antes de cualificar. El Installer consume únicamente productos e insumos propios
adjudicados, no los binarios heredados. ``dist/`` debe quedar ignorado por Git;
el preflight no crea salidas simuladas, archivos de relleno ni paquetes.

Las rutas de compilación aún no verificadas no reemplazan las vigentes.
Preparación, Quality Gate y autorización son condiciones
distintas: sin autorización explícita no se construye. La cualificación y
la sustitución verificable de los cuatro originales quedan después de la
construcción; su historial Git se conserva.

Verificar una entrega existente
-------------------------------

Después de una construcción autorizada, usa Python 3.11 o posterior::

   python -B build/verify_distribution.py dist --revision OID_ESPERADO

Usa el OID Git completo de la decisión externa. Con ``--repo RAIZ_GIT``
puedes comprobar sin red que ese OID existe como objeto commit exacto.
Su existencia no vincula por sí sola los bytes del artefacto a esas fuentes. El verificador contrasta
los nombres, tamaños y SHA-256 de los tres archivos, el manifiesto y la
cobertura exacta de la lista SHA-256. El manifiesto debe declarar en
``dependencies.installer_roku`` la ruta relativa y el SHA-256 de la salida
Roku. No escribe archivos. Un PASS acredita consistencia de los bytes y
de la declaración de dependencia, no autenticidad de la autorización,
contenido del recurso embebido ni aceptación funcional. Verifica estos
aspectos por separado antes de una publicación o sustitución.

Retiro de referencias de la raíz
--------------------------------

El commit ``15c9f554`` retira las cuatro rutas raíz después del preflight
sin ellas. Conserva sus identidades en el recibo del retiro. La regla
vigente de publicación de bundles restringe rutas ZIP y EXE, incluidas
estas eliminaciones; el filtro revisa los nombres en todos los commits
pendientes, no sólo los archivos que siguen presentes en HEAD. Si ese
delta contiene ``15c9f554``, el control vigente lo rechaza aunque Git Gate
local pase y los blobs históricos sigan recuperables. Es una diferencia
entre retiro local autorizado y publicación remota autorizada. Mantén
el delta y el recibo ``.agents/workspace/build-engineering/runs/
coord-legacy-root-retirement/receipt.json`` sin reescribir el historial.
No se resuelve con una publicación manual para eludir el filtro; requiere
una adjudicación separada de la política de publicación.

El expediente del retiro debe identificar el commit anterior y el commit
que elimina las rutas. Debe comprobar que las comprobaciones de fuentes
funcionan sin los cuatro originales y que sus objetos siguen recuperables
desde Git, sin reescribir historia. La revisión anterior de referencia
``f36f6e55c7b4870d1217e74a16c17caf0f7f607f`` conserva estas rutas:

* ``XuperTV-Instalador.exe``
* ``XuperTV-Puente-PC.exe``
* ``XuperTV-v3-fixed.zip``
* ``XuperTV-vManguangua-fixed.zip``

La ausencia de estas rutas en una copia no acredita por sí sola un retiro
verificado. El retiro de las rutas históricas tampoco satisface el criterio
de publicación o sustitución funcional: siguen pendientes, por separado,
los distribuibles propios autorizados, su procedencia y la cualificación
aplicable. Los avisos de atribución de la raíz y del canal se conservan.

Registro histórico XPR-EXEC-02
------------------------------

Las instrucciones restantes documentan evidencia anterior al retiro, no
el flujo vigente. Las herramientas retiradas se conservan en Git en
be8bb8b59372c4b737f1e7587cbab1f64882c25f y en los cortes de sus recibos.
build/recover.sh usa el corte histórico seleccionado y no forma parte de
la admisión vigente.

XPR-EXEC-02 · WS19 a WS24. La versión experimental 2.0.50 combina
el SHA completo y el perfil. La evidencia se guarda en una revisión
posterior a la entrada que identifica.

.. image:: diagrams/build.svg
   :alt: Dos clones, validación del paquete integrado y comparación binaria

Recuperación desde objetos Git locales
--------------------------------------

Con los prerrequisitos de :doc:`/engineering/toolchain`, desde la raíz en Bash::

   # Adjudicar e instalar los lotes necesarios según toolchain.
   bash .agents/tools/bootstrap.sh --discover dotnet_and_net48
   # XPR_ACTIVATION y XPR_ACTIVATION_SHA256: valores adjudicados.
   source build/env.sh
   rev=977f4dad21ab4b706a2e883cf3ead0f6d82cc866
   bash build/recover.sh "$rev" optimized
   bash build/recover.sh "$rev" diagnostic

La recuperación usa un clon independiente del repositorio local, sin
consultar un remoto. Para preparar sólo las fuentes, añadir el argumento
``prepare`` después del perfil. No equivale a construir ni a validar
artefactos. Cada ejecución informa dónde conserva el clon y los resultados.
Verifica las ocho huellas de build/manifests del perfil seleccionado.
Para crear otro candidato desde una revisión limpia y confirmada::

   python3 -B build/candidates.py
   dir="dist/experimental/$(git rev-parse HEAD)-optimized"
   python3 -B build/candidates.py --check "$dir"
   python3 -B build/contracts.py "$dir"
   python3 -B build/reconcile.py "$dir" > /tmp/matrix.json

Usar --output con destinos nuevos en clones distintos y comparar con::

   python3 -B build/candidates.py --compare "$uno" "$dos"

Preparar clones independientes es responsabilidad del operador.
Comparar dos copias del mismo resultado carece de valor probatorio.

Resultados y alcance
---------------------

CC01–04, E01–04. :doc:`/engineering/provenance` identifica los cuatro originales
ART-001 a ART-004 en N1 individualmente. :doc:`/engineering/managed-inventory` inventaría
164 cuerpos y 8215 instrucciones. Se desensambló CIL sin convertir
métodos completos a C# ni ejecutar originales. Se desconoce el
compilador histórico exacto.

CC05–09, E05–07. research/runs/exec02/matrix.json compara A (fuentes
69e04d3 recompiladas con Roslyn actual y ZIP v3 de ese árbol), B
(binarios distribuidos) y C (optimizado). A añade atributos de versión
de prueba. Cada par muestra firmas compartidas con cuerpo coincidente
o normalizado equivalente, seguidas de las compartidas con cambios.
El JSON separa las altas y bajas.

.. csv-table::
   :header: Programa, A/B, A/C, B/C

   Puente, 14/25, 35/11, 12/27
   Instalador, 22/30, 45/12, 22/30

N2 es parcial. :doc:`/requirements/audio-selection` recupera el sondeo y la prioridad de
idioma conservando pistas adicionales. En B había un límite de cuatro
y grupos separados. Queda validar esa presentación. El instalador de C
deriva la versión del ZIP y conserva las correcciones de :doc:`/architecture/installer`.
Las firmas incluyen métodos generados. No prueban equivalencia funcional.

CC10–16, E08–13. build/profile.json selecciona C# 5, net48 y WinExe
AnyCPU. Se extraen blobs en privado. Se actualizan manifest y dos
etiquetas XML. El puente deja de anunciar v47 en el candidato. Ambos
títulos identifican el experimento. Se verifican las cadenas en PE.
El ZIP de 72 entradas usa DEFLATE 6, orden estable y fecha de 1980.
Cambian 16 rutas respecto a v3 y 11 respecto a Manguangua. En C los
dos nombres son alias de Channel.zip. El instalador integra sus
1481716 bytes bajo el nombre lógico XuperTV-v3-fixed.zip.

CC17–21, E14–16. Tres clones limpios de GitHub en rutas distintas
produjeron los mismos nueve archivos optimizados, incluidas evidencias.
Una segunda instalación del SDK reprodujo esos resultados. Dos
construcciones diagnostic coincidieron entre sí. Comparten el ZIP con
optimized y difieren en ambos PE al desactivar la optimización.
Se usó un mismo anfitrión Linux. El SBOM enumera referencias directas,
FFmpeg y Roku OS. Quedan dependencias transitivas sin fijar.
El manifiesto registra N3 al construir. La comparación posterior
acredita **N4 para Bridge.exe, Installer.exe, Channel.zip y cada
alias en ambos perfiles**. Véase también research/runs/exec02/diagnostic.json.

.. literalinclude:: ../../research/runs/exec02/reproducibility.json
   :language: json

CC22–25, E17 y E19. En el clon limpio 31 de 32 comprobaciones pasaron.
compare devolvió 1 por diferencias históricas del ZIP sin estampar.
Véanse outcomes.json, compare.log y status.json en research/runs/exec02.
Los once controles de contracts.log rechazaron nueve archivos alterados,
una entrada extra y un recurso diferente. :doc:`/architecture/transports`,
:doc:`/engineering/reach` y :doc:`/quality/experiments/lab` separan el relay de medios, la escucha y
los clientes. No se observó un túnel genérico en esos recorridos.

CC26, E18. N5 sigue abierto para todos los candidatos. Antes de N6
ejecutar los formularios en Windows aislado con servicios simulados,
verificar selección de paquete, cancelación, fallos, reproducción y
retiro de temporales. Validar el canal en simulación y preparar datos
sintéticos, registro de recursos y reversión para una prueba física
autorizada. N6 y N7 requieren decisión posterior. Se excluyen instalación,
distribución y OTA real. Faltan derechos de redistribución por verificar.

CC27–30, E20–21. Véanse :doc:`/project-management/dashboard-detail` y
:doc:`/quality/quality-detail`. Las huellas
identifican contenido. La autenticidad requiere una referencia confiable.

Candidatos tras las correcciones de recursos
--------------------------------------------

XPR-EXEC-03 conserva 977f4da como referencia experimental y selecciona
1d46b107e8f56407f8f8ebdc862860963d17285e para la siguiente validación.
Se mantiene 2.0.50 experimental. El SHA completo y el perfil distinguen
cada ejecución reproducible. Los dos perfiles de esta revisión alcanzan
N4 en Linux para el puente, el instalador, el canal y sus alias. Véanse
research/runs/exec03/optimized.json y diagnostic.json. En dos clones de
GitHub coincidieron los nueve archivos por perfil, incluida la evidencia.
No se publicó ninguno de los binarios. Desde un checkout actualizado::

   source build/env.sh
   rev=1d46b107e8f56407f8f8ebdc862860963d17285e
   bash build/recover.sh "$rev" optimized
   bash build/recover.sh "$rev" diagnostic
   python3 -B build/isolation.py

En cada directorio recuperado comprobar el instalador mediante
.agents/tools/installer_contracts.py con --candidate apuntando al directorio
y --identity al SHA seguido de -optimized o -diagnostic. La comparación
rechaza mezclar un candidato y la huella anterior. Los dos perfiles
pasaron 39 casos cada uno con recursos reales en un arnés .NET.
Los PE completos siguen sin probarse en Windows. Para el puente se
ensayaron cancelación, diagnósticos voluminosos y retiro de procesos.
Para el canal siguen pendientes la selección HLS y el reproductor real.
N5 permanece parcial en los tres.

El ensayo de aislamiento agrega al directorio temporal dos fuentes
inválidas o más, manifiestos falsos, ZIP inválidos y un EXE señuelo.
Compila con la lista explícita de fuentes y compara las salidas contra
las huellas independientes. El ZIP sólo toma las rutas de canal de
.agents/tools/packages.py. No se importa el workspace durante la construcción.

.. literalinclude:: ../../research/runs/exec03/isolation.log
   :language: text

Revalidación con identidad de sesión
-------------------------------------

XPR-EXEC-04. Para recuperar los dos perfiles y comprobar el resultado
desde un clon que contenga los nuevos manifiestos::

   source build/env.sh
   rev=8d59c27ed385af220010ad872e6efe502d9154a1
   bash build/recover.sh "$rev" optimized
   bash build/recover.sh "$rev" diagnostic

Usar la carpeta informada para cada perfil. En dist/experimental se
puede omitir --folder si ya se generó el candidato en la ruta normal::

   python3 -B .agents/tools/qualification.py --profile optimized --folder "$optimizado"
   python3 -B .agents/tools/qualification.py --profile diagnostic --folder "$diagnostico"

Dos clones independientes produjeron nueve archivos idénticos por perfil.
Las comparaciones de los cinco entregables figuran en optimized.json y
diagnostic.json bajo research/runs/exec04. N4 se mantiene para canal,
alias y ambos PE en Linux. N5 sigue parcial. La prueba del canal ejecuta
el módulo del ZIP en brs. La del instalador usa el recurso de cada PE en
un arnés. El puente se ensayó por métodos con sesiones concurrentes y
productores locales. Faltan los formularios en Windows y el reproductor
de Roku. Las versiones experimentales 2.0.50 se distinguen por SHA y perfil.

.. literalinclude:: ../../research/runs/exec04/qualification.log
   :language: text

Candidatos con proxy TS y duración
------------------------------------

XPR-EXEC-05 conserva 2.0.50 experimental. La identidad incluye revisión y
perfil. La pareja inicial de b747458 precede al ajuste del reloj.
Desde dos clones independientes se compararon todos los archivos por perfil,
los 76 miembros del ZIP, XML y scripts de ambas tareas, recurso del instalador
y alias. Por perfil pasaron 46 ventanas y 39 pruebas del instalador.
Los rechazos de los registros contracts son alteraciones deliberadas.
Tras aprovisionar según :doc:`/engineering/toolchain` ejecutar::

   rev=9b99313eb59e4a379f64b201be2e922e60f0bf67
   bash build/recover.sh "$rev" optimized
   bash build/recover.sh "$rev" diagnostic

Un tercer clon en 5795734 recuperó ambos perfiles. research/runs/exec05
conserva recovery.log, optimized.json, diagnostic.json y los resultados
de los 50 controles sobre la entrada final. Pasaron 49. compare devolvió
1 por las diferencias históricas. N4 en Linux x86-64. N5 pendiente.
Sólo se detectaron Microsoft.NETCore.App y Microsoft.AspNetCore.App
8.0.34, sin Windows nativo ni Windows Forms de .NET Framework 4.8.
No se hallaron Wine ni Mono. Faltan formularios, procesos en Windows,
entrega de eventos y reproducción física en Roku.

Ingeniería inversa y build declarativo
--------------------------------------

coord-0014 amplía explícitamente la investigación a la recuperación
integral del proceso de construcción de ART-001 a ART-004. Las cadenas,
perfiles, tareas BLD01--BLD07 y criterios de comparación se documentan
en :doc:`/engineering/build-engineering`. No se modifica el procedimiento histórico
ni se declara un nuevo N4; la vía MSBuild es candidata independiente.


Nota de cualificación XPR-TSK-ASIS-Q01-02
-----------------------------------------

Distinguir check-only (sin copia), CLI (staging previo) y API directa (ruta mutable en la referencia activa). La secuencia experimental no reemplaza el flujo efectivo.

Referencia: ``XPR-TSK-ASIS-Q01-02``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.


Nota de cualificación XPR-TSK-ASIS-Q02-01
-----------------------------------------

Los dos perfiles registran cinco artefactos cada uno: Channel.zip, dos aliases, Bridge.exe e Installer.exe. No se regeneró ninguno en ASIS-0001.

Referencia: ``XPR-TSK-ASIS-Q02-01``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.
