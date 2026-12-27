Nombres y contratos de XuperTV para Roku
========================================

Los archivos propios de BrightScript (``.brs``) y BrighterScript
(``.bs``) usan un nombre base descriptivo en inglés y PascalCase. La regla
abarca producción y código de prueba propio, incluidos los fixtures y mocks
escritos en esos lenguajes. Los tipos SceneGraph, sus archivos XML y sus
scripts locales mantienen el mismo nombre PascalCase; los consumidores
respetan la grafía exacta de cada tipo y ruta. Las funciones y subrutinas
propias usan PascalCase; los parámetros, las variables y los campos
propios usan camelCase; las constantes usan UPPER_SNAKE_CASE. No se
trasladan por defecto las convenciones de Python a código Roku.

Los códigos internos de error son snake_case en inglés. Los menús, géneros,
botones, etiquetas y mensajes visibles permanecen en español de México. Los
datos recibidos del proveedor y las claves persistentes no se traducen. En
VOD, tag determina el filtro; name preserva la identidad histórica y
displayName modifica únicamente la etiqueta.

Las herramientas usan equivalencias declaradas, no deducciones por nombre
de archivo. Los perfiles, recibos y artefactos históricos conservan sus
nombres fijados por revisión. Las pruebas locales no son aceptación física.


Alcance de aplicación
---------------------

Se conserva la grafía exacta de nombres y datos externos, contratos,
identificadores de protocolo, claves persistentes, dependencias de terceros
y evidencia histórica. Un fixture que reproduce un contrato externo no
cambia los nombres del contrato. No se exige renombrar herramientas de
otros lenguajes ni normalizar retrospectivamente rutas archivadas.

Antes de confirmar, revisa las altas y los renombres preparados en el
índice Git (``git diff --cached --name-status -M``). Para cada destino
propio comprueba su nombre, las referencias activas afectadas y, cuando
corresponda, la coincidencia de tipo SceneGraph, XML y script. Un cambio
sólo de mayúsculas también debe quedar reflejado en el índice. Si Git
presenta el traslado como baja y alta, comprueba ambas rutas. El pre-commit
rechaza rutas nuevas con nombres fuera de la regla, sin bloquear ediciones
en rutas ya inventariadas. El ingreso posterior de referencias externas
de nombre no conforme debe adjudicarse individualmente; no hay excepciones
automáticas por directorio. Registra las
equivalencias por revisión, separa el traslado del cambio funcional y
verifica compilación, pruebas y conservación de bytes en traslados puros.

Esta norma apoya la integración del
`:download:`Sprint de distribución propia <../project-management/planning/backlog/own-distribution-sprint.json>`
sin cambiar su objetivo ni sustituir los criterios funcionales, de
construcción o de cualificación de sus entregables.

No se exige TDD retroactivo ni se fabrican resultados RED para cambios
históricos o renombres sin alteración funcional. Se preservan y vuelven a
ejecutar las pruebas existentes que cubran el alcance afectado. Las nuevas
correcciones funcionales requieren una regresión reproducible que distinga
el defecto y la corrección; la verificación local no acredita aceptación
física.
