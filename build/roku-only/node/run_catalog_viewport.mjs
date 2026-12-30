import {rokuHarnessURL} from "./roku_harness_source.mjs";
/** Ejecuta la composición real de categorías con nodos SceneGraph sintéticos. */
import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";
const [interpreter, phase] = process.argv.slice(2);
assert.ok(["before", "after"].includes(phase));
const root = new URL("../../../", import.meta.url);
const read = (path) => readFileSync(rokuHarnessURL(path, root), "utf8");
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
append(home + ".brs", ["EnsureRowVisible", "EnsureLiveChannelVisible", "VisRows", "IsVodSection"]);
const constants = read(theme).split("\n").filter((line) => /^function (GRID_COLS|VISIBLE_ROWS)\(/.test(line));
assert.equal(constants.length, 2);
program.push(...constants);
if (phase === "after") {
  assert.match(read(home + ".xml"), /uri="pkg:\/source\/CatalogViewport\.brs"/);
  append("roku:/source/CatalogViewport.brs", ["CatalogViewportOffset"]);
}
const lab = mkdtempSync(join(tmpdir(), "xpr-catalog-viewport-"));
try {
  writeFileSync(join(lab, "manifest"), "title=Catalog viewport\nmajor_version=1\n");
  const entry = join(lab, "Test.brs");
  writeFileSync(entry, [...program, read("tests/roku/CatalogViewportTests.brs"),
    read("tests/roku/check_value.brs")].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", lab, entry], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((row) => row[1]), Array(11).fill("PASS"));
} finally {
  rmSync(lab, {recursive: true, force: true});
}
