Continuidad Portal, catálogo y renovación
=========================================

Los casos E01–E38 se recuperaron mediante los dos recibos originales de
``coord-portal-evolution``. Son resultados históricos, no 38 ejecuciones
vigentes. E36–E38 se migraron a la suite permanente de procedencia de
imágenes, sin tráfico de red. E05 ya cuenta con el control de objeto
válido de Portal loopback; no se duplica. Los otros 34 casos se
conservan como históricos, con sus límites originales; no se ejecutó
el laboratorio completo ni se ejercitó autenticación real.

La paginación se recuperó de ``.agents/tools/catalog.py``, no de los
38 casos Portal. Cuatro fallas sobre la fuente histórica 69f16dbf
se conservaron como control RED de la regresión heredada, no como
defecto nuevo. En b199fb7 pasan los cuatro casos: tres reintentos de
la misma página, un descarte de un nodo retirado. La renovación cubre
un reintento con sustitución de tarea y consumo de señal, el error
tardío, otra sección y el error de la tarea activa en En vivo.

La reproducción repetida de las dos integraciones HTTP existentes
no aumenta el indicador. El inventario de 576 declaraciones conserva
su denominador; estas sondas no se suman a los hits de la campaña
instrumentada ni a sus 362 casos. Los dos kits previamente entregados
siguen NOT_RUN en su alcance nativo. El aviso VOD sigue integrado.

El canal completo no se empaqueta para esta ronda: en el primer
arranque ``MainScene`` intenta aprovisionamiento si no hay cuenta
y ``CheckOtaKit(false)`` inicia una tarea con destinos externos.
Un servidor LAN de pruebas no aísla esas rutas. C06 sigue activa;
aceptar una prueba local de un componente no acepta el producto.

El kit complementario se entregó con las fuentes exactas de SrtTask y
VodDurTask dentro de una escena de laboratorio. Se verificó localmente
la medición de 71 s por PTS y dos cues SubRip después de cinco controles
HTTP con recursos válidos. La ejecución física de esos dos componentes
sigue NOT_RUN, sin inferir arranque, Video ni reproducción del canal.

Dirección reportó el run D05 y aportó sus tres originales. La primera
falla fue la comparación de la ACL restaurada del directorio del fixture,
después de observar la denegación Win32 5 y preservar identidad y bytes.
El caso de recuperación no quedó satisfecho; no se alcanzó el caso
abrupto. No es evidencia de pérdida del archivo productivo. El siguiente
paso es discriminar diferencia de descriptor, herencia y representación
sin rebajar el criterio ni repetir automáticamente el kit.

Python 3.14.11 (Linux): ocho controles del servidor diagnóstico y cinco
del servidor de componentes pasaron en loopback. Este resultado no
acredita el servidor Windows, la conectividad LAN ni la ejecución física.
