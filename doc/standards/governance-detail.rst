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

En clones nuevos revisar los hooks existentes antes de habilitar el
versionado con la opción local core.hooksPath. Si ya existe uno, integrar
ambas comprobaciones sin sustituirlo a ciegas::

   python3 -B .agents/tools/publication.py install
   python3 -B -m unittest discover -s .agents/tools/tests -p test_git_gate.py

El hook comprueba la intención. Antes de cada publicación revisar los
objetos efectivos desde la base publicada elegida::

   python3 .agents/tools/git_gate.py origin/main..HEAD
   git log -1 --format='%H%n%an <%ae>%n%cn <%ce>%n%n%B'
   git log --reverse --format='%H%n%an <%ae>%n%cn <%ce>%n%n%B' origin/main..HEAD

Para cada SHA contrastar con git show. Validar por lectura inglés,
imperativo, propósito y correspondencia con el cambio. Rechazar cualquier
incumplimiento incluso si pasó el verificador. Nunca reescribir historial
publicado ni forzar un envío. Seguir :doc:`/project-management/repository-management-detail`.
