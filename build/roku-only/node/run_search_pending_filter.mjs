import {searchCatalogContextFunctions} from "./live_catalog_context_fixture.mjs";
/** Ejecuta la búsqueda y su filtro con tareas sintéticas, sin red. */
import {restrictionShape} from "./vod_restriction_fixture.mjs";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "error-green", "kind-focus-green", "demand-green"].includes(phase));
function routines(component, names) {
  const text = readFileSync(join(source, "components/HomeScreen", component + ".brs"), "utf8");
  return names.map(name => {
    const rows = [...text.matchAll(new RegExp(
      "^(function|sub) " + name + "\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1\\b", "gm"))];
    assert.equal(rows.length, 1, name);
    return rows[0][0];
  });
}
const searchSource = readFileSync(join(source, "components/HomeScreen/SearchCatalog.brs"), "utf8");
const optional = ["ResolveSearchPageAdmission", "LoadSearchPage", "FinishSearchPageFailure", "MergeSearchPageRows",
  "SearchRowKey", "RequestMoreSearchResults", "SearchPageNotice"]
  .filter(name => searchSource.includes(name + "("));
const blocks = [
  restrictionShape(readFileSync(join(source,"source/ProtocolAndParentalControls.brs"),"utf8"),readFileSync(join(source,"components/HomeScreen/HomeScreen.brs"),"utf8")),
  ...routines("SearchCatalog", ["RunSearch", "RetireSearchTask", "OnSearchResp",
    "TakeOwnedSearchTask", "AppendSearchRows", "OnSearchErr", ...optional]),
  ...routines("HomeScreen", ["CycleVodFilter", "ApplyVodFilter", "EnsureRowVisible",
    "MaybeLoadMoreVod", "IsVodSection", "SetGridError", "Move", "IsLiveSection"]),
  ...routines("HomeScreen", ["IsHomeShelf"]),
];
const temp = mkdtempSync(join(tmpdir(), "xpr-search-filter-"));
try {
  const fixtures = ["SearchPendingFilterFixture.brs", "check_value.brs"].map(name =>
    readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"));
  if (blocks.some(block => block.includes("HasPlayableEpisodeId(row.contentId)"))) {
    blocks.push(...routines("HomeScreen",["HasPlayableEpisodeId"]));
    const helper = readFileSync(join(source,"source/WatchPersistence/WatchPersistenceContext.brs"),"utf8").match(/^function WatchContextId\([^\n]*\)[\s\S]*?^end function/m);
    assert.ok(helper);
    blocks.push(helper[0]);
  }
  if (blocks.some(block => block.includes("MergeVodPageRows("))) {
    blocks.push(readFileSync(join(source, "source/VodCatalogPageData.brs"), "utf8"));
  }
  if (phase !== "error-green") fixtures[0] = fixtures[0].replace("    CheckFilterKeepsSearchError()\n", "");
  if (phase !== "kind-focus-green") fixtures[0] = fixtures[0].replace("    CheckFilterKeepsResultKind()\n", "");
  if (!optional.includes("RequestMoreSearchResults")) {
    blocks.push("function RequestMoreSearchResults() as Boolean\nreturn false\nend function");
  }
  blocks.push(readFileSync(join(source, "source/CatalogViewport.brs"), "utf8")
    .match(/^function NextCatalogGridIndex\([^\n]*\)[\s\S]*?^end function/m)[0]);
  if (phase !== "demand-green") fixtures[0] = fixtures[0].replace("    CheckDemandSearchPaging()\n", "");
  const program = join(temp, "Probe.brs");
  if (blocks.join("\n").includes("ResolveCatalogSelection(")) blocks.push(readFileSync(join(source, "source/CatalogSelection.brs"), "utf8"));
  writeFileSync(program, [...blocks, ...fixtures, ...searchCatalogContextFunctions(source,[...blocks,...fixtures])].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", temp, program], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) /gm)].map(row => row[1]);
  assert.deepEqual(outcomes, phase === "red" ?
    ["FAIL", "FAIL", "PASS", "PASS", "PASS", "PASS"] : Array(phase === "error-green" ? 8 : phase === "kind-focus-green" ? 7 : phase === "demand-green" ? 15 : 6).fill("PASS"));
  assert.match(result.stdout, phase === "red" ? /FAILURES= 2\s*$/ : /FAILURES= 0\s*$/);
  console.log(`SUMMARY ${phase} ${outcomes.filter(row => row === "PASS").length} PASS ${phase === "red" ? 2 : 0} FAIL`);
} finally {
  rmSync(temp, {recursive:true,force:true});
}
