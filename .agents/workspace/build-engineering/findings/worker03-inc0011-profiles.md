# Restauración privada Node y admisión candidata

XPR-W03-BUILD-0025-01, sobre 0223bb885b12078b1bc9ca9277374be141f4a7d0.

Hecho: los originales 214 + 34 se verificaron contra el recibo adjudicado.
El primer núcleo AP falló por doble carga de /dev/null como configuración
usuario/global de npm; la corrección usa archivos distintos en el destino
privado. Ambos lotes se restauraron con Node 22.16.0/npm 10.9.2 y locks
intactos: 187 y 103 instancias. Se exige identidad del árbol antes de
activar, no sólo el hash del CLI. No se activaron rutas compartidas.

Frontera: los candidatos de admisión de custodia, anfitrión y activación
requieren adjudicación independiente. Dos avisos MIT completos en README,
uno con copyright y enlace, cinco referencias sin texto exacto. La
auditoría de seguridad en línea, ejecución Roku nativa y PE siguen
pendientes. No sustituir las autoridades históricas. La recuperación
privada no exige .NET ni Python 3.12 para los lotes Node.
