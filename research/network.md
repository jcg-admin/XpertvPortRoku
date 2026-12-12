# E06–E08 · Datos de Roku y servicios externos

Lectura estática. Las rutas parten del directorio del canal. A = `source/a7f19.brs`, K = `source/72ab4.brs`, T = `components/Tasks/9c751.brs`, O = `components/Tasks/OtaKitTask.brs`, S = `components/29bd4.brs`, H = `components/17c82.brs`. Las operaciones se nombran como en el código. El kit activo determina las rutas físicas. No se extrajeron sus valores ni se establecieron conexiones.

## Contratos y trazabilidad

| Destino lógico | Solicitud y resultado utilizados | Activación, respuesta y error |
|---|---|---|
| Portal · alta | POST `snToken` con datos del dispositivo. La respuesta intermedia alimenta POST `active`. Se requiere identificador de usuario para guardar la sesión. | S:165–239. Observadores de respuesta y error en tareas distintas. Se detiene la anterior de cada tipo antes de sustituirla. |
| Portal · categorías | POST `columns` con columna raíz. Alimenta categorías. | H:320–359. Error de cuadrícula. |
| Portal · video bajo demanda | POST `filter` por columna, etiqueta y página. Alimenta la lista acumulada. | H:360–413. Si falla la carga adicional se libera la bandera de carga y se conserva lo recibido. |
| Portal · canales | POST `channels` por categoría. Alimenta el listado en vivo. | H:481–545. Durante el arranque puede pasar a la siguiente categoría. |
| Portal · detalle y episodios | POST `itemData` por contenido. | H:2818–2864, 3237–3246. El detalle admite un reintento adicional ante error de tarea y detiene la tarea al cerrar. |
| Portal · búsqueda | POST `search` con término y página 1. | H:4087–4125. Respuesta a cuadrícula o error. |
| Imágenes | SceneGraph carga URI obtenidas del artículo. Se contemplan HTTP y HTTPS, incluso sustitución de servidor. | H:2217–2358. `ready` registra servidores útiles. `failed` avanza por alternativas y vuelve una vez a la primera. Sin temporizador explícito en este manejador. |
| Actualización · kit | GET de texto hexadecimal con marca temporal y sin caché. Espera de 7 s. | O:5–49, 65–86. K:47–91 compara contra la versión empaquetada, escribe, relee y registra la ubicación si coincide. |
| Actualización · compilación | GET de manifest aun si falla el kit. Espera de 5 s. | O:51–98. Si falta la versión devuelve cero. S:277–302 anuncia un ZIP más reciente, sin instalarlo. |

## Transporte, persistencia y concurrencia

1. K:203–209 y A:71–147 construyen el cuerpo cifrado desde una plantilla, agregan encabezados y datos de seguimiento, y crean `XuperTask`. Sin kit, cuerpo o destinos, la fábrica devuelve `invalid`.
2. A:18–47, 90–134 usa los servidores del kit o diez predeterminados. Prioriza el preferido si sigue en la lista, luego el de la base y el resto sin duplicados. Genera HTTPS por ruta y servidor, con alternativas para `slbInfo` y `vodRows`, y agrega al final un candidato HTTP. Generar una URL no acredita su uso. Con seis candidatos HTTPS previos, el último queda fuera del límite de T:21–27.
3. T:4–81 usa una transferencia y un puerto de mensajes nuevos por intento. Espera 20 s para candidato único o 11 s por intento múltiple, hasta seis intentos secuenciales. La suma máxima de esperas de este último caso es 66 s, sin contar preparación. Al vencer la espera llama a `AsyncCancel`. Sin URL informa `sin_url`. Si todos fallan publica el último error. Acepta HTTP 200 cuyo cuerpo recortado empiece con llave de apertura y guarda el servidor alterno en el registro antes de validar el JSON completo.
4. A:149–171 valida el sobre y procesa los datos directos o cifrados. JSON inválido, código distinto de cero o descifrado vacío devuelven `invalid` al consumidor sin continuar la lista de servidores. Ciertos códigos activan `sessionStale`. El auxiliar `Api_LicenseGone` devuelve siempre falso.
5. S:157–164, 240–276 coordina renovación y consulta OTA. Sin sesión, la falla de alta programa otro intento en 5, 10, 20, 40 y después 60 segundos, sin límite de ciclos explícito. El éxito detiene el temporizador. Esto describe solicitudes sucesivas, no un socket continuo.
6. S:34, 265–302 y O:5–86 consultan por defecto dos recursos HTTPS de GitHub Raw en un repositorio de otro propietario. El kit puede sustituir ambas URL. Se impide otra comprobación simultánea o antes de 60 s. Cada GET exige 200 y cancela al agotar la espera. Los errores se reducen a cadena vacía. Al finalizar se invalida la caché, se borra la preferencia de servidor si hubo cambio y se evalúa renovar la sesión.

Pendiente en dispositivo autorizado con servicio simulado: medir tiempos reales, redirecciones, reutilización de conexiones por Roku OS y cancelación al cambiar de pantalla. No hay manejo manual de redirecciones en T u O. Para observabilidad basta registrar operación, índice del intento, tiempo y clase de resultado, sin cuerpos, identificadores de usuario ni encabezados.

## N-01 · Diagnóstico OTA incorrecto

- **Clasificación y confianza**. Defecto lógico de observabilidad confirmado por inspección, confianza alta. Presentación visual pendiente.
- **Flujo y precondiciones**. Actualización con respuesta no vacía, rechazada por K:64–86, y compilación remota sin aumento.
- **Reproducción por traza**. Seguir O:30–49, 57–62 con `res.ok = false`. Seguir S:277–298 con `kitUpdated = false` y `status = kit_invalido`. Consultar el consumidor en `components/03fa1.brs:25`.
- **Esperado y observado**. Se espera informar el rechazo. El código escribe «al dia» en `otaInfo` aunque el registro de diagnóstico conserva el estado de rechazo.
- **Causa e impacto**. El valor inicial de éxito solo cambia por actualización o error de red. El usuario puede interpretar que el kit se verificó correctamente.
- **Corrección y regresión propuestas**. Mapear cada estado de manera explícita, con resultado desconocido por defecto. Simular kit rechazado, actualizado, vigente y fallo de red, y verificar el texto del campo con y sin nueva compilación.
