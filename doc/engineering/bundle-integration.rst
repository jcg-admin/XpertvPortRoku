.. _xpr-bundle-integration:

Integración local de bundles Git
================================

El ejecutor vigente es ``.agents/tools/integrate_bundles.py``. Su destino
operativo es la copia local de ``jcg-admin/XpertvPortRoku`` en la rama
``xpr-coord-operational-milestone``. ``--repo`` identifica la copia **que se
quiere avanzar**, no la carpeta de descargas. La herramienta no selecciona la
rama automáticamente: ``plan`` y ``apply`` operan sobre la rama local que
esté abierta. Corrige una rama equivocada antes de invocarla.

Usa Python 3 y Git disponibles en la terminal. Conserva los bundles y, si
se entregó, el manifiesto al lado de los bundles, **fuera de la copia Git**.
Usa el ejecutor y su ``git_gate.py`` vecino desde una revisión verificada que
ya los incluya; si la copia destino es anterior, usa una segunda copia
verificada e indica el destino con ``--repo``.

Planear y aplicar
-----------------

En Windows PowerShell, ajusta las rutas locales y toma el commit objetivo del
recibo autorizado, no del nombre o de la fecha del bundle:

.. code-block:: powershell

   $Repo = 'C:\Work\XpertvPortRoku'
   $InputDir = 'C:\Downloads\XPR bundles'
   $Tool = Join-Path $Repo '.agents\tools\integrate_bundles.py'
   $Target = Read-Host 'Commit objetivo autorizado'
   $Branch = 'xpr-coord-operational-milestone'
   if ((git -C $Repo branch --show-current) -ne $Branch) { throw 'Wrong local branch' }
   python -B $Tool plan --repo $Repo --bundle-dir $InputDir --target $Target
   if ($LASTEXITCODE -ne 0) { throw 'Bundle plan failed' }

En Git Bash, las mismas comprobaciones y entradas:

.. code-block:: bash

   repo='/c/Work/XpertvPortRoku'
   input_dir='/c/Downloads/XPR bundles'
   tool="$repo/.agents/tools/integrate_bundles.py"
   read -r -p 'Commit objetivo autorizado: ' target
   test "$(git -C "$repo" branch --show-current)" = xpr-coord-operational-milestone || exit 1
   python -B "$tool" plan --repo "$repo" --bundle-dir "$input_dir" --target "$target" || exit $?

Si hay manifiesto entregado, en la misma llamada sustituye
``--bundle-dir $InputDir`` por ``--manifest (Join-Path $InputDir 'manifest.json')``
en PowerShell, o ``--bundle-dir "$input_dir"`` por
``--manifest "$input_dir/manifest.json"`` en Git Bash. Las opciones de entrada
son excluyentes. La autoridad de SHA-256 es ``external_manifest`` sólo cuando
se verifica el manifiesto entregado. Sin él, la herramienta reporta
``calculated_no_external_manifest``: el hash calculado no autentica una entrega.

Revisa el JSON y los cambios propuestos. Deben coincidir rama, ``original_head``
y ``target``; espera ``fsck: passed`` y el resultado de Git Gate. El campo
``human_git_review: pending`` no desaparece por un PASS técnico. Si el
resultado es ``ready`` y el avance está autorizado, repite **la misma llamada**
con ``apply`` en lugar de ``plan``. Comprueba que el JSON marque ``applied``, que
``git rev-parse HEAD`` coincida con el objetivo completo y que
``git status --short`` esté vacío. Si ya es ancestro de HEAD, el resultado
``already_integrated`` conserva el avance local posterior; no hay que aplicar
ni retroceder.

Entradas, autoridad y casos
---------------------------

* ``--target`` admite un prefijo hexadecimal en minúsculas de 7 a 40
  caracteres. Con manifiesto debe corresponder a su ``target``; sin
  manifiesto selecciona un destino alcanzable desde un bundle verificado
  o ya integrado. Sin destino explícito en modo directorio se exige una
  única punta máxima y no pueden quedar prerrequisitos sin resolver.
