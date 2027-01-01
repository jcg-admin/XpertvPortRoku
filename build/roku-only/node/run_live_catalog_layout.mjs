/** Verifica decisiones de presentación de Vivo sin simular un dispositivo. */
import assert from "node:assert/strict";
import {existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source, brs, phase="green"] = process.argv.slice(2);
assert.ok(source && brs, "Usage: run_live_catalog_layout.mjs SOURCE BRS");
const read = path => readFileSync(join(source, path), "utf8");
const home = read("components/HomeScreen/HomeScreen.brs");
const favoriteCheck = phase !== "partial-red";
const favoriteIcons = phase === "green";
const symbols = ["RenderHeader", "ClearGridArea", "IsLiveSection", "IsVodSection"];
if (favoriteCheck) symbols.push("IsVodFavoriteShelf", "RenderCategories", "CategoryDisplayName");
if (favoriteIcons) symbols.push("ItemCode","RenderFullLivePanel","IsChannelFav","IsFavCat","GetCatId","IsCatAdult");
const routines = symbols.map(name => {
  const match = home.match(new RegExp(
    "^(sub|function) " + name + "\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1", "m"));
  assert.ok(match, name);
  return match[0];
});
const theme = read("source/VisualTheme.brs")
  .replace(/^function ThemeFont\([^\n]*\)[\s\S]*?^end function\s*/m, "");
const currentView = "components/CatalogStateView/CatalogStateView.brs";
const names = ["components/HomeScreen/LiveBrowserPresentation.brs",
  existsSync(join(source, currentView)) ? currentView :
    "components/HomeScreen/CatalogStateView/CatalogStateView.brs"];
const fixture = path => readFileSync(new URL("../../../tests/roku/" + path, import.meta.url), "utf8");
const work = mkdtempSync(join(tmpdir(), "xpr-live-catalog-layout-"));
try {
  const program = join(work, "Probe.brs");
  writeFileSync(program, [...routines, theme, ...(favoriteCheck ? [read("source/CategoryRailLayout.brs")] : []), ...names.map(read), `function IncludeFavoriteTabBands() as Boolean\nreturn ${favoriteCheck}\nend function`, `function IncludeFavoriteIconStates() as Boolean\nreturn ${favoriteIcons}\nend function`, fixture("LiveCatalogLayoutFixture.brs"),
    fixture("check_value.brs")].join("\n"));
  const result = runDirectedBrs(brs, ["-r", work, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]), phase==="partial-red"?[...Array(3).fill("PASS"),"FAIL","FAIL","PASS","PASS",...Array(6).fill("PASS")]:phase==="favorite-overlap-red"?[...Array(13).fill("PASS"),"FAIL","FAIL","FAIL","PASS","FAIL","PASS","PASS","PASS","PASS"]:phase==="favorite-advisory-red"?[...Array(15).fill("PASS"),"FAIL",...Array(6).fill("PASS")]:Array(favoriteIcons?27:22).fill("PASS"));
  assert.match(result.stdout, phase==="favorite-overlap-red"?/^FAILURES= 4\s*$/m:phase==="favorite-advisory-red"?/^FAILURES= 1\s*$/m:phase==="partial-red"?/^FAILURES= 2\s*$/m:/^FAILURES= 0\s*$/m);
} finally {
  rmSync(work, {recursive: true, force: true});
}
