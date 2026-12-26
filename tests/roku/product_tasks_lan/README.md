# Componentes productivos Roku en un canal de laboratorio

No es el canal productivo completo ni el diagnóstico anterior del nodo Video.
Incluye SrtTask y VodDurTask exactos de b199fb7 y su dependencia SafeStr.
El arranque de laboratorio no incluye MainScene, Portal, Bridge ni OTA.

1. Dirección autoriza y realiza sólo sideload manual. Use LAN aislada sin
   egreso, sin port-forwarding, con firewall restringido a la IP del Roku.
2. Sustituya los ejemplos por sus IP RFC1918 autorizadas. Anote el SHA del ZIP
   de kit y de identities.json. Prepare y sirva con Python 3.12:

       python lab.py build --ip 192.168.40.2 --output xpr-task-lab.zip
       python lab.py serve --ip 192.168.40.2 --client 192.168.40.3

   El puerto es 8765 por defecto. Anote el SHA impreso del ZIP de canal.
   El servidor limita rutas, valida hashes y sólo atiende al cliente
   indicado. No tiene TLS; deténgalo al terminar.
3. Después del sideload manual, abra el canal de laboratorio, pulse OK una
   vez y conserve consola y log HTTP. No comparta datos privados.
   - XPR-LAB-TASK-VOD: dos GET 206 de cabeza/cola de duration.ts con ETag
     idéntico y consola XPR_TASK_LAB DURATION 71. El TS AVC/AAC dura 72 s.
   - XPR-LAB-TASK-SRT: GET 200 de synthetic.srt y consola XPR_TASK_LAB CUES
     con LAB UNO .5–2.5 s y LAB DOS 3–5.5 s. No acredita pintura de captions.
   Si sólo hay HTTP OK sin resultado de la tarea, no otorgue PASS. Registre
   modelo, versión/build Roku OS, SHA del ZIP y observaciones en la plantilla.

La prueba local ejecutó parsers/PTS productivos con el contenido real de dos
rangos HTTP loopback; el transporte SceneGraph físico sigue NOT_RUN.

Para repetir únicamente la prueba local desde la raíz del repositorio:

    python -B .agents/tools/roku/verify_product_tasks_loopback.py /path/to/brs

BSC 0.73.9 validó las fuentes sin generar o publicar paquete. La repetición de Coordinación usó brs 0.45.0 y Node 22.16.0. No atribuya
resultados a Portal, arranque productivo, Bridge u OTA.

Guarde el acta completada y sus bitácoras en el mismo directorio. En
`evidence` indique el nombre de cada archivo pertinente, sin rutas.
Para devolver el acta y los archivos originales, ejecute:

    python pack_results.py native-results.json xpr-roku-product-tasks-results.zip

El empaquetador no concede aceptación; Coordinación coteja el acta, el
ZIP probado, las bitácoras y los resultados individuales.
