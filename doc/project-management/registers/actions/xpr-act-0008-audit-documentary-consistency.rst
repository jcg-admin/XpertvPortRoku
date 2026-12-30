.. _xpr-act-0008:

===================================
Auditoría documental complementaria
===================================

:Versión: 1.0.0
:Estado: PRE operativo; revisión independiente de sólo lectura.
:Identificador: XPR-ACT-0008

Responsable XPR-COORD-01; ejecutor Documentation Engineering
(activate_portal). Revisión de hallazgos: PM/BA para prioridad y
trazabilidad, Architecture para contratos vigentes, y Quality
independiente para evidencias y alcance. Base de documentación
d62cba7f; contrastar producto con bb6163d95589e973b64990cfd47fb166c1a6cde4.
Dependencias: árbol versionado y autoridad documental existentes,
``.agents/context/assignment-template.md``. No hay reserva global,
ni escritura de producto o documentación en esta asignación.

DoD: inventario recursivo de doc, incluidos archivos nuevos del corte,
y clasificación de vigencia (actual, histórico, obsoleto, incompleto,
contradictorio, derivado o referencia) con ruta/línea y evidencia
suficiente. Distinguir una discrepancia puntual de la aceptación
global. Enviar hallazgos a las especialidades para adjudicar
correcciones incrementales por archivo; no copiar toda la auditoría
a otro registro ni sustituir las fuentes existentes.

Relevo: revisión exacta, conteo, hallazgos priorizados, propietario,
evidencia y limitaciones; destino Coordinación, no publicación. No
interrumpir ACT0005 que está ejecutando la proyección de d62cba7f,
ni cambiar la condición protegida de :ref:`xpr-dec-0002`.

Avance parcial: primer inventario de 320 rutas, 35 cambiadas respecto
a bb6163d, 640 referencias internas sin faltantes ni duplicados
detectados; seis revisiones manuales y revisión profunda en curso.
Hallazgos por adjudicar: perfil de receta Build, separación de
registro de ejecución histórico/actual y antecedente de cartera de
bundles. Prioridad P1/P2; no cerrar hasta revisar el informe final.

Segundo avance: 22 archivos revisados manualmente; inventario provisional
320 rutas, 640 referencias doc/ref y 255 directivas toctree, include,
image y literalinclude sin faltantes estáticos. Sphinx NOT_RUN.
La auditoría aporta localizadores y criterio de corrección, no una
autorización de reescritura masiva.

* P1 Build/Architecture: doc/engineering/build.rst:4–24, distinguir
  receta histórica owned y perfil canónico; revisar contrato exacto
  antes de corregir instrucciones, sin construir ni cambiar gate.
* P1 PM/BA: execution-register.rst:7–9,43–54, separar autoridad
  histórica y actual; governance.rst:11, distinguir prohibición
  de la sesión antigua del Git/PR vigente; repository-branches.rst:45–52,
  0dafd2c8 no es punta actual. Dependencia: revisión del remoto de
  sólo lectura y registros DEC/ACT existentes. DoD: fuentes fechadas
  y enlaces a autoridad actual, sin sustituir antecedentes ni afirmar
  avance de stage. Quality revisa exactitud de alcance.
* P2 PM/BA/Architecture: planning/coordination-portfolio.rst:56–67,
  cartera de bundles como antecedente; índices con base de organización
  21c9c841 no son revisión actual de producto. Requisitos históricos
  de Installer deben distinguir retiro del producto activo. Adjudicar
  por familia y archivo tras confirmar contrato y dependencias, no
  reemplazar cabeceras o bases globalmente.

Las correcciones se reservan por separado, con criterios verificables
y revisión independiente. No retrasar ACT0005 ni el caso productivo
ACT0009; ACT0008 permanece abierto.

Informe de auditoría independiente conservado en Library bajo custodia autorizada (SHA-256 cf71e14e0318a7daf46cc30ee6b30ed7d0e16104e5bc8c471569203e2600ba05). Referencia de evidencia privada, no se incorpora contenido al repositorio; correcciones por alcance en ACT0010 y demás pendientes. No equivale a revisión semántica integral.
