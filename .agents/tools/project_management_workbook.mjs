/** Construye la vista Excel de XPR desde el modelo auditado. */
import { execFileSync } from "node:child_process";
import { createRequire } from "node:module";
import { mkdtemp, readFile, rename, rm } from "node:fs/promises";
import { dirname, join } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const [, , model_path, workbook_path] = process.argv;
if (!model_path || !workbook_path) {
  throw new Error("Usage: project_management_workbook.mjs MODEL.json OUTPUT.xlsx");
}
const modules = process.env.CODEX_PRIMARY_RUNTIME_NODE_MODULES;
const { Workbook, SpreadsheetFile } = modules
  ? await import(pathToFileURL(createRequire(join(modules, "_xpr_loader.cjs"))
    .resolve("@oai/artifact-tool")))
  : await import("@oai/artifact-tool");

const model = JSON.parse(await readFile(model_path, "utf8"));
const workbook = Workbook.create({ defaultFont: "Calibri" });
const first = 6;
const cover = "#172D49";
const accent = "#17766F";
const slate = "#EBF2F8";

const range = (name, col) => {
  const last = first + Math.max(model.sheets[name].rows.length, 1) - 1;
  return `'${name}'!$${col}$${first}:$${col}$${last}`;
};
const count = (name, col) => `COUNTA(${range(name, col)})`;
const has = (name, col, value) => `COUNTIF(${range(name, col)},"${value}")`;
const profile = (name, status, population) => (
  `COUNTIFS(${range("Test Cases", "B")},"${name}",${range("Test Cases", "D")},"${status}",${range("Test Cases", "N")},"${population}")`
);
const columnFor = (name, heading) => {
  let position = model.sheets[name].headers.indexOf(heading) + 1;
  if (!position) throw new Error(`Missing workbook field: ${name} / ${heading}`);
  let address = "";
  while (position > 0) {
    position -= 1;
    address = String.fromCharCode(65 + position % 26) + address;
    position = Math.floor(position / 26);
  }
  return address;
};
const compilationColumn = columnFor("Test Cases", "Compilation evidence");
const taskStateColumn = columnFor("Task Board", "Current operational state");
const metrics = [
  ["Tareas operativas", count("Task Board", "A"), "Una fila por ID único"],
  ["En revisión histórica", has("Task Board", "F", "review"), "No equivale a aceptación"],
  ["En refinamiento histórico", has("Task Board", "F", "refinement"), "Incluye observaciones sin recepción"],
  ["En curso histórico", has("Task Board", "F", "in_progress"), "Ejecución parcial histórica"],
  ["Bloqueadas históricas", has("Task Board", "F", "blocked"), "Bloqueo local"],
  ["Aceptadas históricas", has("Task Board", "F", "accepted"), "No hay autoaceptación"],
  ["P0", has("Task Board", "E", "P0"), "Prioridad declarada o del PBI"],
  ["P1", has("Task Board", "E", "P1"), "Prioridad declarada o del PBI"],
  ["P2", has("Task Board", "E", "P2"), "Prioridad declarada o del PBI"],
  ["PBI de producto", has("Product Backlog", "C", "product_pbi"), "Sin épicas, Features ni infraestructura"],
  ["PBI de coordinación", has("Product Backlog", "C", "coordination_pbi"), "Infraestructura"],
  ["Funcionales candidatos", count("Functional Requirements", "A"), "No aprobados"],
  ["No funcionales observados", count("Observed NFR Constraints", "A"), "Observaciones, no SLA"],
  ["De negocio aprobados", has("Business Requirements", "C", "approved"), "No consta catálogo aprobado"],
  ["Con verificación histórica", has("Coverage Report", "E", "historical_simulation"), "Contrato y bitácora; sin físico"],
  ["Candidatos sin vínculo individual", `COUNTBLANK(${range("Operational RTM", "I")})`, "No suma observaciones de NFR"],
  ["DoR sin adjudicar", has("Task Board", "X", "not_adjudicated"), "No implica incumplimiento probado"],
  ["DoD sin adjudicar", has("Task Board", "Y", "not_adjudicated"), "No implica incumplimiento probado"],
  ["Evidencias históricas verificadas", has("Evidence Register", "I", "verified_bytes"), "Referencias, no archivos únicos"],
  ["Hallazgos abiertos", has("Audit Findings", "C", "open"), "No incluye proyecciones históricas registradas"],
  ["Dependencias obligatorias sin cumplimiento", has("Dependencies", "E", "required_completion_not_verified"), "Sólo ruta crítica vigente; la exclusión no supone cumplimiento"],
  ["Riesgos registrados", count("Risks", "A"), "No equivale a riesgos activos aprobados"],
  ["Entregas locales sin aceptación", has("Deliverables", "B", "integrated_local_not_accepted"), "No cuenta promoción"],
  ["Roku vigente PASS", profile("Roku local vigente", "PASS", "current"), "brs; no Roku físico"],
  ["Desktop vigente PASS", profile("Desktop portable vigente", "PASS", "current"), ".NET 8; no Windows nativo"],
  ["Desktop vigente FAIL", profile("Desktop portable vigente", "FAIL", "current"), "Sólo la ejecución vigente"],
  ["Desktop histórico NOT_RUN", profile("Desktop portable", "NOT_RUN", "historical"), "No son fallas ni parte de la corrida vigente"],
  ["Windows/net48 histórico NOT_RUN", profile("Windows/net48", "NOT_RUN", "historical"), "Compilar no acredita ejecución"],
  ["Windows/net48 históricos compilados",
    `COUNTIFS(${range("Test Cases", "B")},"Windows/net48",${range("Test Cases", "N")},"historical",${range("Test Cases", compilationColumn)},"compiled")`,
    `Compilación independiente de ejecución; denominador: ${model.summary.historical_net48_compilation.total} casos de la campaña histórica`],
  ["Pruebas sin disposición de trazabilidad", has("Test Cases", "L", "not_adjudicated"), "No equivale a faltar un requisito individual"],
  ["Candidatos únicos", count("Candidate Catalog", "A"), "Partición funcional/no funcional sin duplicados"],
  ["Atributos BABOK evaluados", count("NFR Attributes", "A"), "No equivale a requisitos aprobados"],
  ["Unidades inventariadas", count("Knowledge Unit Audit", "A"), "No equivale a revisión semántica"],
  ["Unidades pendientes", has("Knowledge Unit Audit", "L", "*pending*"), "Revisión y conciliación semánticas pendientes"],
  ["Adjudicaciones documentales", has("Knowledge Unit Audit", "L", "reviewed_documentary"), "Sin aprobación de producto"],
  ["Casos históricos reverificados", count("Retained Phase Comparison", "A"), "No sumar RED, GREEN y REFACTOR"],
  ["No funcionales candidatos", count("Non Functional Requirements", "A"), "Tipo primario no funcional"],
  ["Asociaciones a atributos NFR", has("References", "A", "requirement_attribute"), "No son requisitos ni cobertura"],
  ["Vínculos candidatos por grupo", count("Campaign Context Links", "A"), "No equivale a verificación individual"],
  ["Roku vigente FAIL", profile("Roku local vigente", "FAIL", "current"), "Sólo la ejecución vigente"],
  ["Roku histórico PASS", profile("Roku local", "PASS", "historical"), "Referencia previa; no sumar"],
  ["Desktop histórico PASS", profile("Desktop portable", "PASS", "historical"), "Referencia previa; no sumar"],
  ["Desktop histórico FAIL", profile("Desktop portable", "FAIL", "historical"), "Referencia previa; no sumar"],
  ["Replay cruzado no aditivo", has("Test Cases", "N", "overlap_not_additive"), "Oráculos repetidos con otros insumos; no sumar"],
  ["Tareas en revisión vigente", has("Task Board", "Z", "review"), "Distinto del estado histórico de recepción"],
  ["Revisión con residuales", has("Task Board", "Z", "reviewed_residuals"), "Decisión documentada, no aceptación"],
  ["Tareas con trabajo de laboratorio", has("Task Board", "Z", "lab_work_verified"), "Sin activar consumidores"],
  ["Cualificación documental", has("Task Board", "Z", "documentary_qualification"), "Criterios técnicos reservados"],
  ["Transiciones vigentes", count("State Transitions", "A"), "Reproducibles desde Git"],
  ["Casos vigentes sin disposición", `COUNTIFS(${range("Test Cases", "N")},"current",${range("Test Cases", "L")},"not_adjudicated")`, "421 pendientes en la línea base"],
  ["Casos sin requisito individual", `COUNTBLANK(${range("Test Cases", "K")})`, "Contexto e infraestructura no acreditan requisitos"],
  ["Vigentes con verificación individual", `COUNTIFS(${range("Test Cases", "N")},"current",${range("Test Cases", "R")},"individual_requirement_verification")`, "No incluye responsabilidad ni contexto"],
  ["Tareas iniciadas con evidencia histórica", has("Task Board", "AA", "historically_observed"), "No se crean altas nuevas"],
  ["Tareas con terminación verificada", count("Task Board", "AB"), "Terminar el entregable no concede aceptación automática"],
  ["Tareas terminadas y aceptadas por alcance", count("Task Board", "AC"), "Aceptación explícita, no promoción"],
  ["Aceptaciones documentales vigentes", has("Task Board", "AC", "documentary_deliverable"), "No confiere cualificación nativa"],
  ["Aceptaciones técnicas de modelo", has("Task Board", "AC", "isolated_lab"), "No equivale a aceptación de producto"],
  ["Tareas reabiertas por decisión", has("Task Board", "AD", "reopened"), "Sólo con nuevo hecho y autoridad"],
  ["Tareas con impedimento comprobado", count("Task Board", "AF"), "Local, no bloqueo del proyecto"],
  ["Obligaciones directas completadas", `COUNTIFS(${range("Action Register", "A")},"XPR-COORD-OBL-*",${range("Action Register", "D")},"accepted")`, "Sólo alcance adjudicado"],
  ["PBI con aceptación explícita", has("Product Backlog", columnFor("Product Backlog", "PBI acceptance"), "granted"), "19 de producto más 13 de coordinación; no se heredan cierres de tareas"],
  ["Criterios de PBI registrados", count("PBI Criteria", "A"), "Un criterio por declaración original; denominador = 45"],
  ["Criterios de PBI cumplidos por alcance", has("PBI Criteria", "D", "met_bounded"), "No acredita aceptación del PBI"],
  ["Criterios de PBI pendientes", has("PBI Criteria", "J", "pending"), "Incluye evidencia parcial, no equivale a falta de actividad"],
  ["Entregables descompuestos de coordinación", count("Coordination Work", "A"), "Separados del registro histórico de 108 tareas"],
  ...(model.sheets["Modular Backlog"] ? [[
    "Trabajo modular en cola", model.summary.modular_backlog.workstreams
      ? `COUNTIFS(${range("Modular Backlog","H")},"queued",${range("Modular Backlog","Q")},"increment")`
      : has("Modular Backlog", "H", "queued"),
    "Trabajo nuevo, no incluido en las 108 tareas históricas ni en las aceptaciones",
  ], [
    "Trabajo modular en curso", model.summary.modular_backlog.workstreams
      ? `COUNTIFS(${range("Modular Backlog","H")},"in_progress",${range("Modular Backlog","Q")},"increment")`
      : has("Modular Backlog", "H", "in_progress"),
    "Requiere evidencia de ejecución; no acredita aceptación",
  ]] : []),
  ...(model.sheets["Remaining Work"] ? [
    ["Histórico sin aceptación", has("Remaining Work", "A", "historical_open"),
      "Sólo tareas de la población histórica de 108, no incluye las aceptadas"],
    ["Incrementos modulares registrados", has("Remaining Work", "A", "modular_increment"),
      "No incluye los frentes de seguimiento ni implica aceptación"],
    ["Obligaciones en cualificación", has("Remaining Work", "A", "qualification_scope"),
      "Identidades de Action Register; no sumar con el backlog"],
  ] : []),
  ...(model.summary.product_value_review ? [
    ["Histórico revisado: trabajo para este sprint",
      has("Remaining Work", "D", "sprint"), "Sólo disposición por valor, no equivale a aceptación"],
    ["Histórico revisado: trabajo para el backlog futuro",
      has("Remaining Work", "D", "future"), "No desplaza lo indispensable para el Sprint Goal"],
    ["Histórico revisado: sin ejecución duplicada",
      `COUNTIF(${range("Remaining Work","D")},"superseded")+COUNTIF(${range("Remaining Work","D")},"obsolete")`,
      "Sustituidas u obsoletas: preservar identidad y evidencia; no son aceptaciones"],
  ] : []),
  ...(model.sheets["Modular Completion"] ? [
    ["Criterios con cierre local", has("Modular Completion", "C", "completed_local"),
      "Resultado terminado en alcance local; no cierra su incremento padre"],
    ["Criterios pendientes de cualificación", has("Modular Completion", "C", "awaiting_qualification"),
      "Implementación local verificada; no otorga entrada al Quality Gate ni aceptación nativa"],
    ["Incrementos con evidencia parcial y residual", `COUNTIFS(${range("Modular Backlog","Q")},"increment",${range("Modular Backlog","H")},"in_progress")`,
      "Trabajo modular con evidencia de ejecución que no cumple todo el criterio de terminación"],
  ] : []),
  ...(model.sheets["Sprint Backlog"] ? [
    ["Sprint de distribuibles: criterios", count("Sprint Backlog", "A"), "Alcance propio; no se suma al histórico"],
    ["Sprint de distribuibles: verificados localmente", has("Sprint Backlog", "F", "verified_local"),
      "No acredita construcción ni cualificación"],
    ["Sprint de distribuibles: bloqueados", has("Sprint Backlog", "F", "blocked"),
      "Incluye autorización de construcción y sustitución"],
  ] : []),
  ["Dependencias obligatorias resueltas", has("Dependencies", "E", "required_completion_verified"), "Aceptación explícita de la condición de entrada"],
  ["Casos del kit nativo candidato", has("Native Kit Catalog", "A", "kit_0006_candidate"), "Campaña Windows/NTFS separada; no se suma a 113 históricos"],
  ["Casos del kit sin ejecución nativa", `COUNTIFS(${range("Native Kit Catalog", "A")},"kit_0006_candidate",${range("Native Kit Catalog", "F")},"NOT_RUN")`, "El kit compilado no cuenta como ejecución"],
  ["Windows/net48 0007 PASS", `COUNTIFS(${range("Native Kit Catalog", "A")},"kit_0006_candidate",${range("Native Kit Catalog", "F")},"PASS")`, "Una sola campaña; NTFS, sin duplicar históricos ni portables"],
  ["Windows/net48 0007 FAIL", `COUNTIFS(${range("Native Kit Catalog", "A")},"kit_0006_candidate",${range("Native Kit Catalog", "F")},"FAIL")`, "Códigos de ejecución y validación reconciliados"],

  ["D05: caso nativo aceptado", has("References", "A", "accepted_native_windows_ntfs"), "Corte abrupto en dos variantes; no se repite"],
  ["D05: caso ACL pendiente", has("References", "A", "acl_review_auto_inherited"), "DACL ordenada igual; auto_inherited cambió, sin determinar efecto"],
  ["Autonomía Roku: criterios físicos pendientes", has("References", "A", "roku_autonomy_native_pending"), "Cinco criterios autorizados; la infraestructura de prueba no es una dependencia productiva"],
  ["Autonomía Roku: controles locales no aditivos", has("Directed Results", "E", "network_autonomy_local_scope"), "Arranque y callbacks con dobles; no son autenticación real"],
  ["Controles Portal permanentes, no aditivos", has("Directed Results", "E", "portal_permanent_control"), "Renovación, paginación y procedencia; no acredita sesión real"],
  ["Integraciones HTTP locales verificadas", has("Directed Results", "E", "http_loopback_integration"), "No acredita red nativa ni prueba física"],
  ["Kits nativos preparados, no ejecutados", has("Evidence Register", "J", "prepared_native_not_run"), "Custodia verificada; ejecución reservada a Dirección"],
  ["Dependencias históricas fuera de ruta", has("Dependencies", "E", "required_excluded_by_direction"), "Pendientes archivadas; no cuentan como resueltas"],
  ["Resultados dirigidos por fase, no aditivos", count("Directed Results", "A"), "Fases y controles de alcance acotado; no se suman a campañas vigentes"],
  ["Roku físico: casos con reproducción visible", has("References", "A", "roku_diagnostic_visual"), "Cuatro casos de un canal diagnóstico; no acredita audio, subtítulos ni autonomía"],
  ["Roku-only: candidatos completos entregados", has("References", "A", "roku_only_candidate_delivered"), "ZIP verificable de producto; no equivale a instalación ni aceptación"],
  ["Roku-only: instalaciones confirmadas", has("References", "A", "roku_only_installed"), "Instalaciones observadas de 0001, 0003 y 0004; no confieren aceptación"],
  ["Roku-only 0001: casos con observación parcial", has("References", "A", "roku_only_0001_observed_partial"), "Seis casos parciales; no confieren aceptación funcional"],
  ["Roku-only HLS: regresiones locales aprobadas", has("References", "A", "roku_only_hls_local_pass"), "Pruebas de 0003 con entradas controladas; no acreditan hardware"],
  ["Roku-only HLS: defectos reproducidos en 0002", has("References", "A", "roku_only_hls_legacy_failure"), "Resultados RED de la clasificación previa; no se suman a GREEN"],
  ["Roku-only 0003: casos con observación parcial", has("References", "A", "roku_only_0003_observed_partial"), "Evidencia histórica de Dirección; no se transfiere a 0004"],
  ["Roku: frentes de cualificación consolidada", has("References", "A", "roku_native_permanent_campaign"), "Incluye RO-14; no reabre la matriz de 0002 ni consolida ACL"],
  ["Roku catálogo: defectos reproducidos en 0003", has("References", "A", "roku_catalog_baseline_fail"), "RED local, no atribuye indisponibilidad al Portal ni a HEVC"],
  ["Roku catálogo: controles de recuperación local", has("References", "A", "roku_catalog_fixed_local"), "GREEN local de filtro; no acredita renovación o reproducción físicas"],
  ["Roku-only: casos físicos sin ejecutar", has("References", "A", "roku_only_product_not_run"), "De los 18 casos vigentes de 0004; sin campañas históricas"],
  ["Roku-only 0004: casos FAIL", has("References", "A", "roku_only_product_fail"), "RO-01 y RO-04; el PASS de instalación no cambia el estado del caso"],
  ["Roku-only 0004: casos parciales", has("References", "A", "roku_only_product_review"), "RO-02 y RO-03; sesión reutilizada y catálogos visibles, sin criterios completos"],
  ["Roku-only 0004: criterios bloqueados", has("References", "A", "roku_only_criterion_blocked"), "Reapertura desde menú; es un criterio de RO-01, no un caso adicional"],
  ["Roku LAB: instalaciones autorizadas", has("References", "A", "roku_0004_lab_install_authorized"), "Autorización supervisada de Dirección; no prueba instalación ni resultado"],
  ["Roku LAB: perfiles de ingeniería registrados", has("References", "A", "roku_0004_lab_ready_not_run"), "No se suma a los candidatos ni a los 18 casos de 0004"],
  ["Roku LAB: episodios físicos reportados", has("References", "A", "roku_lab_reported_episode"), "Tres corridas distintas, sin transferir aceptación a 0004"],
  ["Roku LAB: continuidad observada manualmente", has("References", "A", "roku_lab_positive_manual_continuity"), "Una ventana de 90 s, un canal; sin aprobación automatizada"],
  ["Roku LAB: corridas sin consola", has("References", "A", "roku_lab_console_unavailable"), "Disponibilidad de captura; no indica falla audiovisual"],
  ["Roku 0005: candidatos pendientes de cualificación", has("References", "A", "roku_only_0005_physical_pending"), "Candidato separado; no se transfieren los resultados de 0004 o LAB"],
  ["Roku 0005: casos del acta preliminar", `SUMIF(${range("References", "A")},"roku_only_0005_reported_total",${range("References", "B")})`, "Denominador de la campaña informada, distinto de 0004 y LAB"],
  ["Roku 0005: PASS reportados (acta preliminar)", `SUMIF(${range("References", "A")},"roku_only_0005_reported_pass",${range("References", "B")})`, "No equivale a aceptación individual"],
  ["Roku 0005: FAIL reportados (acta preliminar)", `SUMIF(${range("References", "A")},"roku_only_0005_reported_fail",${range("References", "B")})`, "Fallas informadas; causa y casos individuales sin adjudicar"],
  ["Roku 0005: NOT_RUN reportados (acta preliminar)", `SUMIF(${range("References", "A")},"roku_only_0005_reported_not_run",${range("References", "B")})`, "No se reasignan como casos de 0004"],
  ["Roku 0006: frentes incluidos", has("References", "A", "selected_in_0006_local"), "Alcance técnico; no acredita criterios físicos"],
  ["Roku 0006: campaña física NOT_RUN", has("References", "A", "roku_only_0006_physical_not_run"), "Una campaña; no se cuenta como un caso ni se hereda 0005"],
  ["Roku: identidad verificada en fuentes", has("References", "A", "roku_product_identity_source"), "Expediente de identidad; no lanzamiento"],
  ["Roku: suspensión de liberación vigente", has("References", "A", "roku_diagnostics_source_gate"), "1 = gate activo; no indica aceptación"],
  ["Roku 0006: actas físicas parciales", has("References", "A", "roku_only_0006_physical_reported"), "Informe de Dirección; sin casos completos ni transferencia de 0005"],
  ["C06: expedientes unitarios", has("References", "A", "c06_evidence_unit"), "Expedientes; no sumar a campañas"],
  ["C06: alias de componentes previstos", has("References", "A", "c06_component_rename_planned"), "Sin equivalencia ni cobertura acreditadas"],
  ["C06: segundo corte de rutas cotejadas", has("References", "A", "c06_runtime_route_rename_verified"), "15 migradas; no sumar a casos"],
  ["C06: alias de componentes cotejados", has("References", "A", "c06_component_rename_verified"), "Identidad de ruta y bytes, no prueba de comportamiento"],
  ["C06: expedientes de integración", has("References", "A", "c06_evidence_integration"), "Expedientes; no sumar a campañas"],
  ["C06: expedientes funcionales de modelo", has("References", "A", "c06_evidence_functional_model"), "No son Roku físico"],
  ["C06: actas físicas agregadas 0005", has("References", "A", "c06_evidence_physical_aggregate_0005"), "Acta agregada; no acredita casos individuales"],
  ["Roku físico: casos con criterio pendiente", has("References", "A", "roku_diagnostic_open"), "Carga HLS sin audio, audio en HLS/TS y visualización SubRip"],



];
if (model.summary.roku_naming_contract) {
  metrics.push(
    ["Roku: contrato de nombres verificado localmente", has("References", "A", "roku_naming_contract_local"), "Un expediente local; no implica cualificación física"],
    ["Roku: rutas Python aún en tests", 'SUMIF(' + range("References", "A") + ',"roku_remaining_python_paths",' + range("References", "B") + ')', "Incluye rutas en custodia; no son casos de prueba"],
  );
}
if (model.summary.roku_scenegraph_ui_local) {
  metrics.push(["Roku: incrementos de interfaz verificados localmente",
    has("References", "A", "roku_scenegraph_ui_local"), "Expediente de modelo; no suma casos físicos ni de campaña"]);
}
if (model.summary.roku_strict_tdd_local) {
  metrics.push(["Roku: comportamientos verificados con TDD",
    has("References", "A", "roku_strict_tdd_local"), "Secuencia Git RED/GREEN; no aceptación física"]);
}
if (model.summary.roku_portal_routing_local) {
  metrics.push(["Roku: casos de diseño Portal y catálogo verificados",
    has("References", "A", "roku_portal_routing_local"), "Comportamientos locales; no mide disponibilidad del proveedor"]);
}
if (model.summary.roku_catalog_playback_local) {
  metrics.push(["Roku: controles locales de catálogo y reproducción",
    has("References", "A", "roku_catalog_playback_local"), "Comportamientos TDD; no prueba física de Live/VOD"]);
}
if (model.summary.roku_search_native_local) {
  metrics.push(["Roku: controles locales de búsqueda y reproducción nativa",
    has("References", "A", "roku_search_native_local"), "TDD local; Windows y Roku físico sin ejecutar"]);
}
if (model.summary.roku_direct_play_tdd) {
  metrics.push(["Roku: comportamientos locales de DirectPlay y navegación",
    has("References", "A", "roku_direct_play_tdd"), "BrightScript TDD; independiente de la campaña física"]);
}
if (model.summary.roku_direct_play_loopback) {
  metrics.push(["Roku: transportes multimedia verificados en loopback",
    has("References", "A", "roku_direct_play_loopback"), "Fixture AVC/AAC; HTTP real y FFmpeg de laboratorio; sin Roku"]);
}
if (model.summary.roku_local_continuity_tdd) {
  metrics.push(["Roku: controles de listas, registro y transporte",
    has("References", "A", "roku_local_continuity_tdd"), "BrightScript local; sin aceptación física"]);
}
model.sheets.Dashboard.rows = metrics.map(([label, , basis]) => [label, null, basis]);

