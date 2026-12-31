import {addLivePreviewOwnerFixture} from "./node/live_preview_owner_fixture.mjs";
/** Ejecuta callbacks productivos con eventos y foco simulados, sin Roku. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
const [brs, source, phase] = process.argv.slice(2);
assert.ok(["before", "after", "inline-retired", "missing-id-green"].includes(phase));
const app = readFileSync(source, "utf8");
const reset = /^sub ResetEmptyFavoritesView\([^\n]*\)[\s\S]*?^end sub/im;
const code = ["ClearFavoritesMemory", "ToggleFav", "ItemCode", ...(phase !== "before" ? ["IsViewingFavorites"] : [])].map((name) => {
  const match = app.match(new RegExp("^(sub|function) " + name + "\\([^\\n]*\\)[\\s\\S]*?^end \\1", "im"));
  assert.ok(match, name);
  return match[0];
});
const resetMatch = app.match(reset);
if (resetMatch) code.push(resetMatch[0]);
const base = new URL("../../tests/roku/", import.meta.url);
const work = mkdtempSync(join(tmpdir(), "xpr-favorites-view-"));
try {
  writeFileSync(join(work, "manifest"), "title=Favorites view probe\nmajor_version=1\n");
  const script = join(work, "probe.brs");
  writeFileSync(script, [...code, `function IncludeMissingFavoriteId() as Boolean\nreturn ${phase === "missing-id-green"}\nend function`, `function IncludeInlineRetired() as Boolean\nreturn ${phase === "inline-retired"}\nend function`, ...["FavoritesViewFixture.brs", "check_value.brs"].map(
    (name) => readFileSync(new URL(name, base), "utf8"))].join("\n"));addLivePreviewOwnerFixture(script);
  const result = spawnSync(resolve(brs), ["-r", work, script], {encoding:"utf8", timeout:15000});
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  const observed = [...result.stdout.matchAll(/^(PASS|FAIL) /gm)].map((row) => row[1]);
  console.log(result.stdout.trim());
  assert.equal(observed.length, phase === "inline-retired" ? 20 : phase === "missing-id-green" ? 19 : 18);
  assert.equal(observed.filter((mark) => mark === "FAIL").length, 0);
} finally {
  rmSync(work, { recursive: true, force: true });
}