* Un manifiesto usa ``schema: xpr_git_bundle_chain_v1`` y sólo contiene
  ``schema``, ``base``, ``target`` y ``bundles`` (lista no vacía).
  Cada entrada contiene sólo ``path``, ``sha256``, ``base`` y ``head``.
  Los commits son SHA completos de 40 hexadecimales en minúsculas y
  ``sha256`` tiene 64. ``path`` es relativo POSIX al directorio del
  manifiesto: no una ruta absoluta ni con separadores de Windows.
* Las entregas pueden llegar fuera de orden. Los bytes repetidos se
  identifican como ``duplicate``; no se duplican commits. En modo directorio
  con destino explícito, ``extends_target``, ``extra_off_target`` e
  ``incomplete_unselected`` señalan entradas no necesarias para esa entrega,
  no una adjudicación general de esas entradas.
* No fuerces una copia divergente, con cambios, en HEAD separado, con una
  operación Git en curso o con colisiones de mayúsculas/minúsculas. Conserva
  cambios y commits en la copia actual; resuelve la divergencia aparte o usa
  una copia limpia sobre la genealogía autorizada. Si faltan prerrequisitos,
  SHA o alcance verificable, recupera los archivos y su recibo; no cambies
  el destino ni reinicies la rama para hacer pasar la revisión.

Antes de transferir, comprueba que el área temporal y el destino
autorizado estén accesibles y tengan espacio e inodos suficientes.
Si falta capacidad o acceso, detén el relevo, conserva el original
bajo custodia y coteja HEAD y estado del árbol antes de reintentar.
Registra el impedimento y las identidades necesarias para retomar;
una copia parcial no se marca como verificada ni entregada. No
liberes el relevo hasta verificar el destino autorizado y los bytes
completos, sin sustituir el repositorio ni el original de custodia.

``plan`` verifica en un laboratorio temporal y no cambia referencias ni
archivos de la copia destino. ``apply`` repite la verificación, comprueba que
no cambió la copia y sólo avanza por fast-forward; importar objetos no es
lo mismo que haber avanzado la rama. Ninguno de los dos publica. El código
de salida ``0`` significa operación concluida (incluido ``already_integrated``);
``2`` rechaza sintaxis, entradas, integridad, política o ejecución. En errores
operativos revisa ``detail`` del JSON en stderr (la sintaxis inválida usa
la ayuda de argumentos). No deduzcas éxito de la presencia de objetos
importados: comprueba HEAD y estado de la rama.

``publish`` es una operación separada que no acepta entradas de bundles.
Sólo corresponde a una publicación explícitamente autorizada hacia
``origin/refs/heads/xpr-coord-operational-milestone``; no se ejecuta como
parte de este procedimiento local.

El control recorre los cambios de todos los commits pendientes, no sólo
el delta entre el origen y el destino. Si rechaza una publicación, el
campo detail del JSON identifica la ruta, la operación y el commit. La
excepción de retiro se limita a las cuatro rutas raíz autorizadas que
existían en la base publicada y no existen en la revisión objetivo. No
autoriza modificarlas, reintroducirlas ni mover sus contenidos. Tampoco
cambia las restricciones de BLD07, custodia privada u OTA.

Relevo de evidencia por carril
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Para ``PUBLIC_VERIFY`` entrega la base y punta Git completas, comandos,
salidas depuradas y huellas de los resultados que sí se verificaron.
No entregues credenciales, insumos de laboratorio ni ubicaciones de
custodia privada. Una comprobación pública no acredita ejecución
del proveedor ni confiere autorización de publicación.

La evidencia privada de pruebas permanece bajo custodia autorizada,
separada del flujo público y de cualquier rama ``test`` propuesta.
Registra su identidad y acceso en el expediente previsto, no en
una salida pública. Custodia, verificación y autorización son
decisiones distintas. Usa el flujo de :doc:`build` sin extenderlo
a empaquetado, instalación o promoción por inferencia.

Cuando las rutas no se superponen, el dueño puede continuar mientras
Calidad reproduce desde una copia aislada con base y punta exactas.
El autor no verifica su propia entrega. Si cambia el árbol combinado,
repite el control afectado antes de adjudicar su evidencia, conforme
al :doc:`/quality/qualification-register`. Esto no habilita ramas ni
concede aceptación.

Nueva cualificación de fines de línea
-------------------------------------

