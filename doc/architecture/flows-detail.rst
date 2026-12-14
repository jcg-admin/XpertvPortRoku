.. _e03-y-e05--componentes-y-flujos-de-roku:

E03 y E05 · Componentes y flujos de Roku
========================================

Revisión estática de ``8656d3b``. Las líneas corresponden al árbol del canal en ``XuperTV Roku vmanguangua fixed/``. Los eventos y sus efectos se deducen de las ramas del código. No se observó una sesión real.

Componentes de presentación
---------------------------

Las claves de la primera columna abrevian rutas en las tablas siguientes.

+-------+----------------------------+---------------------------------+------------------------------------------------------------------+
| Clave | Declaración en components/ | Implementación bajo components/ | Responsabilidad                                                  |
+=======+============================+=================================+==================================================================+
| M     | MainScene.xml:15           | 29bd4.brs                       | Coordina foco, sesión, arranque y actualización                  |
+-------+----------------------------+---------------------------------+------------------------------------------------------------------+
| S     | SetupScreen.xml:3–18       | Alias XML                       | Vincula estado y espera con texto e indicador de actividad       |
+-------+----------------------------+---------------------------------+------------------------------------------------------------------+
| H     | HomeScreen.xml:4–5,19      | 17c82.brs                       | Selección, catálogos, cachés, PIN y coordinación del reproductor |
+-------+----------------------------+---------------------------------+------------------------------------------------------------------+
| V     | VideoPlayer.xml:43         | 5ac93.brs                       | Control de Video, pistas, transporte y tareas de reproducción    |
+-------+----------------------------+---------------------------------+------------------------------------------------------------------+
| A     | SettingsScreen.xml:10      | 41e70.brs                       | Preferencias, PIN, borrado local y prueba del puente             |
+-------+----------------------------+---------------------------------+------------------------------------------------------------------+
| D     | DebugScreen.xml:13         | 03fa1.brs                       | Diagnóstico y acciones sobre la cuenta                           |
+-------+----------------------------+---------------------------------+------------------------------------------------------------------+

Ciclo de vida
-------------

.. image:: diagrams/channel.svg
   :alt: Canal Roku, puente de Windows y servicios de datos

El diagrama agrupa los estados visibles. La vista previa de TV puede seguir activa mientras se navega y la renovación puede ejecutarse en segundo plano.

+-------+--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+
| Flujo | Entrada y trayecto                                                                                                                                                                                           | Alternativas y efectos                                                                                                                                                                                                                                                    |
+=======+==============================================================================================================================================================================================================+===========================================================================================================================================================================================================================================================================+
| R01   | ``source/main.brs:1–14`` crea pantalla, puerto y escena. M:1–91 inicia validación local, audio y consulta OTA.                                                                                               | El audio termina por fin, error, ausencia de nodo, tecla de salto o temporizador de 4.2 s. ``FinishIntro`` retira el observador y libera el contenido. ``TryEnterHome`` exige sesión e introducción completas.                                                            |
+-------+--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+
| R02   | ``source/72ab4.brs:131–154`` lee la sesión del registro. ``v4a26`` exige identificador de usuario y versión del kit coincidente. M:165–236 inicia alta automática mediante ``snToken`` y después ``active``. | Se elige el primer portal de la lista, un portal explícito o el predeterminado. Se guarda la sesión y se detiene el temporizador. La validación local por sí sola no acredita vigencia remota.                                                                            |
+-------+--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+
| R03   | ``source/a7f19.brs:135–171`` construye XuperTask y procesa el resultado. Un código reconocido por ``v4a37`` activa ``sessionStale``. M:157–164 evita duplicar una renovación en curso.                       | ``Api_LicenseGone`` devuelve siempre falso. M:237–264 consulta OTA al fallar y, si no hay sesión local válida, reintenta cada 5, 10, 20, 40 y luego 60 s sin límite explícito de intentos. Con sesión local válida vuelve sin programar ese reintento.                    |
+-------+--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+
| R04   | M:265–302 lanza OtaKitTask y observa ``done``.                                                                                                                                                               | Impide solicitudes simultáneas y separa inicios por al menos 60 s, incluso con petición de renovación. Reinicia caché de kit, borra la preferencia de portal si hubo actualización y puede repetir el alta. Un ZIP más reciente genera un aviso.                          |
+-------+--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+
| R05   | M:125–132 activa H. H:28–56,204–217 empieza en TV en vivo. H:234–359 solicita ``columns`` o usa caché. H:422–514 carga favoritos, caché o ``channels``.                                                      | H:570–706 intenta restaurar categoría y canal, busca alternativas desbloqueadas, recorre categorías sin repetir y abre la vista previa. H:538–550 gestiona error de canales. H:694–706 permite una alternativa de reproducción inicial.                                   |
+-------+--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+
| R06   | H:3974–4045,4361–4560 coordina cursor, sección y foco. Las flechas mueven la selección, OK entra y Atrás retrocede. H:3277–3347 abre la selección.                                                           | El menú activo tiene prioridad. El mismo canal en vista previa pasa a pantalla completa. H:4216–4336 controla el panel en vivo. En navegación raíz Atrás se propaga al sistema. H:3675–3923,4133–4152,4516–4525 gestiona creación, verificación y cancelación del PIN.    |
+-------+--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+
| R07   | H:234–327,360–421,422–463 selecciona género y página de ``filter``. Acumula ``assetList``, registra ``totalSize`` y aplica el filtro local (H:2442–2514).                                                    | El filtro puede pedir hasta 25 páginas adicionales automáticamente si hay menos de dos filas. ``source/d29a3.brs:35–38`` devuelve verdadero en ``CanPlayVod``. Las comprobaciones específicas de códec son independientes.                                                |
+-------+--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+
| R08   | H:2777–2860 abre ficha, sondea códec y solicita ``itemData``. Organiza episodios por temporada. H:3110–3222 permite seleccionar episodio, volver o reproducir.                                               | Un evento de error de la tarea admite un segundo intento. Una respuesta inválida en el manejador de éxito termina la carga sin ese reintento. H:2861–2877 solicita detener tarea y sondeo, quita el observador de sondeo y restaura el foco.                              |
+-------+--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+
| R09   | H:4046–4125 abre teclado, solicita la primera página de ``search``, combina recursos y series, excluye elementos bloqueados y filtra.                                                                        | Cancelar evita la consulta. Cerrar con texto sin cancelación explícita inicia la búsqueda. H:228–233 presenta errores.                                                                                                                                                    |
+-------+--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+
| R10   | H:741–897,3924–3973 gestiona favoritos e historial. H:181–195,4402–4412 enruta Opciones según región a diagnóstico, filtro o favorito.                                                                       | M:93–111,133–156 pide detener el reproductor al abrir ajustes o diagnóstico. A:100–241 confirma borrados o prueba el puente. A:242–332 gestiona PIN. D:77–87 permite renovar, borrar la sesión y reiniciar el alta o cerrar.                                              |
+-------+--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+
| R11   | H:3475–3640 observa estados y coordina recuperación. H:3641–3674 cancela recuperación, solicita detener V y restaura ficha o cuadrícula.                                                                     | V:1571–1606 invalida generaciones, pide detener tareas, temporizador, video y proxy, libera contenido y solicita cerrar el puente si se usó. El cierre global sale del ciclo en ``source/main.brs:8–14``. Falta medir si todos los recursos se liberan en el dispositivo. |
+-------+--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+

