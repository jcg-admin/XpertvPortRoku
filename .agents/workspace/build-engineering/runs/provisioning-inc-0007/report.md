# XPR-W03-BUILD-0014-01 — Entrega inc-0007

Padre local: inc-0006, f5c725cd0a1fc6dc6407c38781e0b15d133e51d5.
Referencia integrada: coord-0014 / xpr-integrated-0012, 6815806f.
Se verificaron 792 archivos y cinco componentes recibidos. No se ejecutaron
ni redistribuyeron los componentes ni los EXE originales.

## BLD01--BLD07

- BLD01: se contrastaron las opciones, fuentes y referencias del perfil
  Roslyn directo; se preservaron los cuatro originales. No se atribuye
  históricamente MSBuild, Locator, Source Link o GitVersioning.
- BLD02: siete postimágenes de código AP01--AP05 de inc-0006 conservadas;
  dos documentos conciliados (toolchain requirió resolver dos secciones
  agregadas al final). 19 pruebas de perfiles y activación satisfactorias.
  No se ejecutó una nueva adquisición ni instalación. Se conserva evidencia
  previa de 34 originales recuperados, no custodia aprobada.
- BLD03: candidato SDK-style para Bridge e Installer, referencias explícitas,
  net48, C# 5, WinExe, AnyCPU, atributos de Version.cs controlados y recurso
  con hash. Verificación XML; falta evaluación efectiva MSBuild, restauración
  y compilación. No se impone Locator ni plugins externos.
- BLD04: adaptador a research/packages.py, target MSBuild y prueba de fallo
  parcial RED/GREEN. Dos paquetes independientes de blobs integrados sin
  stage() ni bsc: 76 entradas, 1498926 bytes y huella idéntica. Se compararon
  por separado con los dos ZIP originales. No es N4 ni reproducción histórica.
- BLD05: seis identidades ZIP históricas preservadas; cuatro PE pendientes.
  No hay SDK, Mono, MSBuild ni bsc disponibles. No hay nuevas compilaciones.
- BLD06: cinco componentes verificados por tamaño y hash; tres nupkg CRC,
  firmas presentes sin verificar. Dos TAR de fuentes sin DLL/EXE/nupkg.
  Los dos paquetes net46 coinciden por ID/versión con Locator; MicroBuild
  no coincide. Source Link y GitVersioning quedan opcionales y no se ejecutan.
  No hay cualificación funcional nueva de los arneses BrightScript/C#.
- BLD07: RED global por build/node-tools.sh; se localizó otro registro de
  la versión histórica del propio verificador. Se conservaron los dos
  registros originales, recuperando sus blobs en 5650277f y 627d4b1a.
  El candidato verifica el archivo activo contra HEAD y limita las excepciones
  a las dos identidades adjudicables; nueve pruebas nuevas y 11 regresiones.
  Con el registro de nueve productos, verificación combinada: 10 actividades,
  175 artefactos. El script registra la revisión efectiva luego del commit;
  no copiar el manifiesto experimental ni su revisión a la integración.

## Integración y documentación

El patch único propone 21 rutas, con preimágenes y postimágenes exactas.
Incluye página reStructuredText enlazada desde doc/index.rst y hallazgo
bajo .agents/workspace/build-engineering/findings/. Debido a Ownership,
las rutas compartidas permanecen como propuestas en este Delta. Después de
adjudicar e incorporar el patch en un commit integrado, ejecutar
register-build-evidence.py desde el expediente, pasando la raíz del repositorio
y candidate-identity.json; registra nueve productos contra el HEAD efectivo.
Revisar y confirmar el cambio del manifiesto en un segundo commit. El script
rechaza discrepancias y no sustituye ningún registro anterior. Se probó sobre
un clon independiente. Sphinx/Furo y PlantUML no disponibles; no se declara
render. El primer intento de commit experimental fue rechazado por hook por
salto de línea literal, se corrigió el mensaje. No hubo escrituras remotas.

## Frontera

X01, X02 (P0) y X03 abiertas; W03-C5-04 pendiente. Coordinar adjudicación
con W01 (bsc, brs y ZIP), W02 (SDK/net48, CIL/PE y arneses) y Coordinación
(inc-0006 aún no recibido en coord-0014, patch combinado y registros).
No activar consumidores ni migrar la vía histórica antes de cualificar
herramientas y entradas. No N5, no promoción canónica.