function populate(sheet, name, spec, ordinal) {
  const width = spec.headers.length;
  const size = Math.max(spec.rows.length, 1);
  const content = sheet.getRangeByIndexes(0, 0, size + first, width);
  content.format.font.name = "Calibri";
  content.format.font.size = 11;
  content.format.verticalAlignment = "center";
  sheet.showGridLines = false;
  sheet.tabColor = ["Dashboard", "Task Board", "Audit Findings", "Coverage Report"].includes(name) ? accent : cover;
  const heading = sheet.getRangeByIndexes(0, 0, 1, width);
  heading.merge();
  sheet.getCell(0, 0).values = [[`${String(ordinal).padStart(2, "0")}  /  ${name}`]];
  heading.format.fill = cover;
  heading.format.font.color = "#FFFFFF";
  heading.format.font.bold = true;
  heading.format.font.size = 19;
  heading.format.rowHeight = 36;
  const note = sheet.getRangeByIndexes(1, 0, 1, width);
  note.merge();
  sheet.getCell(1, 0).values = [[spec.note || "XpertvPortRoku  |  Vista derivada de las fuentes de Git"]];
  note.format.fill = slate;
  note.format.rowHeight = 23;
  const stamp = sheet.getRangeByIndexes(2, 0, 1, width);
  stamp.merge();
  const audit = model.summary.requirements_audit;
  const disposition = audit?.operating_ancestor_present ? "Corte operativo" : "VISTA PREVIA · No sustituye el libro vigente";
  sheet.getCell(2, 0).values = [[`${disposition} · ${audit?.source_head.slice(0, 10) ?? model.summary.documentary_cutoff} | XPR-COORD-01`]];
  stamp.format.font.color = "#344F67";
  stamp.format.rowHeight = 19;
  const header = sheet.getRangeByIndexes(first - 2, 0, 1, width);
  header.values = [spec.headers];
  header.format.fill = accent;
  header.format.font.color = "#FFFFFF";
  header.format.font.bold = true;
  header.format.wrapText = true;
  header.format.rowHeight = 31;
  const data = sheet.getRangeByIndexes(first - 1, 0, size, width);
  data.format.wrapText = true;
  data.format.rowHeight = 38;
  if (spec.rows.length) {
    data.values = spec.rows;
    if (name !== "Dashboard") {
      const table = sheet.tables.add(
        sheet.getRangeByIndexes(first - 2, 0, size + 1, width), true, `XprView${ordinal}`
      );
      table.style = "TableStyleMedium2";
      table.showFilterButton = true;
    }
  }
  spec.headers.forEach((label, col) => {
    const longest = spec.rows.reduce((n, row) => Math.max(n, String(row[col] ?? "").length), label.length);
    sheet.getRangeByIndexes(0, col, 1, 1).format.columnWidth = Math.min(57, Math.max(15, longest + 2));
  });
  sheet.freezePanes.freezeRows(first - 1);
}

