# Roku-only 0003: instalación y matriz funcional

**Alcance:** aplicación completa en Roku Express 3930RW. Todos los resultados
físicos de esta entrega están **NOT_RUN**. No promover ni ejecutar OTA.
Los resultados del canal diagnóstico no se trasladan a esta aplicación.

## Instalar y revertir

1. Verifique en PowerShell:
   `Get-FileHash .\XuperTV-Roku-only-candidate-0003.zip -Algorithm SHA256`.
   Compare con el SHA-256 de la entrega, sin descomprimir ni modificar.
2. Abra en su navegador la dirección que muestra **su Roku** en modo
   desarrollador. Inicie sesión en **Development Application Installer**
   como `rokudev`, con la contraseña que configuró en el Roku. No la comparta.
3. Use **Upload** y **Install** (o **Replace**, si ya hay una app de desarrollo).
   Hay un solo espacio de sideload: guarde antes el ZIP anterior verificado.
   Confirme que arranca el candidato Roku-only 0003, manifest 2.0.52.
4. Apague la PC antes de los casos de autonomía. El equipo usado para
   instalar no forma parte de la ejecución. Use sólo fuentes y cuenta
   de prueba autorizadas; no pruebe accesos ni credenciales no autorizados.
5. Si el canal no arranca o hay una regresión bloqueante, anote el primer
   punto de falla y vuelva a instalar manualmente el ZIP anterior
   verificado. No borre cuenta, configuración ni claves del Roku como
   parte de la reversión.

Referencia: [Activating developer mode, Roku](https://developer.roku.com/dev/docs/developer-setup).

## Casos

| ID | Ejecutar | Evidencia mínima / resultado esperado |
| --- | --- | --- |
| RO-01 Arranque | Instalar y abrir; volver a Inicio y reabrir. | La pantalla inicial pasa a autenticación o catálogo según sesión legítima. Sin espera infinita, cierre ni tarea OTA. |
| RO-02 Autenticación | Usar una cuenta/prueba autorizada que requiera el flujo legítimo. Reabrir con sesión válida. | Registro/activación exitosos y catálogo habilitado; sesión vigente reutilizable. Si no hay autorización o no se reprodujo la activación, registrar NOT_RUN para ese alcance. |
| RO-03 Catálogo | Abrir dos categorías, paginar, buscar y regresar. | Resultados de la categoría vigente, sin confundir páginas, cargar duplicados ni mostrar respuestas anteriores. |
| RO-04 TV en vivo | Abrir dos canales HLS compatibles y volver al primero. | Imagen visible, avance real, audio audible y cambio de canal sin audio residual ni bloqueos. Medir primer cuadro con cronómetro; no usar HTTP 200 como sustituto. |
| RO-05 VOD | Abrir VOD compatible; pausar, reanudar, buscar una posición y salir. | Video y audio, posición avanza y seek/reanudación coherentes; sin computadora ni transcodificación. |
| RO-06 Audio | Elegir dos pistas audiblemente distinguibles, luego cambiar de canal o variante. | Confirmar sonido y pista efectiva; no basta que cambie el texto del selector. |
| RO-07 SubRip | Usar un VOD autorizado con dos cues identificables. Probar mostrar, cambiar pista y apagar. | Cues visibles dentro de su ventana, pista vigente, Off los retira sin reiniciar. La descarga no prueba presentación. |
| RO-08 Sin computadora | Apagar la PC y todos los servicios Bridge/FFmpeg/Installer; abrir, autenticar si procede, consultar y reproducir compatible. | Flujo de red del Roku completo; el equipo usado para sideload permanece apagado. Corresponde a `without_computer`. |
| RO-09 Sin Bridge | Probar perfil sin preferencia y, si ya existe de una instalación legítima, con preferencia antigua. | Reproducción compatible y ausencia de configuración/peticiones/tareas Bridge. Si no existe preferencia antigua, subcaso NOT_RUN. Si no se puede observar la red, separar reproducción observada de ausencia de tráfico comprobada. Corresponde a `no_bridge`. |
| RO-10 Cambio de red | Pasar de red A a B autorizadas, ambas con DHCP; repetir arranque, catálogo y video sin reinstalar. | Funciona tras cambiar la dirección, sin IP fija, SSID ni edición de perfil. Reportar sólo A/B, no las direcciones. Corresponde a `network_and_address_change`. |
| RO-11 Recuperación | Interrumpir/restaurar red del Roku durante consulta y durante reproducción, por separado. | Error recuperable; al restaurar, datos vigentes y reproducción reanudable, sin respuesta tardía que sustituya la vista ni fallback Desktop. Corresponde a `connectivity_recovery`. |
| RO-12 Incompatible | Con hardware confirmado no compatible: HEVC más alternativa AVC, luego sólo HEVC. | Con alternativa reproduce AVC; sin alternativa muestra aviso comprensible y no crea bucle, Bridge ni conversión. Si capacidad o fuente no se verifican, NOT_RUN para ese subcaso. Corresponde a `incompatible_content`. |
| RO-13 Funciones conservadas | Probar favoritos, historial y PIN con datos sintéticos autorizados y sin cambiar reglas del dispositivo. | Se conservan navegación, persistencia esperada, selección y cancelación; no divulgar PIN. |
| RO-14 Incompatible → compatible | Abre un título con HEVC incompatible; cancela y prueba otro compatible. Repite aceptando la búsqueda sin alternativa, vuelve a catálogo y abre el título compatible; prueba también el cambio de episodio y el paso a TV en vivo. | El aviso anterior no permanece; Reproducir inicia sólo la selección vigente y una sola vez. El segundo título no hereda VOD-005. Confirma primer cuadro y avance; audio se adjudica aparte. |

| RO-15 Master VOD mixto con calidad incompatible | Fuente autorizada con master AVC 720/1080p y HEVC 2160p; usar dispositivo con HEVC no admitido y preferencia de calidad 2160p en los datos de prueba. | Video AVC visible y avance; degradar calidad es correcto. Confirmar URL sólo mediante etiqueta depurada; no enviar URL ni encabezados. |
| RO-16 Catálogo contradictorio | Ficha con etiqueta HEVC y master autorizado que contiene AVC compatible; usar modo de catálogo que priorice H.264. | La ficha sigue accesible; la clasificación preliminar no bloquea la variante AVC. Si hay aviso, continuar búsqueda con la selección vigente. |
| RO-17 No hay variante compatible | Contrastar master únicamente HEVC conocido con un master de CODECS desconocido o un error de transporte. | Sólo el master inspeccionado y enteramente incompatible se rechaza como códec; no se confunde incertidumbre con incompatibilidad. |
| RO-18 HLS con grupos separados | Master con AUDIO o SUBTITLES externos, y listas de medios directas de control. | Conservar el master cuando bajar a una lista hija perdería grupos. Registrar pistas, audibilidad y subtítulos por separado; no atribuir a este corte un filtrado que no implementa. |

Registre por caso: ID, revisión, modelo/OS/build comercial, tiempo relativo,
esperado, observado, resultado `PASS|FAIL|REVIEW|NOT_RUN` y referencia a evidencia
depurada. Separe reproducción, audibilidad, subtítulos y transporte. Para latencia
registre el primer cuadro visible y si es inicio frío o reapertura. Si se emplea
observación de red, compare sólo conteos/etiquetas locales, no envíe capturas.

No adjunte al proyecto video, audio, capturas sin depurar, credenciales,
identificadores, SSID, IP, MAC ni URLs completas. Un PASS parcial no concede
aceptación de C06 ni de los cinco criterios de autonomía.
