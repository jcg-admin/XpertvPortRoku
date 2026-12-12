Contratos de escritorio y audio externo
==============================================

XPR-EXEC-05 conserva la matriz de EXEC-04 y aplica un incremento por token
en ``research/runs/exec05/desktop.json``. El denominador sigue siendo el
inventario histórico B. Para los 49 métodos L4 se comprobó que la firma,
los bytes del cuerpo y su normalización coinciden con el PE externo D.
Son archivos distintos. La comparación de fuentes usa el método que
origina cada cierre o tipo anónimo y las declaraciones para la paleta.
Cada SHA-256 de fuente cubre el fragmento del propietario, sin atribuir
al constructor generado los efectos de su consumidor.

.. csv-table:: Nivel máximo por método de B tras conciliar con C y D
   :header: Componente, L4, L5, L6, Total

   Puente, 0, 57, 19, 76
   Instalador, 0, 73, 15, 88

Los 17 contratos anteriores se conservan. Otros 17 métodos tienen pruebas
sobre fragmentos de C y su contraparte D compilados con Roslyn en
custodia temporal. Se usan controles, mensajes, cola y archivos simulados.
Los números siguientes son RID decimales.

* Puente 1, 27, 28 y 41 conservan arranque, acción explícita, selección
  de interfaz y paleta en A, C y D. En 3 cambia el título v47 a v49 en D.
  El botón 4 verifica texto, color, borde y geometría. En 29 se comprueban
  ausencia, orden de PATH y precedencia local. En 74 y 76 se contrasta
  despacho directo y diferido. Quedan fuera WinGet, privilegios,
  adaptadores reales y cierre de ventana con acciones pendientes.
* Para 51–53 y 60–62 se compilan las expresiones anónimas de ping y sesión.
  Se comprueban texto, igualdad por valor, desigualdad y consistencia del
  hash para iguales. Ping mantiene cinco campos. La sesión en C conserva
  cuatro y en D incorpora la cuenta. Variarla afecta a la igualdad sólo
  en D. El contrato se refiere al tipo obtenido con el compilador actual,
  sin exigir el mismo número de hash ni probar el transporte.
* Instalador 20 cambia versión y selección del paquete. En 21–24 se
  comprueban fábricas con coordenadas no predeterminadas. El 39 distingue
  ausencia de equipo, modo desactivado y las dos indicaciones multimedia.
  En 42 y 86 la interfaz sigue ocupada hasta despachar el aviso. Se exige
  el mensaje en registro, estado y diálogo, además de liberar la interfaz.
  El 85 sólo reserva la captura.
* En 35–36, 57 y 68–73 permanecen los mismos cuerpos fuente de enumeración,
  trabajador y presentación en A, C y D. La colección y el monitor se
  comparten, la dirección es individual. En 46–49 también se conservan
  las funciones de solicitud y transformación. La correspondencia es
  estática. No demuestra salida de red ni aceptación por el dispositivo.
* En 59, 61, 63–64 y 66, C conserva el contexto OTA pero condiciona la
  selección a la generación vigente. En 74 y 76 descarta la prueba si
  cambiaron las entradas. En 78–79, 82 y 84 invalida consultas al tomar
  el paquete y mantiene la entrega del resultado al formulario. En 87
  conserva el destino y libera la respuesta de error en el consumidor.
  D mantiene los propietarios de A. Retener las protecciones de C.

De la etiqueta a la pista
-------------------------

Los RID 11–16 del puente coinciden entre los PE B y D. Se reprodujo la
salida histórica del normalizador B con la fuente D para 16 entradas.
La clasificación posterior explica por qué seis diferencias de
normalización sólo producen dos códigos finales distintos sin títulos.

.. csv-table:: Normalización y clasificación sin título
   :header: Entrada, B y D normalizado, D clasificado, C en ambos pasos, Decisión

   FRE, fre, fra, fra, Unificar alias bibliográfico
   es-MX, esm, spa, spa, Corregir truncamiento y preferir latino en C
   pt_BR, ptb, ptb, por, Separar región antes de normalizar
   jp, jp, jp, jpn, Admitir alias informal por compatibilidad
   latino, lat, spa, spa, Interpretar descriptor del catálogo y evitar latín
   español, esp, spa, spa, Reconocer nombre completo antes de truncar

Con título se verificaron dos falsos positivos de D. American English
con eng pasa a spa por la subcadena america. Africa con deu pasa a fra
por fr. C conserva ambos idiomas explícitos. La prioridad para es-MX
es 0 en C y 1 en D. Esta preferencia es una decisión de producto.

En D, AudioTrackInfo agrega nombre al índice, idioma y prioridad.
ProbeAudioTracks acumula líneas, espera seis segundos y, si el proceso
salió, espera sin plazo para drenar eventos. Ordena por prioridad e
índice y descarta todo después de la cuarta pista. LaunchTranscode
numera nombres repetidos desde 2 y asigna claves audio_N. HandleHlsFile
sustituye NAME literalmente en el maestro y agrega AUTOSELECT sólo si
falta en todo el documento. Una lista parcialmente marcada queda así
incompleta. La cuenta del sondeo puede exceder la salida al retroceder a
una sola pista. Derivar nombres y cuenta del mapa efectivamente emitido
y asociarlos a su generación. Conservar en C las seis pistas, cancelación,
control de diagnósticos y liberación de procesos. Estas pruebas aisladas
no repiten la prueba de procesos ni acreditan reproducción en televisor.

Repetición local
----------------

Con el SDK y las bibliotecas del entorno y los tres commits de
``revisions`` disponibles localmente, desde la raíz ejecutar

.. code-block:: bash

   source build/env.sh
   python3 -B research/desktop_delta.py > /tmp/desktop-check.json
   cmp /tmp/desktop-check.json research/runs/exec05/desktop.json

Incremento Worker-02 inc-0001
-----------------------------

Se conciliaron los 164 tokens MethodDef con las matrices EXEC-04 y EXEC-05.
Un inspector independiente PE/CLR leyó directamente las imágenes históricas
como datos y comprobó las 164 huellas de cuerpo CIL, incluyendo secciones
de excepciones. Se conservan los 57 L5 y 19 L6 del puente, así como los 73
L5 y 15 L6 del instalador. No se promovió ningún método a L6. Las firmas
se contrastaron con las matrices y los nombres y RVA de los registros PE;
no se decodificaron independientemente todos los tipos de las firmas.

Las aristas de llamadas, consumidores, campos, condiciones y recursos se
preservan en ``research/runs/worker02/inc-0001/method_contracts.json``.
La recuperación de decompilaciones y la ejecución de C# se encuentran
bloqueadas por falta de SDK y dependencias; no se sustituyeron las fuentes
mantenibles ni se publicó material privado. El procedimiento nativo y los
diagramas propuestos se conservan en ``research/worker02/``.
