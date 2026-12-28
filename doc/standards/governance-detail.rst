Autoridad de Git
================

G01 · XPR-INIT-02. Aplica a toda creación de commits, incluidos agentes,
herramientas e integraciones. Conservar el historial publicado. Escribir en
inglés con estilo Tim Pope. Prohibidos Conventional Commits y sus variantes.

1. Separar asunto y cuerpo con una línea vacía.
2. Usar hasta 50 caracteres en el asunto.
3. Empezar con mayúscula.
4. Omitir el punto final del asunto.
5. Usar el imperativo.
6. Limitar cada línea del cuerpo a 72 caracteres.
7. Explicar el cambio y su razón, con consecuencias cuando corresponda.

Pasar siempre las cuatro variables explícitas. Ejemplo para un archivo
de mensaje revisado::

   GIT_AUTHOR_NAME="Nestor Monroy" \
   GIT_AUTHOR_EMAIL="46802445+NestorMonroy@users.noreply.github.com" \
   GIT_COMMITTER_NAME="jcg-admin" \
   GIT_COMMITTER_EMAIL="169318663+jcg-admin@users.noreply.github.com" \
   git commit -F "$message_file"

Instalación y alcance de los hooks
---------------------------------

Un archivo nativo terminado en ``.sample`` no está activo. Revísalo, no
lo renombres ni lo ejecutes por rutina. En las plantillas de Git,
``pre-commit.sample`` revisa errores de espacios en el índice y puede
restringir nombres no ASCII; ``commit-msg.sample`` detecta firmas
``Signed-off-by`` repetidas; ``pre-push.sample`` rechaza mensajes WIP; y
``pre-rebase.sample`` protege ramas ya integradas a la rama de publicación
del ejemplo. El ejemplo ``pre-merge-commit.sample`` delega en el
``pre-commit`` ejecutable antes de un commit de fusión. Son referencias
de comportamiento, no reglas de XPR.

En cada clon, revisa primero la configuración efectiva y los hooks
locales. Si ya hay un hook activo o un ``core.hooksPath`` ajeno, concilia
sus comprobaciones; no los sobrescribas a ciegas::

   git config --show-origin --get core.hooksPath
   git rev-parse --git-path hooks
   git ls-files --stage -- .githooks

Para ingeniería local, una vez conciliado, activa el directorio
versionado con ``git config --local core.hooksPath .githooks``. Para
preparar la publicación, verifica el ``origin`` canónico del repositorio,
revisa los demás remotos y utiliza el instalador G02 vigente::

   python3 -B .agents/tools/publication.py install
   python3 -B .agents/tools/publication.py check
   python3 -B -m unittest discover -s .agents/tools/tests -p test_git_gate.py
   python3 -B -m unittest discover -s .agents/tools/tests -p test_git_hook_attributes.py

Los cinco hooks POSIX declarados en ``.gitattributes`` conservan LF al
hacer checkout. La regla no cambia el final de línea de otras rutas ni
ordena renormalizar históricos. El modo ejecutable debe mantenerse en
el índice Git. Las pruebas de checkout con configuración CRLF en Linux
no acreditan ejecución nativa en Git Bash/Windows.

Límites de validación y publicación
------------------------------------

Un control previo al commit debe leer la diferencia del índice, no
mezclar cambios sin preparar. Un RED deliberado se registra como prueba
reproducible junto con su resultado esperado; no habilita pasar por alto
los controles del commit ni publicar un fallo sin adjudicar. El mensaje
conserva el control Tim Pope y la revisión humana de inglés, imperativo,
propósito y efecto. Antes de publicar, verifica el intervalo exacto entre
la referencia remota confirmada y HEAD, no una base fija como
``origin/main`` si ésa no es la rama de destino::

   python3 -B .agents/tools/git_gate.py "$published_oid..HEAD"
   git log --reverse --format='%H%n%an <%ae>%n%cn <%ce>%n%n%B' "$published_oid..HEAD"

La presencia de un hook versionado no acredita su activación en un clon.
La regresión del asunto ``Trace versioned delivery and qualification``
comprueba que, sin activación, Git puede crear el commit con cuerpo vacío;
activado, ``commit-msg`` lo rechaza. El Git Gate del rango completo debe
terminar con código cero, aun si el último commit es válido. No canalices
su salida a un resumen que oculte ese código antes de entregar un bundle.

La protección del historial publicado se refiere a los commits
alcanzables desde la referencia publicada confirmada. No reemplazar
esos commits ni forzar un envío, aunque la secuencia local parezca
equivalente. La ingeniería no publicada puede revisarse en una copia
aislada, conservando las evidencias y sin afectar una referencia
publicada. Si no se conoce la base publicada con certeza, verifica la
custodia y la autoridad antes de reescribir.

La publicación requiere autorización separada y sólo se dirige al
``origin`` canónico. La protección de un hook no autoriza la operación,
no garantiza la ejecución en plataformas no probadas y no sustituye el
Quality Gate. Sigue :doc:`/project-management/repository-management-detail`.

Ramas y contraste de responsabilidades
--------------------------------------

La rama de destino debe ser la autorizada para la operación concreta.
Los encargos aislados preparan incrementos con base y rutas explícitas;
Coordinación verifica su combinación e integra por avance rápido. Un
lote local no abre una rama remota ni autoriza un PR. G02 sigue
aplicando a la escritura remota. Una transición de ramas, revisores
obligatorios o política de publicación requiere decisión expresa de
Dirección; no se activa por adoptar una plantilla o por una referencia.

Como contraste autorizado, se revisaron las definiciones de planificador
y revisor de ``prei.agents.7z``, la separación entre gestión y aceptación
del cliente de ``schafe-vorm-fenster-www.agents.7z``, y la revisión de
fronteras y decisiones de ``minecraft-network.agents.7z``. En
``minecraft-network-main.zip`` se revisaron ``.github/CODEOWNERS`` y la
plantilla de PR: distinguen dueño de ruta y comprobaciones del cambio.
Se adoptan esas distinciones en los perfiles existentes, no archivos
ajenos, reglas de commits, ramas, protección o automatizaciones. Las
fuentes de gestión y verificación siguen en el repositorio; no se crea
otro tablero.
