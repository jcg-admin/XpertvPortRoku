/** Ejecuta callbacks productivos con eventos y foco simulados, sin Roku. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
const [brs, source, phase = "green"] = process.argv.slice(2);
assert.ok(["green", "red", "probe-close"].includes(phase));
const app = readFileSync(source, "utf8");
const probeCleanup = app.includes("sub RetireVodDetailProbe(") ? ["RetireVodDetailProbe"] : [];
const code = [...probeCleanup,"OnVodDetailWarning", "CloseVodDetail", ...(phase !== "red" ? ["RetireVodDetailWarning"] : []), ...(app.includes("sub RetireVodDetailTask(") ? ["RetireVodDetailTask"] : [])].map((name) => {
  const match = app.match(new RegExp("^sub " + name + "\\([^\\n]*\\)[\\s\\S]*?^end sub", "im"));
  assert.ok(match, name);
  return match[0];
});
const base = new URL("../../tests/roku/", import.meta.url);
const work = mkdtempSync(join(tmpdir(), "xpr-vod-warning-owner-"));
try {
  writeFileSync(join(work, "manifest"), "title=VOD warning owner probe\nmajor_version=1\n");
  const script = join(work, "probe.brs");
  writeFileSync(script, [...code, `function IncludeProbeClose() as Boolean\nreturn ${phase === "probe-close"}\nend function`, ...["VodWarningOwnerFixture.brs", "check_value.brs"].map(
    (name) => readFileSync(new URL(name, base), "utf8"))].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", work, script], {encoding:"utf8", timeout:15000});
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  const observed = [...result.stdout.matchAll(/^(PASS|FAIL) /gm)].map((row) => row[1]);
  console.log(result.stdout.trim());
  assert.equal(observed.length, phase === "probe-close" ? 8 : 7);
  assert.equal(observed.filter((row) => row === "FAIL").length, phase === "red" ? 6 : 0);
} finally {
  rmSync(work, {recursive:true,force:true});
}
