.. _xpr-quality-qualification-register:

=========================
Registro de cualificación
=========================

:Estado: Propuesta de organización; no constituye aprobación de producto.
:Base activa: ``21c9c8415432e9fa060618cd4348eec351a61644``.
:Base de evidencia candidata: ``fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1``.

La fuente estructurada de los casos W01 es ``.agents/workspace/playback-lifecycle/runs/playback-contracts-inc-0016/qualification-results.json``; de W03, ``.agents/workspace/build-engineering/runs/provisioning-inc-0013/activities.json``; y de W02, el Result Contract externo preservado en ``research/runs/coord-doc-consolidation/``. Se distinguen las reproducciones de Coordinación de los resultados solo reportados.

Revisión independiente del incremento
--------------------------------------

Antes de editar, Coordinación asigna al dueño y a Calidad mediante el
contrato existente. Pueden trabajar en paralelo con revisiones exactas
y copias aisladas, sin compartir rutas de escritura. Si el incremento
afecta permisos, secretos o procedencia, asigna una revisión de
seguridad a una instancia de Calidad distinta del autor.

El autor entrega el diff y la evidencia por criterio; el verificador
declara la revisión, entorno, comando, código de salida y control
negativo, y enlaza la evidencia reproducible desde el registro y la RTM
existentes. Si cambia el árbol integrado, vuelve a comprobar el alcance
afectado. No abras otro registro o libro. No incluyas secretos ni
insumos privados al explicar un hallazgo.

Informa qué pasó, qué falló, qué bloquea el alcance y qué no se
ejecutó (``NOT_RUN``); no conviertas una revisión documental en un
resultado nativo. Un fallo bloqueante se devuelve con un caso
reproducible y la condición de revalidación. Un resultado conforme de
Calidad acredita sólo el alcance probado: Coordinación decide la
integración y Dirección conserva las autorizaciones de aceptación,
construcción, instalación, prueba física y distribución.

Roku: 14 contratos
------------------

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Contrato
     - Disposición
     - Resultado
     - Límite
   * - AS01
     - CHARACTERIZED
     - Ordinal 1 permanece; PID preparado 263→257→257→263 con CRC válido.
     - PID no es identidad universal; no acredita continuidad audible.
   * - AS02
     - CHARACTERIZED
     - Índices 1→0→-1→1; PID 257→263→ninguno→263; todos los CRC válidos.
     - No establece fallback nuevo ni selección audible.
   * - AS03
     - CHARACTERIZED
     - Serial avanza, selección manual/objetivo 1 permanecen; aviso retirado no altera sucesor.
     - No acredita que el objetivo siga identificando la pista original en el nuevo productor.
   * - AS04
     - PASS
     - Nuevo productor con lista cambiada o idéntica exige otro OK; la segunda confirmación aplica.
     - No reclasifica A02–A05 directos ni A09; PlayVodUrlAt es doble.
   * - AT01
     - PASS
     - ready/error/tracks retirados no alteran reproducción; duración anterior no se adopta.
     - Dobles de Task; no entrega nativa.
   * - AT02
     - PASS
     - Rechazo del anterior y del intercalado instrumentado; duplicado conserva estado.
     - Barrera sustituye una lectura de índice únicamente; no afirma intercalado nativo.
   * - AT03
     - CHARACTERIZED
     - Par anterior/índice nuevo se admite en intercalado hipotético; -1 con lista no vacía se admite; reporte nuevo restaura concordancia.
     - Campos simulados en orden explícito; sin prueba de atomicidad o calendario nativo.
   * - AT04
     - CHARACTERIZED
     - Dos ready vigentes provocan dos PlayUrl; fallback una vez y ninguna reproducción por retirados.
     - Invocaciones sintéticas; idempotencia de ready no adjudicada.
   * - AT05
     - PASS
     - 564 consumidos, 188 aceptados por doble, -1 segundo envío; reporte coincide con consumidor y se retira ante error.
     - PMT del tercer paquete no fue aceptada; error notificado por doble separado, no cadena de red nativa.
   * - SK01
     - PASS
     - Captura [0,4,4,9]; tres solicitudes de reproducción.
     - No acredita posición física.
   * - SK02
     - PASS
     - Primera asignación seek=12; la segunda no escribe (sentinela -777).
     - Sentinela del doble, no seek nativo.
   * - SK03
     - PASS
     - Bridge recibe 12 una vez; Bridge posterior a Video recibe 0.
     - Payload Task observado; sin HTTP ni Desktop.
   * - SK04
     - PASS_SEEK_SCOPE
     - Tres resets correctos; un playing sin atribución puede cambiar el estado VOD a PLAYBACK_PLAYING.
     - La entrega tardía del mismo Video es inyección; estado nativo no acreditado.
   * - SK05
     - CHARACTERIZED
     - Fallback conserva 12 hasta playing; error Bridge no restaura seek; nueva intención 19 consumida por playing sin identidad de intento.
     - No se puede distinguir evento nuevo de uno tardío del mismo Video; no adjudica restauración tras error.

