Roku-only: seguimiento de Live y VOD después de 0005
===================================================

Esta evidencia local es descendiente de ea91d6470214f55b4282b5585a5704c63d6e2cdf.
Los scripts de reproducción usan funciones productivas extraídas del perfil,
dobles de Video/transporte y datos sintéticos. No modifican ni reinstalan
Roku-only 0005 (2.0.55), ni acreditan un criterio físico.

Live: OnVideoState cambia a la fuente alterna cuando Video reporta error.
Antes, el proxy que pertenecía a la fuente previa podía cambiar otra vez
el origen mediante un error tardío. El sucesor limpia su propiedad antes
de enviar STOP, mantiene las cabeceras de la alternativa y evita el reinicio
ocasionado por ese callback. El laboratorio no prueba que esta secuencia
ocurriera en el dispositivo ni determina la causa del mosaico ausente.

VOD: el perfil futuro excluye variantes no HLS declaradas incompatibles
por el detector de hardware. El oráculo incluye AV1 sin soporte declarado,
AVC disponible con preferencia Bridge obsoleta, una capacidad AV1 desconocida
y un manifiesto HLS que puede ofrecer variantes distintas de los metadatos.
No ejecuta un temporizador de reintento ni valida compatibilidad física:
comprueba directamente la selección y la población disponible para reintento.

Para reproducir RED, pasar el ZIP 0005 a los scripts sin reinstalarlo. Para
GREEN, usar una copia del árbol fuente efectivo de dicho ZIP, aplicar primero
future-video-failover-overlay.patch y luego future-vod-codec-overlay.patch
con `git apply --unidiff-zero --whitespace=error` dentro del árbol aislado;
pasar el directorio resultante a los scripts con `--expected green`. Emplear
Node 22.16.0, brs 0.45.0 y BrighterScript 0.73.9. Los overlays se conservan
para el siguiente perfil: todavía no son parte de un candidato instalable.
No hay cambio a la configuración de BLD07 ni a un perfil publicado.

La verificación nativa sigue separada: origen autorizado que funcionó o falló,
primer cuadro, primer audio y continuidad; cambio de canal y ruta Home
se observan por separado. Autonomía sin computadora y VOD siguen pendientes.

Contrastes adicionales
----------------------

Una cabecera HLS sin segmentos no prepara una ventana reproducible. La
regresión del origen alterno comprueba el listener, admite segmentos válidos
y verifica que el origen activo avance; no interpreta una respuesta HTTP
como playing ni observa decodificación. El guard de VOD compara
explícitamente con false: capacidad desconocida no equivale a incompatibilidad.
El intérprete puede devolver código cero ante Invalid; se comprueban el
diagnóstico, las aserciones y el resumen, no sólo el código de salida.

Ejecutar el verificador de los cuatro overlays, orden e identidades sin ZIP
ni instalación desde la raíz del repositorio::

    python -B build/roku-only/check_future_overlays.py /ruta/al/brs /ruta/al/bsc

El verificador coteja el perfil fuente con el recibo Git de 0005, ejecuta
los controles RED/GREEN y compila la fuente futura. El caso de retorno cero
con excepción RED se comprueba antes de aplicar el guard triestado. La
validación física permanece NOT_RUN para estas correcciones futuras.
