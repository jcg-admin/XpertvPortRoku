Fronteras de servicio, retiro y respuesta positiva
==================================================

Autoridad: XPR-COORD-W01-QUALIFICATION-0001, versión 1.0.0.

RKU-04-P5
---------

El fragmento exacto del ciclo exterior de RunTsProxy y su limpieza se
extrajo del padre P4. Con un retorno de sucesor, cierra primero al cliente
servido y atiende al sucesor antes de otro wait. Sin sucesor, vuelve al
ciclo exterior y acepta al cliente posterior. Con stopFlag inyectado en
el retorno del sucesor, cierra al cliente servido y al listener, sin una
llamada explícita de cierre sobre ese sucesor en el fragmento ensayado.
No se acredita fuga nativa, ni que esa intercalación sea alcanzable.
La limpieza final cambia ready a false y proxyUrl a vacío, sin cambiar
error. Los retornos son dobles de ServeClient: el contrato no ejecuta de
nuevo P3/P4 y no reproduce el transporte nativo.

RKU-04-P6
---------

OnTsProxyError exige nodo vigente y generación coincidente, no exige
payload no vacío. Una notificación vacía inyectada al nodo vigente
retira al Task, desobserva tres campos, solicita STOP, invalida inventario,
restablece el objetivo y registra un PlayUrl directo. El mismo payload
con nodo retirado o generación distinta no produce esos efectos.
OnTsProxyReady(false) vigente conserva el propietario e inventario.
Esto no demuestra que la asignación a error genere una notificación ni
que el STOP sea completado por el runtime. Son efectos de la invocación
explícita de los callbacks productivos con dobles.

RKU-01-B1 y conciliación transversal
------------------------------------

OnBridgeSessionResult rechaza respuesta positiva de nodo retirado y
respuesta con generación distinta. La respuesta positiva vigente admite
el SID y registra la intención PlayUrl HLS. El arnés no prueba una
sesión HTTP real ni el efecto de reproducción. La aceptación de una
respuesta positiva no acredita entrega ni vigencia posterior.

La lectura de OnVideoState muestra que toma el estado de GetData(), sin
una comparación de identidad de intento. El estado playing puede admitir
seek pendiente bajo las guardas existentes; no se repite SK05 ni se
atribuyen intercalaciones nativas. OnTsProxyReady compara nodo y generación,
pero usa proxyUrl observado al momento de invocación, no un identificador
universal del resultado. El ciclo de transporte tiene un requestPath que
valida solicitudes, mientras los conteos aceptados por el doble no son
confirmación de entrega. Se separan identidad, vigencia, admisión y efecto.
No se modifica ningún productor, interfaz o política.

Aprendizaje y límites
---------------------

Una transición ready=false y una llamada a OnTsProxyError no son
intercambiables. La primera no retira por sí sola al consumidor en el
callback; la segunda puede hacerlo aun con payload vacío. No se prescribe
una nueva política. Quedan pendientes la causalidad nativa entre campos,
la finalización efectiva de STOP y la vida de sockets retornados.
La primera ejecución usó como raíz el repositorio y produjo diagnósticos
de resolución XML ajenos al arnés. Se corrigió mediante una raíz privada
vacía; se registró el incidente sin presentar ese intento como evidencia.
La puerta de espacios finales detectó un espacio emitido por Print.
Se preserva stdout bruto en base64 y se registra la proyección sin
espacios finales; ambas se verifican durante la reproducción.