.. _e11--hallazgos-funcionales:

E11 · Hallazgos funcionales
---------------------------

.. _f-01--paginación-que-omite-resultados-tras-un-error:

F-01 · Paginación que omite resultados tras un error
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

-  **Clasificación y confianza**. Defecto lógico de recuperación con confianza alta por inspección. Falta reproducirlo en Roku.
-  **Flujo, ubicación y precondición**. R07, H:360–421,556–564. Hay resultados previos, faltan páginas y el usuario llega al umbral de carga.
-  **Reproducción propuesta**. Simular tres páginas con identificadores disjuntos. Entregar la primera, devolver un error en la segunda y volver a invocar ``MaybeLoadMoreVod`` en el umbral sin cambiar de categoría.
-  **Esperado**. Volver a solicitar la segunda página antes de la tercera.
-  **Evidencia y causa**. El código incrementa ``vodPage`` antes de emitir la solicitud. ``OnVodPageError`` libera ``vodLoadingMore`` sin revertir la página. La siguiente llamada elegible incrementa de nuevo y pide la tercera. Con resultados previos tampoco muestra el error de primera carga.
-  **Impacto**. El catálogo puede quedar incompleto durante esa navegación.
-  **Corrección y regresión**. Separar página solicitada de página confirmada. Verificar secuencia 1, 2 fallida, 2 exitosa, 3 y que todos los identificadores aparezcan una sola vez. Repetir con respuesta inválida y tarea no disponible.

.. _f-02--renovación-sin-recarga-del-catálogo-inicial:

F-02 · Renovación sin recarga del catálogo inicial
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

-  **Clasificación y confianza**. Recuperación de sesión. Alta para la ausencia de recarga en esta ruta, media para el impacto visible.
-  **Flujo, ubicación y precondición**. R03/R05. H:89,204–213,328–334. M:125–132,157–164,204–236. Home ya inició y la consulta de categorías recibe una respuesta identificada como sesión caduca.
-  **Reproducción propuesta**. Con dobles locales entregar un código de caducidad reconocido a ``Api_ParseOp``, completar el alta con éxito y contar consultas de categorías sin usar el control.
-  **Esperado**. Recuperar la operación interrumpida después de renovar, en línea con la intención de recargar Home indicada en M:144.
-  **Evidencia y causa**. El analizador marca la sesión y devuelve inválido. ``OnCategoriesResp`` muestra error. ``ShowHome`` vuelve a emitir ``start``. Aunque HomeScreen.xml:4 usa ``alwaysNotify``, ``OnStart`` retorna cuando ``m.started`` ya es verdadero.
-  **Impacto potencial**. Puede persistir la pantalla de error hasta otra acción de navegación.
-  **Corrección y regresión**. Conservar la operación pendiente asociada a la sección vigente y reintentarla una sola vez tras renovar. Probar que haya una recarga al permanecer en la sección y ninguna respuesta aplicada a otra sección al cambiar de vista.
