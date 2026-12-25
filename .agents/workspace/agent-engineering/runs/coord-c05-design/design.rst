C05-01 — diseño Roku-only y brechas
==================================

Candidato documental para adjudicación independiente de XPR-COORD-01.
Base fija 03a7056048f08c118755f7bd9c028f5636e5e365. C04-01 está aceptada
para diseño (ledger, secuencia 112); no acredita ejecución física ni
publicación. El registro histórico de C05 permanece intacto: este
expediente no se autoacepta ni asigna trabajo a terceros.

Arquitectura objetivo
---------------------

1. Plano de entrega: fuentes Roku + construcción reproducible → ZIP
   de canal con manifest/identidad → validación local/recibo → persona
   autorizada instala manualmente con navegador en Developer Mode.
   Ningún catálogo, OTA real, Instalador Desktop ni FFmpeg quedan en
   el ZIP objetivo. Conservar la copia operativa y el ZIP previo hasta
   poder restaurarlo de manera controlada; no retirar flujos actuales.
2. Plano de ejecución: licencias/catálogo/orígenes necesarios →
   variantes HLS/MP4/TS compatibles → Video Roku. Los proxies
   ManifestProxy y TsAudioProxy son procesos/tareas locales del canal,
   no servidores de transcodificación externos. Los subtítulos SRT se
   descargan por su tarea separada y el consumidor sólo acepta el nodo
   vigente. Roku-only no significa sin orígenes, licencias o red.
3. Plano de compatibilidad: preferir una variante autorizada que el
   dispositivo admita. Si el origen ya publica una variante compatible,
   seleccionarla; no inventar contenido ni migrar FFmpeg al canal.
   Si no existe, presentar estado no compatible en la meta Roku-only;
   no declarar conversión equivalente. El AS-IS conserva Bridge como
   fallback separado durante coexistencia. Una oferta externa de
   transcodificación no convierte esa ruta en autónoma ni forma
   parte del ZIP objetivo.
4. Evidencia y recuperación: resultados locales versionados por SHA,
   revisión, perfil y caso. Sin telemetría Datadog ni transmisión
   remota de resultados. Separar control de ejecución, evidencia
   observable, aceptación y promoción. Ningún recuento nuevo suma
   a las 362 pruebas vigentes por defecto.

Decisiones por capacidad
------------------------

La matriz adjunta asigna disposición objetivo, implementación propuesta,
evidencia observada, oráculo futuro y condición de retiro. Retirada
significa fuera del producto objetivo, no eliminación del repositorio,
de la rama vigente ni de su custodia. Si no se satisface una condición,
la opción queda como residual o coexistencia, no como aceptación.

Criterio documental y siguiente puerta
--------------------------------------

Se satisface la preparación documental: el prerrequisito está
adjudicado para diseño; hay separación explícita entre conservación,
adaptación y retiro, con localizadores, límites y pruebas por capacidad.
Cualquier aceptación formal requiere confirmación independiente de
Coordinación e incorporación de dictamen/custodia al registro; no
requiere ejecutar para decidir que el diseño está documentado, y sí
requiere las pruebas de cada condición antes de retirar/seccionar
rutas, construir distribución institucional o promover un release.

C06-01 sigue siendo otra decisión: depende de C01-01 y de la aceptación
de C05-01. No conciliar aquí las 91 entradas ni crear Assignments nuevos.

Prueba inicial adicional
------------------------

Se preserva sin repetir el control de autonomía de 12 PASS. Los cuatro
oráculos preparados de selección inicial son distintos del fallback
posterior al agotamiento. No se ejecutan en este lote: no se requiere
descargar una suite completa para calificar el diseño documental.
