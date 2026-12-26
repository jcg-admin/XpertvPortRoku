# Identidad y raíz del producto Roku

La raíz vigente es `xupertv-roku/`. Dentro del paquete, los nombres
`manifest`, `source/`, `components/` y los URI `pkg:/` son independientes
del nombre de esa carpeta. El título comercial sigue siendo **XuperTV**.
La proyección de fuentes sigue en **2.0.56**; no es otra compilación
instalable ni sustituye a Roku-only 0006.

## Autoridad de versión

`build/roku-only/product_identity.json` es la entrada de versionado para
el árbol vigente. `product_identity.py --stamp` actualiza la proyección
del manifest; el verificador detecta si no coincide. Ajustes, Inicio y
la versión visible en depuración leen `roAppInfo.GetVersion()` mediante
`AppVersionLabel`; el fallback no inventa una versión.

Retiramos `subtitle` como decisión de identidad de XuperTV. La
[referencia oficial del manifest](https://developer.roku.com/dev/docs/channel-manifest)
todavía lo enumera de forma opcional; no se infiere una prohibición del SDK.
La [referencia de ifAppInfo](https://developer.roku.com/dev/docs/ifappinfo)
describe la versión derivada del manifest. Las convenciones de árbol y
construcción se contrastaron con los repositorios públicos de
[Playlet](https://github.com/iBicha/playlet),
[Emby Roku](https://github.com/MediaBrowser/Emby.Roku) y
[Maestro Roku Sample](https://github.com/georgejecook/maestro-roku-sample),
además de los [ejemplos SceneGraph de Roku](https://developer.roku.com/dev/docs/developing-scenegraph-applications).
No se incorporó código de esos proyectos.

## Atribución e identidad técnica

El valor histórico de `copyright` contenía una mención de edición,
no una licencia. La mención exacta y el aviso existente en
`source/c31d8.brs` se conservan en `xupertv-roku/NOTICE.txt` y en Git.
La eliminación de esas etiquetas de la interfaz no transfiere titularidad
ni acredita licencias para publicación. Los iconos y recursos no cambian.

El movimiento fue 100 % idéntico en 79 archivos. El cambio posterior se
limita a metadatos y presentación; no toca claves, identificadores de
cuenta, sesión, secciones de registro, contenidos persistidos, firma,
el ID del canal o las rutas remotas de OTA. Las herramientas Desktop
vigentes apuntan a la raíz nueva; su código C# y sus endpoints no se
modifican. No se realizó una prueba física de persistencia.

## Verificación y reproducción local

```sh
python -B build/roku-only/product_identity.py
python -B build/roku-only/verify_product_identity_stage.py --toolchain /ruta/al/toolchain-bsc
python -B -m unittest discover -s build/roku-only -p test_channel_identity.py
```

El verificador reconstruye el perfil post-0006 en un directorio temporal,
valida la identidad visible y los campos no visuales y compila sin
empaquetar ni instalar. Las recetas históricas, manifiestos de paquetes
y bitácoras conservan sus revisiones y rutas originales. El constructor
de candidatos históricos debe recibir la revisión histórica exacta;
la verificación vigente no lo invoca. El Quality Gate sigue bloqueando
nuevos ZIP, LAB y solicitudes físicas.
