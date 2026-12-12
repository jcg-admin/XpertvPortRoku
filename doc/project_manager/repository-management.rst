Persistencia incremental
========================

G02 · Recuperar GitHub, planear un incremento, ejecutarlo, verificar,
documentar, crear el commit según :doc:`governance`, publicar, verificar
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
