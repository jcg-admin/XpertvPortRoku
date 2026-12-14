# Hallazgos coord-0014

- BLD-F01 (hecho): `research/workspace.py --baseline HEAD` en 813c6d8b502fbbba6d437d64f091b8ca40bba360
  falla por tamaño de `build/node-tools.sh`. El manifiesto histórico
  declara 627d4b1ae6959b101a465d50e24489566412de6d, pero esa revisión no contiene la ruta registrada.
  `git show 5650277f8bdb12a88536b7eaa0b4b86912c12211:build/node-tools.sh` recupera exactamente
  593 bytes y SHA-256 `5dce7afdd5539c1fe3ec2dffa4936a5994c215b2d1dbc924230e36eb20f32e7f`. El archivo activo tiene
  881 bytes y huella `4f0d1c4964b2e12ec8c04826e442c247a3a047f128596b1e5b6c4784a5bafe6d`. No se sustituye ninguna
  huella; corregir el verificador y registrar revisión efectiva mediante TDD.
- BLD-F02 (hecho): las cinco referencias de Dirección se recuperaron byte
  a byte desde Library/Roku; tres nupkg pasan CRC y dos TAR son fuentes.
  MicroBuild 1.0.0 tiene ID distinto de MicroBuild.Core 0.3.0.
  Evidencia: .agents/workspace/build-engineering/runs/coord-0014/build-reference-receipt.json.
- BLD-F03 (hecho): el build actual invoca csc.dll directamente con net48;
  empaqueta con Python y valida con bsc. No hay proyectos .csproj/.sln
  versionados. Véanse build/profile.json, build/candidates.py y
  .agents/tools/packages.py. Los cuatro originales coinciden con la base.
- BLD-F04 (propuesta): build MSBuild declarativo paralelo, separado por
  perfil y sin modificar entradas históricas; Source Link y GitVersioning
  sólo si se verifica la trazabilidad y se adjudican diferencias. Pendiente
  de SDK, referencias, restauración y pruebas. No atribuir uso histórico.
- BLD-F05 (hecho): dashboard se había quedado en coord-0006; se añadió
  conciliación hasta coord-0014. El workspace previo no reflejaba la
  coordinación posterior. No se acredita render Sphinx sin herramientas.

Disposición: evidencia preservada, propuestas pendientes, X01--X03 abiertas.

- BLD-W01-01 (hecho, inc-0009): 72/72 blobs de cada ZIP histórico
  recuperados; dos empaquetados por original idénticos usando metadatos
  conservados y DEFLATE 6. No se identifica el ambiente histórico.
- BLD-W01-02 (hecho): cuatro empaquetados experimentales (dos por
  revisión), 76 entradas, CRC/XML/rutas/recursos correctos; bsc/brs no
  ejecutados. Siete pruebas del verificador de recepción pasan tras RED.
- Evidencia: research/worker01/inc-0009/package-results.json; autoridad
  doc/engineering/reach.rst. Próxima prueba: target separado W03 y recurso
  CLR W02; W01 bsc/brs y R01--R05 según precondiciones.

- coord-0016: se admite la sustancia de BLD-W02-F01–F04 sobre PE/CLR y staging. El recurso histórico se verifica directamente; los candidatos no se compilaron. Véase la actividad desktop-build-resource. XPR-BLD-F01 permanece abierto.

## Recepción coord-0018

W03: 74 altas, 24 rutas candidatas exactas, 56/57 contratos. Se
registraron 11 productos en un clon experimental, pero tres registros
históricos adicionales requieren verificación por revisión. Sus bytes
originales se recuperan íntegros. Se mantiene BLD07 abierto y se
difiere la activación del patch. Reutilizar constructor W01 inc-0010,
cuatro proyectos W02 y controles de identidad antes de publicar.

## Recepción npm coord-0023

Dos fuentes nominalmente coincidentes, sin JavaScript principal compilado.
Se recuperan 34 tarballs de caché local y se publican con recibo de custodia;
214 pendientes deduplicados por SHA-512. Verificación local de identidad,
no instalación. Se conserva el perfil histórico y se mantienen las
responsabilidades de aprovisionamiento de Worker-03.

## Aprovisionamiento npm coord-0024

Custodia npm Linux completa; instalación offline privada reproducida
con lockfiles históricos. Validación bsc real sin despliegue. Ejecución
brs de dos programas de audio y cinco controles A satisfactorios.
Cuatro registros PMT no son JSON válido; sonda mínima reproduce el
problema del intérprete. No acredita defectos nativos ni cierre X02.
Se conservan los logs exactos y la frontera de AP01--AP05.

## Recepción modular coord-0025

Se preserva inc-0010 y se reproducen sus 55 contratos sobre coord-0021.
Fachada BLD04 integrada tras contrastar 76 entradas y salida adjudicada.
Fachada administrada conciliada con v2 de W02, sin modificar evidencia
histórica ni emitir PE. Los mensajes de tres subcasos F02 se ajustan al
diagnóstico v2, no los estímulos. AP pendiente: toolchain evolucionado,
transición obsoleta y validación efectiva de su nuevo aprovisionador.
248 originales comprobados y ocho sin aviso identificado por nombre.

## Recepción coord-0027

W03 inc-0011, 89 altas, AP 18 postimágenes. Se reproducen 71 contratos y
73 tras corregir sondas npm y activación Node ante variables heredadas.
Ambos árboles instalados coinciden exactamente con W03. Se conservan
las propuestas pendientes: seis avisos exactos, procedencia anfitriona
y autorizaciones externas. No se evalúan exportaciones de fixtures ni
se emiten permisos compartidos. Nueva transición BLD07 sobre coord-0026.

## coord-0028

SDK/net48 originales recibidos y recuperados de Library. Ocho builds Roslyn, cuatro pares idénticos, ocho admisiones PE32, Restore MSBuild bloqueado por NuGet-Migrations. Evidencia en research/runs/coord-0028/. Sin ejecución Windows ni promoción.

## coord-0030

XDG_RUNTIME_DIR privado resuelve NuGet-Migrations en este ambiente; Restore y Build 8/8, cuatro pares, 682 CIL iguales, PE distintos de Roslyn. Se preservan F04 y RED del Installer, con autoridad dirigida D04. No OTA ni X01. Ver research/runs/coord-0030/.
