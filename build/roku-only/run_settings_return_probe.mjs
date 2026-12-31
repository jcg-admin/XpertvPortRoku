import {searchCatalogContextFunctions} from "./node/live_catalog_context_fixture.mjs";
import {sceneMember, sceneSourceRoot} from "./node/scene_source_locator.mjs";
import {liveCatalogCacheFunctions} from "./node/live_catalog_cache_fixture.mjs";
/** Ejecuta callbacks productivos con eventos y foco simulados, sin Roku. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";
const [brs, source, sceneSource, phase = "green"] = process.argv.slice(2);
assert.ok(["green", "red", "search-settings-red", "live-settings-red", "hosted-settings"].includes(phase));
let app = readFileSync(source, "utf8");
if (!/^sub RetireSearchTask\(/mi.test(app)) {
  app += "\n" + readFileSync(join(dirname(source), "SearchCatalog.brs"), "utf8");
}
const code = ["EnterContent", "RetireSearchTask", "RetireCatalogItemTask"].map((name) => {
  const match = app.match(new RegExp("^sub " + name + "\\([^\\n]*\\)[\\s\\S]*?^end sub", "im"));
  assert.ok(match, name);
  return match[0];
});
if (app.includes("sub SuspendCatalogForSettings(")) {
  for (const name of ["SuspendCatalogForSettings", "IsVodSection", "SetGridError"]) {
    const match = app.match(new RegExp("^(sub|function) " + name + "\\([^\\n]*\\)[\\s\\S]*?^end \\1", "im"));
    assert.ok(match, name);
    code.push(match[0]);
  }
}
if (phase !== "red") {
  for (const name of ["Select_", "RunSearch", "OnSearchResp", "TakeOwnedSearchTask", "OnItemsResp", ...(app.includes("sub LoadSearchPage(") ? ["LoadSearchPage", "FinishSearchPageFailure"] : [])]) {
    const match = app.match(new RegExp("^(sub|function) " + name + "\\([^\\n]*\\)[\\s\\S]*?^end \\1", "im"));
    assert.ok(match, name);
    code.push(match[0]);
  }
}
// El arnés conserva el transporte Live histórico, pero usa las fronteras
// productivas de CatalogScreen para los casos VOD cuando están disponibles.
const usesCatalogPageOwner = app.includes("sub RetireVodPageOwner(");
code.push(`function UsesCatalogPageOwner() as Boolean\nreturn ${usesCatalogPageOwner}\nend function`);
if (usesCatalogPageOwner) {
  const adapter = readFileSync(join(dirname(source), "VodPageRequestOwnerAdapter.brs"), "utf8");
  for (const name of ["CurrentVodPageIdentity", "VodPageIdentityMatches", "TakeVodPageOwner",
                     "RetireVodPageOwner", "CurrentVodPageCacheKey", "IsHomeShelf", "FinishVodPageFailure",
                     "CurrentVodPageTicket", "ReleaseVodPageRequestOwner"]) {
    const body = ["CurrentVodPageTicket", "ReleaseVodPageRequestOwner"].includes(name) ? adapter : app;
    const match = body.match(new RegExp("^(sub|function) " + name + "\\([^\\n]*\\)[\\s\\S]*?^end \\1", "im"));
    assert.ok(match, name);
    code.push(match[0]);
  }
}
const cachePolicy = app.match(/^function StoreCatalogCacheEntry\([^\r\n]*\)[\s\S]*?^end function/m);
if (cachePolicy) code.push(cachePolicy[0]);
const settingsSignal = app.match(/^(sub RequestHomeSettings|function ResolveHomeSettingsOwner|function ResolveHomeSignalOwner)\([^\n]*\)[\s\S]*?^end (sub|function)/m);
if (settingsSignal) code.push(settingsSignal[0]);
code.push(`function IncludeHostedSettings() as Boolean\nreturn ${phase === "hosted-settings"}\nend function`);
const scene = readFileSync(sceneSource, "utf8");
const close = scene.match(/^sub OnSettingsAction\([^\n]*\)[\s\S]*?^end sub/im);
assert.ok(close);
code.push(close[0]);
if (close[0].includes("ReturnFromOverlay(")) {
  code.push(readFileSync(sceneMember(sceneSourceRoot(sceneSource),"SceneOverlayNavigation.brs"), "utf8"));
}
const base = new URL("../../tests/roku/", import.meta.url);
const work = mkdtempSync(join(tmpdir(), "xpr-settings-return-"));
try {
  writeFileSync(join(work, "manifest"), "title=Settings return probe\nmajor_version=1\n");
  const script = join(work, "probe.brs");
  const fixtureBlocks = [...code, ...["SettingsReturnFixture.brs", "check_value.brs"].map(
    (name) => {
      const fixture = readFileSync(new URL(name, base), "utf8");
      if (phase === "red") return fixture.replace("    CheckInterruptedSearch()", "").replace("    CheckInterruptedLiveList()", "");
      return phase === "search-settings-red" ? fixture.replace("    CheckInterruptedLiveList()", "") : fixture;
    })];
  const sourceRoot = join(dirname(source),"../..");
  const cacheBlocks = [...fixtureBlocks, ...liveCatalogCacheFunctions(sourceRoot,fixtureBlocks)];
  writeFileSync(script,[...cacheBlocks,...searchCatalogContextFunctions(sourceRoot,cacheBlocks)].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", work, script], {encoding:"utf8", timeout:15000});
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  const observed = [...result.stdout.matchAll(/^(PASS|FAIL) /gm)].map((row) => row[1]);
  console.log(result.stdout.trim());
  assert.equal(observed.length, phase === "red" ? 10 : phase === "search-settings-red" ? 16 : phase === "hosted-settings" ? (usesCatalogPageOwner ? 35 : 32) : 22);
  const count = observed.filter((row) => row === "FAIL").length;
  assert.equal(count, phase === "red" ? 4 : phase === "search-settings-red" || phase === "live-settings-red" ? 2 : 0);
  console.log(`SUMMARY ${phase} ${observed.length - count} PASS ${count} FAIL`);
} finally {
  rmSync(work, {recursive:true,force:true});
}