Build: actividades
------------------

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Actividad
     - Caracterizaciones
     - Frontera
   * - A01
     - Recuperación
     - Estado recuperado
   * - A02
     - 9
     - Documentos sintéticos y dobles; modelo de permisos no integrado
   * - A03
     - 7
     - Intervalos deterministas; no garantiza resistencia a concurrencia hostil
   * - A04
     - 7
     - Seis avisos exactos pendientes
   * - A05
     - 5
     - 37 sin recibo verificado; sin adquisición
   * - A06
     - 6
     - Receptor efectivo; extracción no cualificada
   * - A07
     - 1
     - Recuperación Git y manifiesto diferencial verificados independientemente fuera del commit

Desktop: resultados reportados
------------------------------

.. list-table::
   :header-rows: 1
   :widths: auto

   * - Actividad
     - Alcance reportado
     - Recepción
   * - A01
     - Barrera inyectada de invalidación después de escritura: 2 RED, 8 GREEN, 9 REFACTOR y 15 regresiones impactadas. No proveedor OTA productivo.
     - Controles externos; delta no recibido
   * - A02
     - Dos contratos efectivos: tres propietarios y retiro; respuesta retenida 200 con SID anterior, sin alterar sucesor. No X01.
     - Controles externos; delta no recibido
   * - A03
     - 16 casos estructurales: 15 coinciden; dos lecturas parciales pasan. Consumo DEFLATE con byte sobrante admitido. Sonda alternativa 3/9 coincidencias y tres válidos rechazados.
     - Controles externos; delta no recibido
   * - A04
     - 3 revisiones, 6 stagings, 25/25 controles; 76 entradas Roku pre-bsc por revisión. No ZIP ni PE de distribución.
     - Controles externos; delta no recibido
   * - A05
     - 5/5 compilaciones diagnósticas net48; 12/12 controles portables y timeout sintético; ningún PE ejecutado.
     - Controles externos; delta no recibido
   * - A06
     - 164 identidades, 27 prioridades, 130 L5, 34 L6, 13 rutinas mantenibles y 5 relaciones históricas nominales; 9/9 negativos rechazados.
     - Controles externos; delta no recibido

No se suman los reportes externos a resultados independientes ni se promueve el nivel de plataforma.


Nota de cualificación XPR-TSK-ASIS-Q02-01
-----------------------------------------

La evidencia histórica conserva N3 experimental, unsigned, no-device, no-ota, not-for-release y sus once controles. No promueve ni acredita construcción actual.

Referencia: ``XPR-TSK-ASIS-Q02-01``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.


Nota de cualificación XPR-TSK-ASIS-Q03-01
-----------------------------------------

Conservar las cuatro discrepancias: inventario estructural, catálogo de transportes y dos contratos legacy; los logs originales tienen seis PASS y dos FAIL por revisión legacy.

Referencia: ``XPR-TSK-ASIS-Q03-01``, candidato privado ``6bfe2e27c3727cf1b772fd1659f790e8f084532b``. Observación documental candidata, sin aceptación técnica ni cualificación nativa.

Cualificación residual XPR-TSK-ASIS-Q02-03
------------------------------------------

Para Q02 se mantienen por separado la identidad de los manifiestos históricos, la disponibilidad de los objetos fuente y la disponibilidad material de los resultados. Los diez registros fueron conciliados; ninguna de las cinco identidades de contenido se recuperó en la búsqueda dirigida. No procede declarar un nuevo nivel de cualificación.

Evidencia candidata: ``.agents/workspace/roku-build-reconstruction/runs/w03-as-is-0002/XPR-TSK-ASIS-Q02-03/evidence.json``. Adjudicación pendiente.


Cualificación discriminante XPR-TSK-ASIS-Q02-04
-----------------------------------------------

Q02-04: los diez registros históricos permanecen sustentados por sus manifiestos, checksums, SBOM y validación, no por recuperación material nueva. Cinco identidades no localizadas en el alcance incremental. Awaiting review.

