# Roku-only 0004 | Cualificación del canal completo

**Versión 2.0.54.** La instalación y todos los criterios físicos están
pendientes. 0003 se conserva como respaldo y evidencia histórica, no
como fuente de resultados para 0004.

## Instalación manual y reversión

1. En PowerShell, ejecute
   `Get-FileHash .\XuperTV-Roku-only-candidate-0004.zip -Algorithm SHA256`.
   Compare con el comprobante de construcción antes de instalar.
2. Conserve una copia verificada de 0003. Abra en el navegador la interfaz
   local **Development Application Installer** del Roku, ingrese las
   credenciales sólo ahí y seleccione **Upload**, después **Install** o
   **Replace**. No descomprima el ZIP ni comparta IP o contraseña.
3. Confirme la versión 2.0.54. Si falla la instalación, arranque o
   autenticación, registre qué etapa falló. Si es bloqueante, reinstale
   manualmente el 0003 verificado sin borrar el registro del dispositivo.
   No ejecute OTA.

## Orden prioritario

| Caso existente | Prueba | Resultado esperado |
| --- | --- | --- |
| RO-01 | Abrir desde Inicio; salir y volver a abrir. | Arranque en login o catálogo según el estado real de la sesión, sin espera infinita. |
| RO-02 | Con sesión autorizada y vigente, reabrir. Separar, si se cuenta con una sesión legítimamente vencida, su renovación. | La sesión válida se reutiliza. La renovación retorna a la página aún vigente una sola vez; autorización fallida no abre el catálogo. Si no se observa vencimiento real, ese subcaso queda NOT_RUN. |
| RO-03 | Entrar a vivo, abrir una categoría y contar si aparecen canales; repetir en VOD y cambiar de sección/categoría durante una consulta. | Se muestran datos de la selección vigente. Una respuesta tardía no reemplaza la nueva selección. Registrar Vivo, VOD y operación fallida por separado. |
| RO-11 | En red de prueba, interrumpir y restablecer durante la primera página y, por separado, con contenido de una página previa ya visible. | Un reintento automático de la misma página al vencer; si también falla, recuperación manual. Se preservan datos y selección previos; una página nueva se incorpora una vez. Si no se induce timeout o no se observa el número de intentos, ese criterio queda NOT_RUN o REVIEW. |
| RO-04 | Tras recuperar el catálogo, abrir un canal compatible de prueba autorizado. | Imagen, avance y audio se confirman por separado. La carga del catálogo no acredita reproducción. |

Los demás casos RO-05 a RO-10 y RO-12 a RO-18 conservan sus procedimientos
en `physical-matrix-0003.md`, aplicados a **0004** con evidencia nueva.
Un resultado parcial, local o de transporte no concede aceptación de C06.

**Aislamiento:** la pérdida reportada por Dirección (30% hacia el Roku,
0% hacia el router con XuperTV cerrada) no identifica la causa de una
falla de catálogo. Si se repite con la app abierta, registre sólo
tamaño de muestra, porcentajes y ventanas comparables. HTTP 403 de ECP
es un límite de observación y se registra aparte de timeout o respuesta
HTTP del servicio de catálogo. No atribuya el timeout a HEVC.

Devuelva ID de caso, versión, tiempo relativo, punto exacto de falla y
estado `PASS/FAIL/REVIEW/NOT_RUN`. No incluya capturas, audio, video,
credenciales, IP, URLs, SSID ni identificadores privados.
