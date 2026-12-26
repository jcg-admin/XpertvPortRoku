# Catálogo de Roku: reproducción de timeout y recuperación

0003 instalado (**2.0.52**) no se reemplaza. La configuración de ensayo
0003-catalog aplica una segunda capa al perfil completo sólo para
validación local (manifest 2.0.54); no publica ni instala.

- **run_catalog_timeout_transport.py**: ejecuta XuperTask del ZIP exacto, incluyendo
  ramas de autorización HTTP, espera y AsyncCancel. Sólo dobla el reloj,
  el puerto, roUrlTransfer y cualquier persistencia de host. Cero red.
- **run_catalog_timeout.py**: usa los manejadores de la interfaz del ZIP o del árbol
  de producto. El evento y el proveedor se sustituyen por dobles.
  RED demuestra los límites del código existente; GREEN valida
  una repetición automática por timeout, luego una acción explícita,
  cancelación por propietario/contexto y conservación de páginas.
- Un estado de sesión sin autorizar no es un timeout. Sólo el parser
  productivo, al señalar renovación, puede programar la reanudación
  de la misma página. Una renovación no resucita una categoría retirada
  ni concede acceso, y el caso repetido pasa a recuperación explícita.
- Un código HTTP recibido del proveedor se distingue de un vencimiento
  de transporte; HTTP 403 de ECP es otro endpoint. No se determina
  con estos datos si el proveedor falló, ni por qué no se muestran
  canales en vivo. No se prueba una causa de HEVC o del instalador.

## Comandos

Desde la raíz y con los perfiles brs 0.45.0 y BrighterScript 0.73.9:

    python -B .agents/tools/roku/run_catalog_timeout_transport.py XuperTV-Roku-only-candidate-0003.zip /path/to/brs
    python -B .agents/tools/roku/run_catalog_timeout.py XuperTV-Roku-only-candidate-0003.zip /path/to/brs --expected red
    python -B build/roku-only/build_candidate.py --revision FULL_COMMIT --profile 0003-catalog --bsc /path/to/bsc --proof proof.json local-only.zip
    python -B .agents/tools/roku/run_catalog_timeout.py local-only.zip /path/to/brs --expected green
    python -B .agents/tools/roku/run_catalog_timeout_parser.py local-only.zip /path/to/brs --expected green

Las pruebas de sesión, arranque y portal controlado siguen por separado.
Sólo los resultados posteriores sobre el Roku pueden confirmar la causa
y recuperación física.

## Lectura de las referencias

- Unit Testing Framework: aserciones por caso y ejemplo de callback con
  DataRequest. Se emplea el verificador existente, no una nueva librería.
- SGDEX: ContentManager y ContentManagerUtils separan vista, foco,
  carga y callback. Se mantiene dueño explícito del resultado.
- Emby: BaseDataLoader y PaginatedDataLoader distinguen estado de carga,
  contenido cargado y petición posterior; los resultados válidos no
  se descartan al fallar una página.
- Network Benchmark: Transaction y MainScene separan medición de
  transporte y actualización visual. No se usa su tráfico ni se toma
  una medición de red como diagnóstico del Portal.
- Dolby Audio Sample: HomeScene comprueba CanDecodeAudio(EAC3) y maneja
  Video por separado. Un timeout anterior al catálogo no es un fallo
  de audio ni de vídeo.

Los otros archivos revisados aportan contexto: SDK Development Guide
para carga de datos, dev-doc v2.0 para Task y transporte, Hello World
para arranque, Multi Live y VideoPlayer Channel para ciclo del Video,
brs-testbed para compatibilidad de lenguaje, Maestro para dobles,
Playlet para separar observación y estado interno, Rooibos alfa sólo
como referencia de suites y Datadog para límites de telemetría. No se
usaron dependencias, infraestructura o contenido externo de esas
referencias. Conservar los perfiles vigentes; no adoptar Rooibos alfa.
