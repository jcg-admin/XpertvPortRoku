# C06: borrado local, foco y transporte

Ajustes requiere que cada borrado solicitado y el flush tengan éxito
para anunciar una lista vacía. El modelo no lee ni modifica registros
de un equipo: sustituye sólo la interfaz de almacenamiento. Se conserva
la separación entre Historial y Favoritos. Referencia del SDK:
https://developer.roku.com/dev/docs/ifregistrysection

La selección regresa al carril si la cuadrícula o vista previa de la
lista activa queda vacía. Se conservan los cursores de otras secciones.
La orden de pausa no alcanza un Video sin contenido ni uno terminal.
Se conservan las órdenes válidas de pausa y reanudación.

Build & Quality trasladó el arnés de sesión reutilizable. La ejecución
anterior necesitó un alias temporal a los mismos bytes de MainScene
en el laboratorio por una ruta obsoleta. El ejecutor nuevo funciona
sin alias y reproduce diez resultados idénticos. La lista de rutas
heredadas baja de 54 a 53, sin alterar los fixtures ni historiales.

Pruebas simuladas sobre las rutinas productivas y regresiones locales.
No se prueba el registro, el control remoto ni la reproducción en el
Roku físico. No se generó ni publicó paquete.