const tabs = Object.entries(model.sheets);
tabs.forEach(([name]) => workbook.worksheets.add(name));
tabs.forEach(([name, spec], index) => populate(workbook.worksheets.getItem(name), name, spec, index + 1));

const dashboard = workbook.worksheets.getItem("Dashboard");
dashboard.getRangeByIndexes(first - 1, 1, metrics.length, 1).formulas =
  metrics.map(([, expression]) => [`=${expression}`]);
dashboard.getRangeByIndexes(first - 1, 1, metrics.length, 1).setNumberFormat("0");
dashboard.getRange("A5:C33").format.rowHeight = 22;
const chart_states = [
  ["En revisión", "review"], ["En refinamiento", "refinement"],
  ["En curso", "in_progress"], ["Bloqueadas", "blocked"], ["Aceptadas", "accepted"],
  ["Bloqueadas por dependencia", "blocked_dependency"],
  ["Revisión con residuales", "reviewed_residuals"],
  ["Trabajo de laboratorio", "lab_work_verified"],
  ["Cualificación documental", "documentary_qualification"],
  ["Lista", "ready"],
  ["En cualificación", "qualification"],
  ["Integrada", "integrated"],
  ["Liberada", "released"],
];
const chart_last = 5 + chart_states.length;
dashboard.getRange(`E5:G${chart_last}`).values = [
  ["Flujo de tareas", "Histórico", "Vigente"], ...chart_states.map(([label]) => [label, null, null]),
];
dashboard.getRange(`F6:G${chart_last}`).formulas = chart_states.map(([, state]) => [
  `=${has("Task Board", "F", state)}`, `=${has("Task Board", taskStateColumn, state)}`,
]);
dashboard.getRange("E5:G5").format.font.bold = true;
dashboard.getRange("E:E").format.columnWidth = 21;
const chart = dashboard.charts.add("bar", dashboard.getRange(`E5:G${chart_last}`));
chart.title = "Flujo de tareas: histórico y vigente";
chart.setPosition(`E${chart_last + 2}`, "L27");
// Resumen de gestión con cifras de la vista comparativa contra 0004.
const comparison = model.sheets["Increment Comparison"].rows.map(
  ([label, denominator, baseline, current]) => [label, baseline, current, denominator]
);
dashboard.getRangeByIndexes(27, 4, comparison.length + 1, 4).values =
  [["Comparación por incremento", "Línea base", "Vigente", "Denominador"], ...comparison];
