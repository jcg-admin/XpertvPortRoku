/** Ejecuta callbacks productivos con eventos y foco simulados, sin Roku. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
const [brs, source, phase = "green"] = process.argv.slice(2);
assert.ok(["green", "red", "history-cache-red"].includes(phase));
const app = readFileSync(source, "utf8");
const names = ["ClearHistoryMemory", "ClearFavoritesMemory",
  ...(app.includes("function IsViewingFavorites(") ? ["IsViewingFavorites"] : [])];
if (phase !== "red") names.push("OnGridCodecProbeDone", "ApplyVodFilter", "IsVodFilterContext",
  "EnsureRowVisible", "MaybeLoadMoreVod", "IsVodSection");
const code = names.map((name) => {
  const match = app.match(new RegExp("^(sub|function) " + name + "\\([^\\n]*\\)[\\s\\S]*?^end \\1", "im"));
  assert.ok(match, name);
  return match[0];
});
const base = new URL("../../tests/roku/", import.meta.url);
const work = mkdtempSync(join(tmpdir(), "xpr-list-clear-focus-"));
try {
  writeFileSync(join(work, "manifest"), "title=List clear focus probe\nmajor_version=1\n");
  const script = join(work, "probe.brs");
  writeFileSync(script, [...code, ...["ListClearFocusFixture.brs", "check_value.brs"].map(
    (name) => {
      const fixture = readFileSync(new URL(name, base), "utf8");
      return phase === "red" ? fixture.replace("    CheckClearedHistoryCache()", "") : fixture;
    })].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", work, script], {encoding:"utf8", timeout:15000});
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  const observed = [...result.stdout.matchAll(/^(PASS|FAIL) /gm)].map((row) => row[1]);
  console.log(result.stdout.trim());
  assert.equal(observed.length, phase === "red" ? 8 : 11);
  const fails = observed.filter((mark) => mark === "FAIL").length;
  assert.equal(fails, phase === "red" ? 3 : phase === "history-cache-red" ? 2 : 0);
  console.log(`SUMMARY ${phase} ${observed.length-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(work, { recursive: true, force: true });
}
