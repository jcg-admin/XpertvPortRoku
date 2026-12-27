Nombres y contratos de XuperTV para Roku
========================================

El nombre base de cada archivo BrightScript productivo en
``xupertv-roku/`` usa inglés descriptivo y PascalCase, tanto para scripts
de componentes SceneGraph como para módulos compartidos en ``source/``.
Cuando un componente tiene un script local, el tipo SceneGraph, su archivo
XML y ese script mantienen la misma forma PascalCase. Los consumidores
respetan las mayúsculas de cada tipo y ruta. Las funciones nuevas usan
inglés descriptivo en PascalCase; variables, parámetros y campos propios,
camelCase; constantes, UPPER_SNAKE_CASE.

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

La regla aplica a fuentes BrightScript de producto y sus referencias
vigentes; no renombra herramientas, fixtures, contratos externos,
identificadores de protocolo, claves persistentes ni evidencia archivada.
Registrar las equivalencias por revisión y separar los traslados de los
cambios funcionales; verificar referencias, conservación de bytes cuando
el traslado sea puro y compilación con el perfil vigente.

No se exige TDD retroactivo ni se fabrican resultados RED para cambios
históricos o renombres sin alteración funcional. Se preservan y vuelven a
ejecutar las pruebas existentes que cubran el alcance afectado. Las nuevas
correcciones funcionales requieren una regresión reproducible que distinga
el defecto y la corrección; la verificación local no acredita aceptación
física.
