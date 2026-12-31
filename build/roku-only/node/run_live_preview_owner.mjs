import {addLivePreviewOwnerFixture} from "./live_preview_owner_fixture.mjs";
/** Ejecuta presentación, selección y favoritos reales con nodos sintéticos. */
import {restrictionShape} from "./vod_restriction_fixture.mjs";
import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";
const [source, brs, mode] = process.argv.slice(2);
assert.ok(source && brs);
const read = name => readFileSync(join(source, name), "utf8");
const home = read("components/HomeScreen/HomeScreen.brs");
function routine(name, optional = false, text = home) {
  const match = text.match(new RegExp("^(sub|function) " + name +
    "\\([^\\n]*\\)[\\s\\S]*?^end \\1", "m"));
  if (!optional) assert.ok(match, name);
  return match?.[0] ?? "";
}
const code = ["PlayLiveItem", "RenderGrid", "Select_", "HandleRemoteKey", "IsHomeShelf", "MoveBack", "Move", "ToggleFav", "ToggleFavItem",
  "PreviewBtnCount", "ItemCode", "IsLiveSection", "IsVodSection", "IsLocked", "GetCatId", "HasValidCatalogIdentity"].map(name => routine(name));
code.push('function CurrentWatchScope() as Dynamic\nif m.fixtureNoWatchScope = true then return invalid\nif m.testScope <> invalid then return m.testScope\nreturn "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"\nend function');
code.push(routine("IsWatchScope",false,read("source/WatchPersistence/WatchPersistenceContext.brs")));
code.push('function CurrentPortalCatalogContext() as Dynamic\nif m.fixturePortalUnavailable = true then return invalid\nif m.fixturePortalContext <> invalid then return m.fixturePortalContext\nreturn "provider-fixture"\nend function');
if(home.includes("ProjectLiveFavoriteDescriptor(")) code.push(read("components/HomeScreen/LiveFavorites.brs"),restrictionShape(read("source/ProtocolAndParentalControls.brs"),home),routine("WatchContextId",false,read("source/WatchPersistence/WatchPersistenceContext.brs")),routine("VodCacheArtwork",false,read("components/HomeScreen/VodMetadataCache.brs")));
const viewModule = "components/HomeScreen/LiveBrowserPresentation.brs";
const xml = read("components/HomeScreen/HomeScreen.xml");
const registered = xml.includes(`uri="pkg:/${viewModule}"`);
if (mode === "module-boundary") {
  assert.ok(registered, "HomeScreen must register the Live presentation module");
  assert.equal(routine("RenderLiveBrowser", true), "", "HomeScreen must not own the renderer");
  assert.doesNotMatch(read(viewModule), /\bm\.|\b(CanExpandLivePreview|CanFavoriteLivePreview|PlayLiveItem|PinDispatch)\(/);
}
code.push(routine("MakeLiveBrowser"));
if (registered) code.push(routine("RenderLiveBrowser", false, read(viewModule)));
const viewport = read("source/CatalogViewport.brs");
code.push(viewport.match(/^function CatalogGridBackRegion\([^\n]*\)[\s\S]*?^end function/m)[0]);
if(xml.includes("LiveCategorySearch.brs")) {
  code.push(read("components/HomeScreen/LiveCategorySearch.brs").replace('CreateObject("roSGNode","KeyboardDialog")','MakeLiveSearchKeyboard()'));
  code.push(viewport.match(/^function CatalogViewportOffset\([^\n]*\)[\s\S]*?^end function/m)[0]);
}

const theme = read("source/VisualTheme.brs");
for (const name of ["HasActiveLivePreview", "LivePreviewRow", "CanExpandLivePreview", "CanFavoriteLivePreview", "IsLivePreviewCategoryProtected", "KeepLivePreviewDuringLoad", "CanRetainLivePreview", "HasRetainedLiveCategoryStatus"]) code.push(routine(name, true));
code.push(...theme.split("\n").filter(line => /^function (THEME_|POSTER_TILE_H|CH_TILE_H)/.test(line)));
code.push(theme.match(/^function Tern\([^\n]*\)[\s\S]*?^end function/m)[0]);
code.push(...["LivePreviewOwnerFixture.brs", "check_value.brs"].map(name =>
  readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8")));
code.push(`function IncludeLiveDesignFocus() as Boolean\nreturn ${mode?.startsWith("design-focus-") ?? false}\nend function`);
code.push(`function IncludeLiveNavigationOwner() as Boolean
return ${mode?.startsWith("navigation-owner-") ?? false}
end function`);
code.push(`function IncludeLiveDialogOwnership() as Boolean\nreturn ${mode?.startsWith("dialog-owner-") ?? false}\nend function`);
const work = mkdtempSync(join(tmpdir(), "xpr-live-preview-owner-"));
try {
  const program = join(work, "Probe.brs");
  writeFileSync(program, code.join("\n"));addLivePreviewOwnerFixture(program);
  const result = spawnSync(resolve(brs), ["-r", work, program], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  if (mode === "design-focus-red") {
    const rows = [...result.stdout.matchAll(/^(PASS|FAIL) (\{.*\})/gm)];
    assert.equal(rows.length,48);
    assert.deepEqual(rows.filter(row=>row[1]==="FAIL").map(row=>JSON.parse(row[2]).label),[
      "Primary action has a single rectangular control focus",
      "Focused channel row owns one rectangular control focus",
      "Focused favorite uses the same rectangular focus component",
      "Search control uses a rectangular focus component",
    ]);
    assert.match(result.stdout,/^FAILURES= 4\s*$/m);
  } else if (mode === "dialog-owner-red") {
    const rows = [...result.stdout.matchAll(/^(PASS|FAIL) (\{.*\})/gm)];
    assert.equal(rows.length,43);
    assert.deepEqual(rows.filter(row=>row[1]==="FAIL").map(row=>JSON.parse(row[2]).label),[
      "Nonterminal keyboard notification cannot retire the active owner",
      "Replaced keyboard cannot steal focus or commit stale filter",
    ]);
    assert.match(result.stdout,/^FAILURES= 2\s*$/m);
    process.exitCode = 0;
  } else {
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]), Array(mode === "design-focus-green" ? 48 : mode === "dialog-owner-green" ? 49 : mode === "navigation-owner-green" ? 44 : 41).fill("PASS"));
  assert.match(result.stdout, /^FAILURES= 0\s*$/m);
  }
} finally {
  rmSync(work, {recursive:true, force:true});
}
