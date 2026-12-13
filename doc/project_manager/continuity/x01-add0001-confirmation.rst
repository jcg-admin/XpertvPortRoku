Confirmación dirigida ADD-0001
==============================

Se recibe worker-02-inc-0005 y se preserva el binding 1.1.0.
C02 confirmado por W02 en referencia; codecs reales pendientes.
C03: 503 renew antes de renovar, sin modificar el lease; timeout
no permite inferir resultado del servidor. Errores previos a emisión
omiten requestId y se correlacionan por operación autenticada.
C06: una renovación activa por identidad, correlación local por
operación, rechazo de respuestas consumidas, remanente fresco y
primer instante monotónico preservado en retries. No margen numérico.
L01–L07 pendientes de ejecución. W01 debe confirmar viabilidad.
X01, X02 y X03 abiertas; no cambios de protocolo ni promoción.

Identidad de la disposición de Coordinación (SHA-256):

.. code-block:: text

   bf4507e36b57cb3b9d86ab588c2d4c0e762a557ecb3c204899f761cad34b3eed