En Windows/Git Bash, el corte b5653d15 obtuvo 14/15 en el primer
intento de integración y 18/20 en el segundo intento combinado, con la
publicación simulada en 5/5. Fallaron la prueba de colisión de mayúsculas
y, de forma intermitente, el avance de bundles fuera de orden.
En el corte c877f228, Dirección obtuvo 20/20 en Windows/Git Bash
(15 de integración y 5 de publicación simulada, 81.311 segundos).
No reaparecieron los fallos de nombres o de fines de línea.
Dirección confirmó en deb6dadb el 21/21 en Windows/Git Bash y la
publicación efectiva de 132 commits. La aceptación se limita al
integrador verificado; no cierra el frente de automatización ni Quality Gate.

Desde la raíz, en PowerShell o Git Bash, ejecuta la suite sin cambiar
la configuración de Git de la máquina::

   python -B -m unittest discover -s .agents/tools/tests -p 'test_integrate_bundles*.py' -v

Para aislar los 15 casos de integración, usa::

   python -B -m unittest discover -s .agents/tools/tests -p test_integrate_bundles.py -v

La suite de publicación simulada es independiente::

   python -B -m unittest discover -s .agents/tools/tests -p test_integrate_bundles_publish.py -v

Los controles locales requieren una copia limpia y conservan únicamente
core.autocrlf, core.eol y core.safecrlf al revisar o actualizar el checkout.
Los comandos de objetos siguen aislados de esa configuración. Guarda el
conteo y la salida por revisión para la adjudicación Windows; una
reproducción local satisfactoria no sustituye ese resultado. La suite
actual suma un control de rechazo previo al push, no ejecutado en
aquella campaña Windows. Los fixtures
ordinarios declaran sus opciones en cada repositorio temporal. La prueba
de colisión verifica el árbol por objetos Git, sin crear directorios que
sólo difieran por mayúsculas en el checkout.

Revisión de evidencia antes de publicar
---------------------------------------

Verifica el delta completo desde el OID remoto confirmado, no sólo el
último commit. Con la referencia remota reportada para este corte::

   git diff --check 337a80c..HEAD

No continúes con la publicación si Git devuelve un código distinto de
cero. Una bitácora versionada debe conservar los diagnósticos, pero no
agregar espacios de formato al final de sus líneas. Si un generador
aplana saltos de línea, recorta sólo el sufijo de formato que introduce.
Si el formato cambia después de versionar, conserva el OID Git y el
SHA-256 del original, registra el nuevo digest y corrige por medio de un
commit adicional. No cambies la política de whitespace ni reescribas
commits para pasar el control.

Criterio de automatización multiplataforma
------------------------------------------

Preferir POSIX Shell para orquestaciones Git sencillas y lineales, sin
convertir el shell en analizador de datos. Git sigue siendo la autoridad:
resuelve la raíz y los OID, verifica bundles y prerrequisitos, compara
ancestros, valida objetos, aplica el avance rápido y comprueba la referencia
remota. El integrador existente ya delega esas operaciones a Git.

Se conserva un solo integrador, escrito en Python y basado en la biblioteca
estándar. POSIX no especifica un analizador JSON con rechazo de claves
duplicadas, cálculo SHA-256 sobre el archivo completo ni plegado de
mayúsculas Unicode para comparar nombres. El shell POSIX tampoco conserva
registros separados por NUL en variables ni dispone de un lector con
delimitador NUL estándar. Estos registros permiten inspeccionar nombres
Git arbitrarios sin separar mal rutas que contengan saltos de línea.
Los plazos de procesos, el directorio temporal aislado y la limpieza
ante errores también requieren código adicional o utilidades no portables.
Git Gate y los controles de publicación existentes seguirían requiriendo
Python incluso con un orquestador alterno.

No migrar plan/apply/publish mientras no exista una reducción comprobada
de dependencias o de complejidad. Si se propone una sustitución, exigir
equivalencia en Linux, macOS y Git Bash de Windows antes del retiro del
ejecutor vigente: resultados JSON, discrepancias de manifiesto, cadenas
fuera de orden, checkout sucio, divergencias, colisiones y EOL LF/CRLF.
