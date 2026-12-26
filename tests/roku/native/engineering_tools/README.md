# Herramientas externas de ingeniería, aisladas

`package-lock.json` fija el laboratorio Node 22.16.0/npm 10.9.2 con
Roku Test Automation 3.0.0-alpha.5, Roku Debug 0.24.9 y Roku Deploy
4.0.0-alpha.10. El rango transitorio de BrighterScript resuelve su propia
versión de Deploy: no reemplaza la dependencia explícita alfa ni
el compilador 0.73.9 fijado de la aplicación. No se copian dependencias
Node al perfil Roku. Se conserva el lock, no `node_modules`.

Copie los tres archivos de esta carpeta a un directorio de laboratorio,
con Node/npm en esas versiones, y ejecute ahí:

    npm ci --ignore-scripts --no-audit --no-fund
    npm ls --depth=0
    node smoke.cjs

La instalación descarga únicamente las dependencias fijadas; no ejecuta
sus scripts. El humo bloquea conexiones y escucha TCP/UDP y verifica tres
capacidades reales: RTA interpreta app activa y estado de Video de un
doble; Debug clasifica diagnóstico sintético de XML; Deploy arma un ZIP
sintético y rechaza manifiesto faltante. Ninguna prueba abre un debugger,
modifica un dispositivo ni verifica un sideload. Hay advertencias por
dependencias obsoletas: se limita a ingeniería, no es un dictamen de
seguridad ni se promociona a operación. No se autoriza publicar package
ni compartir configuración del dispositivo.

El perfil C06 adapta el patrón de observadores por instancia, ventana
acotada y separación de alta/evento de RTA, sin trasladar su servidor,
operaciones de registro o RPC. Adapta la división diagnóstico/estado
inspirada en Roku Debug; para el episodio real primero se usan observadores
pasivos. El debugger interactivo queda reservado para una reproducción
supervisada que lo justifique, porque pausar altera los tiempos.

Procedencia: tarballs fuente de Library Roku Test Automation 3.0.0-alpha.5
y Roku Debug 0.24.9 revisados bajo MIT; Deploy 4.0.0-alpha.10 se resuelve desde
el registro npm y su integridad consta en el lock. No se redistribuye el
código de esas dependencias, sus binarios, ni el componente ODC de RTA.
