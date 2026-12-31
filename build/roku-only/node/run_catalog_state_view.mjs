import {addLivePreviewOwnerFixture} from "./live_preview_owner_fixture.mjs";
import {catalogRowContextSupport} from "./catalog_row_context_fixture.mjs";
/** Reproduce los estados de catálogo sobre nodos sintéticos, sin dispositivo. */
import {restrictionShape} from "./vod_restriction_fixture.mjs";
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs] = process.argv.slice(2);
assert.ok(source && brs, "Usage: run_catalog_state_view.mjs <source> <brs>");
const read = path => readFileSync(join(source, path), "utf8");
const home = read("components/HomeScreen/HomeScreen.brs");
const theme = read("source/VisualTheme.brs")
  .replace(/^function ThemeFont\([^\n]*\)[\s\S]*?^end function\s*/m, "");
const currentModule = "components/CatalogStateView/CatalogStateView";
const historicalModule = "components/HomeScreen/CatalogStateView/CatalogStateView";
const modulePath = existsSync(join(source, currentModule + ".xml")) ? currentModule : historicalModule;
const xmlPath = modulePath + ".xml";
const viewport = modulePath === currentModule;
const available = existsSync(join(source, xmlPath));
if (available) {
  const xml = read(xmlPath);
  assert.match(xml, /<component name="CatalogStateView" extends="Group">/);
  assert.match(xml, /<function name="PresentCatalogState"\s*\/>/);
  assert.ok(xml.includes("pkg:/" + modulePath + ".brs"));
  assert.match(xml, /pkg:\/source\/VisualTheme\.brs/);
}
const names = ["RenderGrid", "ClearGridArea", "IsLiveSection", "IsVodSection", "IsViewingFavorites"];
if (available) names.push("HandleRemoteKey", "IsHomeShelf", "CycleVodFilter", "ApplyVodFilter", "IsVodFilterContext", "ItemCode");
else names.push("MakeStatusLabel", "MakeErrorState", "MakeEmptyState");
// Los consumidores extraídos comparten la recuperación real de búsqueda.
const searchCodecRecovery=home.includes("function CanRecoverFilteredSearch(");
if (searchCodecRecovery) names.push("CanRecoverFilteredSearch", "RecoverFilteredSearch");
const routines = names.map(name => {
  const match = home.match(new RegExp(
    "^(sub|function) " + name + "\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1", "m"));
  assert.ok(match, name);
  return match[0];
});
// Home ahora consulta la navegación de búsqueda incluso antes de una consulta.
// Extraer su implementación, no sustituirla por un resultado constante.
if (available && /if m\.NAV\[m\.navIdx\]\.id = "search"\s*\n\s*if HandleSearchTypeKey\(key\)/.test(home)) {
  const search = read("components/HomeScreen/SearchCatalog.brs");
  for (const symbol of ["HandleSearchTypeKey", "SearchViewContextChanged", "SearchTypeFilterValue", "SearchTypeFilterIndex"]) {
    const match = search.match(new RegExp("^(sub|function) " + symbol +
      "\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1", "m"));
    assert.ok(match, symbol);
    routines.push(match[0]);
  }
}
// Bind the actual favorite-admission policy used by the options key. No
// favorite is synthesized: this fixture's anonymous title stays filter-only.
const favoritePath = "components/HomeScreen/VodFavorites.brs";
if (available && existsSync(join(source, favoritePath))) {
  routines.push(restrictionShape(read("source/ProtocolAndParentalControls.brs"),home));
  const sources = [
    [home, ["IsSeries", "IsLocked", "IsAvailableVodSeasonRow"]],
    [read(favoritePath), ["VodFavoriteKey", "VodFavoriteKind", "VodFavoriteLabel"]],
    [read("components/HomeScreen/LiveFavorites.brs"), ["LiveFavoriteRestrictionAllowed"]],
    [read("source/WatchPersistence/WatchPersistenceContext.brs"), ["IsWatchScope"]],
    [read("components/HomeScreen/HistoryDescriptor.brs"), ["HistoryDescriptorText"]],
    [read("components/HomeScreen/HomeContinueWatching.brs"), ["HomeHistoryVodContentId"]],
    [(read("components/VideoPlayer/vod/VodWatchProgress.brs")+"\n"+read("source/WatchPersistence/WatchProgressStore.brs")), ["IsWatchProgressId"]]
  ];
  for (const [body, symbols] of sources) for (const symbol of symbols) {
    const match = body.match(new RegExp("^(sub|function) " + symbol + "\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1", "m"));
    assert.ok(match, symbol);
    routines.push(match[0]);
  }
}
const presentation = available ? read(modulePath + ".brs") :
  "sub PresentCatalogState(model as Object)\nend sub";
const fixtures = ["CatalogStateViewFixture.brs", "check_value.brs"].map(name =>
  readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"));
const work = mkdtempSync(join(tmpdir(), "xpr-catalog-state-view-"));
try {
  const program = join(work, "Probe.brs");
  if (home.includes("ResolveCatalogSelection(")) routines.push(readFileSync(join(source, "source/CatalogSelection.brs"), "utf8"));
  routines.push(...catalogRowContextSupport(source,routines));
  writeFileSync(program, [...routines, theme, presentation, `function IncludeFilterEntry() as Boolean\nreturn ${available}\nend function`, `function IncludeViewportEntry() as Boolean\nreturn ${viewport}\nend function`, `function IncludeSearchCodecRecovery() as Boolean\nreturn ${searchCodecRecovery}\nend function`, ...fixtures].join("\n"));addLivePreviewOwnerFixture(program);
  const result = runDirectedBrs(brs, ["-r", work, program], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]), Array(available ? (viewport ? 30 : 19)+(searchCodecRecovery ? 1 : 0) : 9).fill("PASS"));
  assert.match(result.stdout, /^FAILURES= 0\s*$/m);
} finally {
  rmSync(work, {recursive:true, force:true});
}