Evidencia candidata: ``.agents/workspace/roku-build-reconstruction/runs/w03-as-is-0003/XPR-TSK-ASIS-Q02-04/evidence.json``. Adjudicación pendiente.

Conciliación transversal de resultados candidatos
-------------------------------------------------

Control ``XPR-COORD-OPERATIONAL-REVIEW-0001``. Las 70 tareas recibidas
conservan awaiting_review. Las 552 disposiciones de impacto documental
coinciden con las preimágenes de sus contratos: 133 propuestas y 419
justificaciones de no cambio. De estas últimas, 113 corresponden a
postimágenes modificadas después del despacho. Las propuestas previamente
integradas se preservan sin reaplicación. La igualdad de identidad no
adjudica por sí misma el alcance semántico, funcional o nativo.

Los modelos de Roku y Desktop, los laboratorios de staging y los
renombres de investigación mantienen sus fronteras de cualificación.
La matriz de suficiencia relaciona las nueve vistas arquitectónicas con
los 19 PBI existentes y sus obligaciones abiertas. No se declara N4
integral, N5, cierre AS-IS ni admisión institucional. Las cualificaciones
Sphinx y PlantUML requieren los perfiles exactos y transferencia X02.

Caracterización directa del producto
------------------------------------

La suite de ``tests/desktop/`` quedó integrada como código de pruebas
candidato enlazado a las fuentes C# del producto. Los trece casos están
escritos, no compilados ni ejecutados. No se otorga nivel nativo ni
aceptación por la existencia de pruebas. El perfil de construcción y
las autorizaciones de ejecución siguen pendientes. Véase
:doc:`/project-management/planning/product-characterization`.


Caracterización local integrada (coord-0036)
--------------------------------------------

La lectura identifica la alineación MPEG-TS y contrasta el tipo con capacidades inyectadas. La ejecución local no cualifica hardware, decodificación o audio audible.

Evidencia reproducida por Coordinación sobre fuentes integradas, sin
cualificación física ni promoción institucional.


Verificación parcial Windows de XuperTV Bridge
----------------------------------------------

Revisión ``d75669961f3fecc70651d15ce5680bfbdeebde7f``, Windows x64,
NTFS, .NET Framework Release 533509. El
`recibo de adjudicación <../project-management/planning/quality/windows-desktop-partial.json>`__
distingue los resultados del paquete reducido de la custodia original.

* **Acreditado:** Restore y ResolveReferences con código 0, las doce
  referencias contrastadas con los DLL de net48 1.0.3 y la compilación
  del arnés listener con código 0. La huella SHA-512 registrada del SDK
  coincide con el pin oficial; el paquete reducido no contiene el SDK.
* **Incompleto:** la ejecución del listener produjo las nueve etiquetas
  esperadas, sin errores en stderr, pero ``listener.exit`` está vacío.
  No se acredita un PASS nativo ni se presume código 0.
* **No ejecutado:** arnés de sesiones (19 controles en ese corte) y
  medios Roku. La campaña Stage 2, el archivo 0007 y el corte actual
  conservan sus alcances independientes.

Usa :doc:`windows-verification` para reanudar exclusivamente el arnés
pendiente o completar la captura de salida del listener. No hay que
repetir Restore ni ResolveReferences en ese worktree y con los mismos
insumos verificados. Esta adjudicación no cierra C06 ni autoriza
construcción, ejecución física o distribución.


Complemento nativo del mismo corte
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

El `recibo complementario <../project-management/planning/quality/windows-desktop-resume.json>`__
acredita 9 de 9 controles del listener y 19 de 19 de sesiones en
``d7566996``. En ambos se verificaron las etiquetas, el código de
salida 0 y stderr vacío. El SHA-256 registrado del listener coincide
con el de la compilación ya acreditada. No se repitieron Restore ni
ResolveReferences. La evidencia parcial se conserva, pero sus nueve
etiquetas no se suman de nuevo al total de 28. Tampoco se añaden
a Stage 2 ni al kit Windows 0007.

Las 28 etiquetas siguen en el catálogo portable declarado en el corte
posterior. El listener conserva nueve controles y sesiones añade doce,
sobre retiro, fallos de arranque o respuesta y archivos temporales.
El código y los arneses ya no coinciden con ``d7566996``: la evidencia
histórica no cualifica el sucesor. Deben revalidarse 9 de listener y 31
de sesión en el nuevo corte; la aprobación no cubre WinForms, FFmpeg
real ni la aplicación completa.
