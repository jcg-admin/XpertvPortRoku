L02 · Recuperación entre sesiones
=================================

En XPR-INIT-01 se conservó trabajo en work sin acreditar envío. Al iniciar
XPR-INIT-02, ls-remote sólo anunció main en 8656d3b y la API no encontró
ninguno de los dos SHA locales. Un clon nuevo habría omitido ambos avances.
Se omitió el paso de publicación. No hay evidencia de una denegación previa.
La escritura funcionó en esta sesión.

Se conservaron los árboles y se regularizaron sólo commits inéditos.
Correspondencias verificadas con git diff --exit-code antes de publicar::

   b8451e9ab3b62111b64c7273ae7943d42a4fefa9
   60dde2aeaad7579c85d13ed84d5016ab170926f2
   árbol 619291db129913cf4c157238ff68e34542f6b96f

   46c58e8fdda462a8fd5e99fd0fcd5e0407f08b7d
   50f079e74f13dbf6451445be40fea23c30587ef2
   árbol 62b07a6cb53d8ca62b20f8c58944f72cdfface6a

El primer push y ls-remote confirmaron 50f079e. La referencia origin/work
faltaba incluso después del fetch porque el refspec cubría sólo main.
Agregar work al refspec y repetir fetch permitió conciliar las puntas.
Aplicar G01 y G02 en cada sesión. Las bitácoras históricas retienen los
SHA observados. Las pruebas activas usan la revisión recuperable.

Conservar por separado la evidencia de :doc:`/quality/quality-detail`, la diferencia
esperada del paquete y los códigos de cada verificación. Un intérprete
aislado no acredita compatibilidad física. Consultar :doc:`/quality/recovery-verification`.
