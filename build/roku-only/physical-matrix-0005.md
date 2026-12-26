# Roku-only 0005 (2.0.55): cualificación pendiente

0005 es un candidato completo, no una variante de LAB. Integra la
entrega de ventanas Live sin lecturas redundantes cuando ya avanzan, la
ruta maestra con sus cabeceras, el retiro del proxy antes del traspaso
directo y de Live a VOD, el plazo de buffering que no se rearma en la
misma generación y el rechazo de posición cuando no hay contenido.
No incorpora las marcas de LAB ni herramientas de escritorio. No es
evidencia de que esas correcciones resuelvan por sí solas el fallo físico.

Verifique el SHA-256 publicado del archivo antes de instalar. Desde el
repositorio con el recibo del candidato integrado, sin conexión al Roku:

    py -3 -B .\tests\roku\native\run_native.py verify --archive "$zip" --version 2.0.55

Dirección decide si reemplaza el slot y, si lo hace, usa el instalador
de desarrollo de su dispositivo, no el monitor. Conserve 0004 y LAB para
comparación y reversión. No borre ajustes, credenciales ni el registro.
Use las mismas fuentes autorizadas y condiciones comparables, no publique
direcciones, identificadores, URLs ni nombres de canales.

1. Seleccione por separado el canal que antes reprodujo y el que mostró
   pantalla negra. Registre primer cuadro y primer audio de cada uno.
   Si arranca, observe 90 s y anote cortes. Si no arranca, registre si
   vuelve a una vista previa o si queda en negro, sin inferir códec
   o ruta del proveedor.
2. Haga un cambio manual entre ambos y anote el instante relativo del
   cambio, los primeros cuadros y audio, y cualquier arranque fallido.
   Separe un cambio ordenado por Dirección de una nueva apertura de
   fuente que no se pueda atribuir.
3. Pruebe Live→VOD compatible y regreso a Live. Verifique audio, imagen y
   ausencia de sustitución por la reproducción anterior. Cambie de pista
   sólo tras establecer imagen y audio en el contenido vigente.
4. Observe por separado salir con Home y reabrir; la desaparición de la
   ficha no demuestra que el paquete se haya retirado.
5. Ejecute la autonomía según las autoridades vigentes: instancia sin
   Bridge y computadora apagada, cambios de red y dirección, recuperación
   y contenido incompatible. La computadora utilizada para instalar no
   forma parte de esta prueba.

Si se dispone de consola para una prueba que no sea de autonomía con PC
apagada, se registra su estado aparte. Use una sola sesión de consola;
sin conexión, el informe se conserva pero no acredita estados internos.
En informes LAB, el reloj de recepción del monitor y el reloj relativo
a cada intento son distintos; no compare sus valores como una sola escala.

El resultado se documenta por candidato, selección y caso. El
buffering alto, las descargas exitosas o una posición que avanza no
sustituyen la observación de audio y video. No se transfiere ningún
PASS de 0004 o LAB. C06, OTA, BLD07 y publicación tienen disposiciones
independientes; esta entrega no las altera.
