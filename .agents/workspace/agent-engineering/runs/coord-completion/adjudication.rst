Dictamen de criterios R01, R02 y R03 (modelo aislado)
===================================================

Corte ffe20d5aecb298f1431833b6449f534980549509. Identidades y criterios
leídos del registro oficial; el auditor conserva SHA-256 de fixtures,
oráculos, estados, expedientes y salidas. Sin red, medios, dispositivo,
producción BrightScript, B3 ni uso de antiguos Workers. La evidencia no
debe contarse con las 362 observaciones de regresión sobre fuentes.

R01-04
------

* Criterio técnico: satisfecho. Cinco positivos y dos controles negativos
  por valor. La prueba de propiedades base cruza 4 ventanas (vacía,
  invertida, repetida y ordinaria), 3 relojes y 2 identidades locales.
  El control por ventana confunde dos productores hipotéticos y el
  control por tiempo confunde una instancia inalterada a 25 s. No se
  introduce ese umbral ni se postula un campo nativo. Cotejo de seis
  pares, cinco proyecciones iguales, con el log congelado de 2b77ce7.
* Ejecución y custodia: satisfecho para el modelo. Filas idénticas al
  expediente histórico bajo Python 3.12.16; comando, SHA y límites
  preservados. Las 240 comprobaciones adicionales de simetría y testigo
  hipotético siguen respaldadas por el recibo anterior congelado.
* Entrega: satisfecho; awaiting_review histórico intacto. Ratificar
  qualification_verified / qualification, trans. 26; no repetirla.
  Falta procedencia nativa SEM-01/02 para cualquier aceptación de
  comportamiento físico. No falta ejecución física para este modelo.

R03-04
------

* Criterio técnico: satisfecho. Cinco positivos y dos negativos por
  valor; cuatro recursos inequívocos. Consumo 564, aceptación 188,
  entrega 0. PMT puede publicarse sin aceptación. STOP conserva
  sucesor no confirmado; upstream puede tener cierre solicitado (1)
  y no confirmado (0). Los controles rechazados no fallan por claves.
* Ejecución y custodia: satisfecho para el modelo con coincidencia
  exacta de filas, SHA, versión/comando y limitación.
* Entrega: satisfecho; awaiting_review histórico intacto. Ratificar
  qualification_verified / qualification, trans. 27; no repetirla.
  Entrega y cierre reales, SceneGraph, causalidad de las operaciones
  y ausencia de fugas pertenecen al residual SEM-05.

R02-04
------

* Criterio técnico: satisfecho para el modelo reproducido (6 positivos
  y 2 negativos por valor). STOP usa H1, luego H2, o no solicita
  destino si ambos faltan; retiro sin SID sólo solicita STOP local.
  La entrega sintética posterior al retiro conserva operación/nodo/
  generación con propietario nulo y no produce efecto. El playing
  ajeno en el modelo histórico escribe seek 31 en el video actual;
  no es un comportamiento deseado ni evidencia de la revisión vigente.
* Comparación estática, no ejecución: autenticadas 11 rutinas por hash
  de cuerpo y fuente, desde los dos blobs referenciados por 0de014e.
  El árbol privado citado (4e320ca) no está recuperado. No hace falta
  atribuirle identidad para cotejar el mismo contenido. RetireVodSelection
  784--786 detiene/descarta Task y exige SID para llamada remota.
  StopPcBridge 851--864 captura H1 y hace fallback H2; 827--840 cercan
  nodo y generación antes de reproducir. OnVideoState 1919--1925
  explica el seek antiguo al observar playing. SID o 200 por sí
  solos no demuestran vigencia ni que la escritura ocurrió.
* Ejecución/custodia/entrega: satisfecho en el laboratorio, con estado
  histórico awaiting_review preservado. El estado vigente sigue
  reviewed_residuals (trans. 10). Coordinación puede registrar la
  cualificación del oráculo aislado y conservar SEM-01/05 por separado,
  sin afirmar que el bloqueo nativo, el host remoto efectivo, la
  procedencia de playing o la restauración de seek estén resueltos.

Definición de terminado y autoridad
-----------------------------------

Los criterios observables, la reproducción independiente y evidencia
identificada sostienen la aceptación técnica de los artefactos de
modelo. El RST histórico delimita las tres fronteras; no cambió una
vista arquitectónica ni procede regenerar diagramas para un replay.
El DoD documental también exige conciliar backlog, hallazgos, riesgos,
decisiones, verificar recuperación y versionar. Este laboratorio no
adjudica autoridad: pasa el dictamen a Coordinación para su integración,
registro y custodia. No promueve ninguna tarea a accepted, ningún PBI
ni obligación de cualificación a cierre, ni TO-BE o release.
