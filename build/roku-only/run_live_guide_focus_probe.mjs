/** Ejecuta callbacks productivos con eventos y foco simulados, sin Roku. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
const [brs, source, phase] = process.argv.slice(2);
assert.ok(["before", "after"].includes(phase));
const app = readFileSync(source, "utf8");
const code = ["HandleFullLiveKey", ...(phase === "after" ? ["ShowFullLiveCategories"] : [])].map((name) => {
  const match = app.match(new RegExp("^(sub|function) " + name + "\\([^\\n]*\\)[\\s\\S]*?^end \\1", "im"));
  assert.ok(match, name);
  return match[0];
});
const base = new URL("../../tests/roku/", import.meta.url);
const work = mkdtempSync(join(tmpdir(), "xpr-live-guide-focus-"));
try {
  writeFileSync(join(work, "manifest"), "title=Live guide focus probe\nmajor_version=1\n");
  const script = join(work, "probe.brs");
  writeFileSync(script, [...code, ...["LiveGuideFocusFixture.brs", "check_value.brs"].map(
    (name) => {
      const text = readFileSync(new URL(name, base), "utf8");
      return phase === "before" ? text.replace(/^    ExerciseFullscreenOptions\(.*\n/gm, "") : text;
    })].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", work, script], {encoding:"utf8", timeout:15000});
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  const observed = [...result.stdout.matchAll(/^(PASS|FAIL) /gm)].map((row) => row[1]);
  console.log(result.stdout.trim());
  assert.equal(observed.length, phase === "after" ? 13 : 10);
  assert.equal(observed.filter((mark) => mark === "FAIL").length, 0);
} finally {
  rmSync(work, { recursive: true, force: true });
}
