# Separación entre producto, compilación y pruebas Roku

El runtime Roku es BrightScript y SceneGraph; el runtime Desktop es C#.
No se incorporan Python, Node, TypeScript, fixtures ni herramientas de
ingeniería al producto. Python sigue autorizado para Sphinx, gestión,
RTM, Dashboard, Git, verificación, composición local de fuentes y
orquestación de pruebas. El transporte loopback no sustituye la ejecución
de componentes Roku ni su cualificación física.

## Decisiones de arquitectura

- [Playlet](https://github.com/iBicha/playlet/tree/main/playlet-app)
  distingue compilación de aplicación y pruebas; no se copia firma ni
  distribución de librerías.
- [Maestro](https://github.com/georgejecook/maestro-roku-sample)
  distingue perfiles de validación. No se incorpora el framework.
- [Rooibos](https://github.com/rokucommunity/rooibos/blob/master/docs/index.md)
  incorpora fuentes de prueba mediante plugin. Si llega a cualificarse,
  ese perfil permanecerá separado de los miembros de distribución.
- [BrighterScript / RokuCommunity](https://github.com/rokucommunity/BrighterScript/blob/master/docs/bsconfig.md):
  se conserva BSC 0.73.9. La interfaz mínima es un módulo ES de Node sin
  dependencias nuevas. No se añade TypeScript por obligación formal ni
  se activa Roku Deploy.

## Reproducción local

Con Node 22.16.0 y npm 10.9.2 ya cualificados:

    toolchain=$(mktemp -d)
    cp build/toolchain/bsc/package.json build/toolchain/bsc/package-lock.json "$toolchain/"
    npm ci --prefix "$toolchain" --ignore-scripts --no-audit --no-fund
    XPR_BSC_TOOLCHAIN="$toolchain" node --test build/roku-only/node/compile_sources*.test.mjs
    node build/roku-only/node/compile_sources.mjs --toolchain "$toolchain"
    python -B build/roku-only/verify_product_identity_stage.py --toolchain "$toolchain"

El driver coteja versión y lock, crea un proyecto temporal controlado y
desactiva explícitamente plugins, staging, ZIP y despliegue. En RED,
un bsconfig sintético con un plugin inexistente comprobó que
--no-project no bastaba para evitar su descubrimiento en BSC 0.73.9.
En GREEN, el proyecto temporal explícito no cargó la configuración del
árbol fuente. También se prueba el rechazo de un .brs inválido con BSC
real. Son pruebas de compilación, no de aceptación funcional.

El empaquetado y el despliegue se autorizan por separado. 0006 sigue
como referencia física. El Quality Gate bloquea nuevos ZIP, LAB y
solicitudes físicas. BLD07 y las recetas históricas no cambian.

## Inventario

El comando siguiente no abre blobs ni sigue enlaces:

    python -B .agents/tools/inventory_build.py . HEAD

Separa las hojas de la revisión Git de los no rastreados y los
ignorados observados en el entorno. Clasifica configuraciones,
scripts, fixtures, evidencia histórica, temporales y distribuibles.
Un manifiesto, SBOM, suma o informe histórico no es un paquete.