dashboard.getRange("E28:H28").format.fill = accent;
dashboard.getRange("E28:H28").format.font.color = "#FFFFFF";
dashboard.getRange("E29:E36").format.columnWidth = 50;
dashboard.getRange("F29:H36").setNumberFormat("0");


const test_rows = model.sheets["Test Cases"].rows.length;
const tests = workbook.worksheets.getItem("Test Cases");
tests.getRange(`D${first}:D${first + test_rows - 1}`).dataValidation = {
  rule: { type: "list", values: ["PASS", "FAIL", "NOT_RUN"] },
};
for (const [result, color] of [["FAIL", "#FCE2DD"], ["NOT_RUN", "#FFF1C8"]]) {
  tests.getRange(`D${first}:D${first + test_rows - 1}`).conditionalFormats
    .addCustom(`=$D${first}="${result}"`, { fill: color });
}
const board = workbook.worksheets.getItem("Task Board");
board.getRange(`E${first}:E${first + model.sheets["Task Board"].rows.length - 1}`).dataValidation = {
  rule: { type: "list", values: ["P0", "P1", "P2"] },
};
workbook.recalculate();
const computed = dashboard.getRangeByIndexes(first - 1, 1, metrics.length, 1).values.map(([n]) => n);
const flow = model.summary.reconciled_flow;
const expected = [
  model.summary.tasks,
  ...["review", "refinement", "in_progress", "blocked", "accepted"].map(state => flow[state] ?? 0),
];
const calculated = Object.fromEntries(metrics.map(([label], i) => [label, computed[i]]));
const current = model.summary.execution_populations.current;
const historical = model.summary.test_results;
const populations = model.summary.execution_populations.campaigns;
const op = model.summary.operational;
const expected_populations = {
  "PBI con aceptación explícita": model.summary.pbi_status.accepted_pbi,
  "Criterios de PBI registrados": model.summary.pbi_status.criteria,
  "Criterios de PBI cumplidos por alcance": model.summary.pbi_status.criteria_met_bounded,
  "Criterios de PBI pendientes": model.summary.pbi_status.criteria_pending,
  "Entregables descompuestos de coordinación": model.summary.pbi_status.coordination_work,
  "Dependencias obligatorias resueltas": op.dependencies.resolved_mandatory_edges,
  "Casos del kit nativo candidato": model.summary.audit_populations.kit_cases,
  "Windows/net48 0007 PASS": model.summary.native_0007.pass,
  "Windows/net48 0007 FAIL": model.summary.native_0007.fail,
  "Casos del kit sin ejecución nativa": model.summary.audit_populations.kit_cases - model.summary.audit_populations.kit_executed,
  "D05: caso nativo aceptado": model.summary.d05_successor_adjudication.accepted_native,
  "D05: caso ACL pendiente": model.summary.d05_successor_adjudication.acl_pending,
  "Autonomía Roku: criterios físicos pendientes": model.summary.network_autonomy.criteria_native_pending,
  "Autonomía Roku: controles locales no aditivos": model.summary.network_autonomy.local_directed_pass,
  "Controles Portal permanentes, no aditivos": model.summary.portal_continuation.permanent_pass,
  "Integraciones HTTP locales verificadas": model.summary.hybrid_readiness.local_http_integrations,
  "Kits nativos preparados, no ejecutados": model.summary.hybrid_readiness.kits_not_run,
  "Dependencias históricas fuera de ruta": op.dependencies.mandatory_historical_excluded,
  "Resultados dirigidos por fase, no aditivos": model.summary.audit_populations.directed_phase_records,
  "Roku físico: casos con reproducción visible": model.summary.roku_physical_diagnostic.visual_observed,
  "Roku-only: candidatos completos entregados": model.summary.roku_only_candidate.delivered,
  "Roku-only: instalaciones confirmadas": model.summary.roku_only_candidate.physically_installed,
  "Roku-only 0001: casos con observación parcial": model.summary.roku_only_candidate.observed_partial,
  "Roku-only HLS: regresiones locales aprobadas": model.summary.roku_only_hls.local_pass,
  "Roku-only HLS: defectos reproducidos en 0002": model.summary.roku_only_hls.legacy_fail,
  "Roku-only 0003: casos con observación parcial": model.summary.roku_native_campaign.current_partial,
  "Roku: frentes de cualificación consolidada": model.summary.roku_native_campaign.groups,
  "Roku catálogo: defectos reproducidos en 0003": model.summary.roku_catalog_recovery.legacy_fail,
  "Roku catálogo: controles de recuperación local": model.summary.roku_catalog_recovery.local_pass,
  "Roku-only: casos físicos sin ejecutar": model.summary.roku_only_candidate.physical_not_run,
  "Roku-only 0004: casos FAIL": model.summary.roku_catalog_physical.failed_cases,
  "Roku-only 0004: casos parciales": model.summary.roku_catalog_physical.partial_cases,
  "Roku-only 0004: criterios bloqueados": model.summary.roku_catalog_physical.blocked_criteria,
  "Roku LAB: instalaciones autorizadas": model.summary.parallel_qualification.engineering_install_authorizations,
  "Roku LAB: perfiles de ingeniería registrados": model.summary.parallel_qualification.engineering_profiles_ready,
  "Roku LAB: episodios físicos reportados": model.summary.parallel_qualification.engineering_native_results,
  "Roku LAB: continuidad observada manualmente": model.summary.parallel_qualification.manual_continuity_windows,
  "Roku LAB: corridas sin consola": model.summary.parallel_qualification.console_unavailable_reports,
  "Roku 0005: candidatos pendientes de cualificación": model.summary.roku_consolidated_0005.physical_pending,
  "Roku 0005: casos del acta preliminar": model.summary.roku_consolidated_0005.reported_total,
  "Roku 0005: PASS reportados (acta preliminar)": model.summary.roku_consolidated_0005.reported_pass,
  "Roku 0005: FAIL reportados (acta preliminar)": model.summary.roku_consolidated_0005.reported_fail,
  "Roku 0005: NOT_RUN reportados (acta preliminar)": model.summary.roku_consolidated_0005.reported_not_run,
  "Roku 0006: frentes incluidos": model.summary.roku_consolidated_0006.fronts_in_candidate,
  "Roku 0006: campaña física NOT_RUN": model.summary.roku_consolidated_0006.physical_campaigns_not_run,
  "Roku: identidad verificada en fuentes": model.summary.roku_identity_source_records,
  "Roku: suspensión de liberación vigente": model.summary.roku_diagnostics_source_gates,
  "Roku 0006: actas físicas parciales": model.summary.roku_consolidated_0006.physical_partial_reports,
  "C06: expedientes unitarios": model.summary.c06_evidence_classification.unit,
  "C06: alias de componentes previstos": model.summary.c06_component_aliases.planned,
  "C06: segundo corte de rutas cotejadas": 15,
  "C06: alias de componentes cotejados": model.summary.c06_component_aliases.verified,
  "C06: expedientes de integración": model.summary.c06_evidence_classification.integration,
  "C06: expedientes funcionales de modelo": model.summary.c06_evidence_classification.functional_model,
  "C06: actas físicas agregadas 0005": model.summary.c06_evidence_classification.physical_aggregate_0005,
  "Roku físico: casos con criterio pendiente": model.summary.roku_physical_diagnostic.cases_open,

  "Tareas iniciadas con evidencia histórica": model.summary.completion_control.historically_started ?? 0,
  "Tareas con terminación verificada": model.summary.completion_control.verified_deliverable_scope ?? 0,
  "Tareas terminadas y aceptadas por alcance": op.states.accepted ?? 0,
  "Aceptaciones documentales vigentes": model.summary.completion_control.accepted_documentary_deliverable ?? 0,
  "Aceptaciones técnicas de modelo": model.summary.completion_control.accepted_isolated_lab ?? 0,
  "Tareas reabiertas por decisión": model.summary.completion_control.reopened ?? 0,
  "Tareas con impedimento comprobado": model.summary.completion_control.verified_impediment ?? 0,
  "Obligaciones directas completadas": model.summary.completion_control.accepted_direct_obligations,
  "Tareas en revisión vigente": op.states.review ?? 0,
  "Revisión con residuales": op.states.reviewed_residuals ?? 0,
  "Tareas con trabajo de laboratorio": op.states.lab_work_verified ?? 0,
  "Cualificación documental": op.states.documentary_qualification ?? 0,
  "Transiciones vigentes": op.transitions,
  "Casos vigentes sin disposición": op.links.undisposed_after.current ?? 0,
  "Pruebas sin disposición de trazabilidad": Object.values(op.links.undisposed_after).reduce((a, b) => a + b, 0),
  "Casos sin requisito individual": op.links.without_individual_requirement,
  "Dependencias obligatorias sin cumplimiento": op.dependencies.mandatory_operational_open,
  "Vigentes con verificación individual": op.links.current_role_counts.individual_requirement_verification ?? 0,

  "Roku vigente PASS": current["Roku local vigente"].PASS ?? 0,
  "Roku vigente FAIL": current["Roku local vigente"].FAIL ?? 0,
  "Desktop vigente PASS": current["Desktop portable vigente"].PASS ?? 0,
  "Desktop vigente FAIL": current["Desktop portable vigente"].FAIL ?? 0,
  "Roku histórico PASS": historical["Roku local"].PASS,
  "Desktop histórico PASS": historical["Desktop portable"].PASS,
  "Desktop histórico FAIL": historical["Desktop portable"].FAIL,
  "Windows/net48 histórico NOT_RUN": historical["Windows/net48"].NOT_RUN ?? 0,
  "Windows/net48 históricos compilados": model.summary.historical_net48_compilation.compiled,
  "Replay cruzado no aditivo": Object.values(populations)
    .filter(entry => entry.selection === "overlap_not_additive")
    .reduce((total, entry) => total + entry.assertions, 0),
};
const chart_values = dashboard.getRange(`F6:G${chart_last}`).values;
if (chart_values.some(([past, present], i) => {
  const state = chart_states[i][1];
  return past !== (op.historical[state] ?? 0) || present !== (op.states[state] ?? 0);
}) || chart_values.reduce(([past, present], [left, right]) => [past + left, present + right], [0, 0])
  .some(total => total !== model.summary.tasks)) {
  throw new Error(`Dashboard chart populations do not reconcile: ${JSON.stringify(chart_values)}`);
}
if (model.summary.roku_naming_contract) {
  expected_populations["Roku: contrato de nombres verificado localmente"] = 1;
  expected_populations["Roku: rutas Python aún en tests"] = model.summary.roku_legacy_python_paths;
}
if (model.summary.roku_scenegraph_ui_local) {
  expected_populations["Roku: incrementos de interfaz verificados localmente"] = model.summary.roku_scenegraph_ui_local;
}
if (model.summary.roku_strict_tdd_local) {
  expected_populations["Roku: comportamientos verificados con TDD"] = model.summary.roku_strict_tdd_local;
}
if (model.summary.roku_portal_routing_local) {
  expected_populations["Roku: casos de diseño Portal y catálogo verificados"] = model.summary.roku_portal_routing_local;
}
if (model.summary.roku_catalog_playback_local) {
  expected_populations["Roku: controles locales de catálogo y reproducción"] = model.summary.roku_catalog_playback_local;
}
if (model.summary.roku_search_native_local) {
  expected_populations["Roku: controles locales de búsqueda y reproducción nativa"] = model.summary.roku_search_native_local;
}
if (model.summary.roku_direct_play_tdd) {
  expected_populations["Roku: comportamientos locales de DirectPlay y navegación"] = model.summary.roku_direct_play_tdd;
}
if (model.summary.roku_direct_play_loopback) {
  expected_populations["Roku: transportes multimedia verificados en loopback"] = model.summary.roku_direct_play_loopback;
}
if (model.summary.roku_local_continuity_tdd) {
  expected_populations["Roku: controles de listas, registro y transporte"] = model.summary.roku_local_continuity_tdd;
}
if (model.summary.modular_backlog) {
  expected_populations["Trabajo modular en cola"] = model.summary.modular_backlog.queued;
  expected_populations["Trabajo modular en curso"] = model.summary.modular_backlog.in_progress;
}
if (model.summary.remaining_work) {
  expected_populations["Histórico sin aceptación"] = model.summary.remaining_work.historical_open;
  expected_populations["Incrementos modulares registrados"] = model.summary.remaining_work.modular_increments;
  expected_populations["Obligaciones en cualificación"] = model.summary.remaining_work.qualification_scopes;
}
if (model.summary.modular_completion) {
  expected_populations["Criterios con cierre local"] = model.summary.modular_completion.completed_local;
  expected_populations["Criterios pendientes de cualificación"] = model.summary.modular_completion.awaiting_qualification;
  expected_populations["Incrementos con evidencia parcial y residual"] = model.summary.modular_backlog.in_progress;
}
if (model.summary.product_value_review) {
  const decisions = model.summary.product_value_review.by_disposition;
  expected_populations["Histórico revisado: trabajo para este sprint"] = decisions.sprint;
  expected_populations["Histórico revisado: trabajo para el backlog futuro"] = decisions.future;
  expected_populations["Histórico revisado: sin ejecución duplicada"] = decisions.superseded + decisions.obsolete;
}
if (model.summary.own_sprint) {
  expected_populations["Sprint de distribuibles: criterios"] = model.summary.own_sprint.total;
  expected_populations["Sprint de distribuibles: verificados localmente"] = model.summary.own_sprint.verified_local;
  expected_populations["Sprint de distribuibles: bloqueados"] = model.summary.own_sprint.blocked;
}
if (computed.some(n => typeof n !== "number") || expected.some((n, i) => n !== computed[i]) ||
    Object.entries(expected_populations).some(([label, n]) => calculated[label] !== n)) {
  throw new Error(`Dashboard does not reconcile: ${JSON.stringify(computed)}`);
}

if (process.env.XPR_MANAGEMENT_PREVIEW) {
  const preview = await workbook.render({ sheetName: "Dashboard", range: "A1:L27", scale: 1, format: "png" });
  const { writeFile } = await import("node:fs/promises");
  await writeFile(process.env.XPR_MANAGEMENT_PREVIEW, new Uint8Array(await preview.arrayBuffer()));
}
const output = await SpreadsheetFile.exportXlsx(workbook);
const build_path = await mkdtemp(join(dirname(workbook_path), ".xpr-workbook-"));
try {
  const emitted = join(build_path, "project-management.xlsx");
  await output.save(emitted);
  execFileSync(process.env.CODEX_PRIMARY_RUNTIME_PYTHON ?? "python3", [
    fileURLToPath(new URL("./project_management_chart_cache.py", import.meta.url)), emitted,
  ]);
  await rename(emitted, workbook_path);
} finally {
  await rm(build_path, { recursive: true, force: true });
}
