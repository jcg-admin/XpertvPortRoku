import {addLivePreviewOwnerFixture} from "./live_preview_owner_fixture.mjs";
import {rokuHarnessURL} from "./roku_harness_source.mjs";
/** Ejecuta la composición real de categorías con nodos SceneGraph sintéticos. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";
const [first, second, third] = process.argv.slice(2);
const [source, interpreter, phase] = third ? [first, second, third] : [null, first, second];
assert.ok(interpreter);
assert.ok(["before", "after", "intent-red", "trailing-red", "embedded-preview"].includes(phase));
const root = new URL("../../../", import.meta.url);
const read = (path) => readFileSync(source && path.startsWith("roku:/") ? join(source, path.slice(6)) : rokuHarnessURL(path, root), "utf8");
const home = "roku:/components/HomeScreen/HomeScreen";
const theme = "roku:/source/VisualTheme.brs";
const program = [];
function append(path, names) {
  for (const name of names) {
    const routine = read(path).match(new RegExp("^(sub|function) " + name
      + "\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1", "m"));
    assert.ok(routine, name);
    program.push(routine[0]);
  }
}
append(home + ".brs", ["Move", "IsLiveSection", "IsVodSection"]);
if (read(home + ".brs").includes("function IsHomeShelf(")) append(home + ".brs", ["IsHomeShelf"]);
const checkTrailing = ["after", "trailing-red"].includes(phase);
const checkEmbedded = phase === "embedded-preview";
const compactRail = read(home + ".brs").includes("m.railToggleFocused");
if (checkEmbedded) {
  append(home + ".brs", ["HandleRemoteKey", "Select_", "PreviewBtnCount"]);
  if (read(home + ".xml").includes("LiveCategorySearch.brs")) {
    program.push(read("roku:/components/HomeScreen/LiveCategorySearch.brs"));
    append(home + ".brs", ["GetCatId"]);
    append("roku:/source/ChannelUtilities.brs", ["SafeStr"]);
    append("roku:/source/WatchPersistence/WatchPersistenceContext.brs", ["IsWatchScope"]);
    program.push('function CurrentPortalCatalogContext() as Dynamic\nreturn "provider-fixture"\nend function');
    append("roku:/source/CatalogViewport.brs", ["CatalogViewportOffset"]);
  }
}
program.push(`function CheckCompactRail() as Boolean\nreturn ${compactRail}\nend function`);
program.push(`function CheckEmbeddedPreview() as Boolean\nreturn ${checkEmbedded}\nend function`);
program.push(`function CheckTrailingPage() as Boolean\nreturn ${checkTrailing}\nend function`);
if (phase === "before") program.push("sub MaybeLoadMoreVod()\nend sub");
else append(home + ".brs", ["MaybeLoadMoreVod"]);
const constants = read(theme).split("\n").filter((line) => /^function (GRID_COLS|VISIBLE_ROWS)\(/.test(line));
assert.equal(constants.length, 2);
program.push(...constants);
program.push(`function CheckRailIntent() as Boolean\nreturn ${phase !== "before"}\nend function`);
if (phase !== "before") {
  append(home + ".brs", ["MaybeEnterPending"]);
  assert.match(read(home + ".xml"), /uri="pkg:\/source\/CatalogViewport\.brs"/);
  append("roku:/source/CatalogViewport.brs", ["NextCatalogGridIndex"]);
}
if (phase === "before") program.push("sub MaybeEnterPending()\nend sub");
const lab = mkdtempSync(join(tmpdir(), "xpr-grid-direction-"));
try {
  writeFileSync(join(lab, "manifest"), "title=Catalog grid direction\nmajor_version=1\n");
  const entry = join(lab, "Test.brs");
  writeFileSync(entry, [...program, read("tests/roku/GridDirectionTests.brs"),
    read("tests/roku/check_value.brs")].join("\n"));addLivePreviewOwnerFixture(entry);
  const result = runDirectedBrs(interpreter, ["-r", lab, entry], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  const expected = Array(9).fill("PASS");
  if (phase !== "before") {
    expected.push(phase === "intent-red" ? "FAIL" : "PASS", "PASS");
    if (compactRail) expected.push("PASS");
  }
  if (checkTrailing) expected.push(phase === "trailing-red" ? "FAIL" : "PASS", "PASS", "PASS");
  if (checkEmbedded) expected.push(...Array(4).fill("PASS"));
  if (checkEmbedded) console.log(result.stdout.trim());
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((row) => row[1]), expected);
  const stdout = result.stdout.trim();
  const summary = [...stdout.matchAll(/^FAILURES=[ \t]*(\d+)[ \t]*\r?$/gm)];
  assert.equal(summary.length, 1, "Expected exactly one failure summary");
  assert.equal(summary[0].index + summary[0][0].length, stdout.length,
    "Expected failure summary as the final output record");
  assert.equal(Number(summary[0][1]), expected.filter((row) => row === "FAIL").length,
    "Failure summary disagrees with the expected outcomes");
  if (!checkEmbedded) console.log(stdout);
} finally {
  rmSync(lab, {recursive: true, force: true});
}
