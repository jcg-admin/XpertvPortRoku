/** Ejecuta el callback productivo del temporizador con avisos capturados. */
import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green"].includes(phase));
const component = readFileSync(join(source, "components/VideoPlayer/vod/VodVariantRecovery.brs"), "utf8");
const callback = component.match(/^sub OnVodFallbackTimer\([^\n]*\n[\s\S]*?^end sub\r?$/m);
assert.ok(callback);
const retire = component.match(/^sub RetireVodFallbackTimer\([^\n]*\n[\s\S]*?^end sub\r?$/m);
const tests = new URL("../../../tests/roku/", import.meta.url);
const dir = mkdtempSync(join(tmpdir(), "xpr-vod-fallback-retirement-"));
try {
  const file = join(dir, "Probe.brs");
  const fixtures = ["VodFallbackTimerRetirementTests.brs", "check_value.brs"].map(name =>
    readFileSync(new URL(name, tests), "utf8"));
  writeFileSync(file, [callback[0], ...(retire ? [retire[0]] : []), ...fixtures].join("\n"));
  const run = spawnSync(resolve(brs), ["-r", dir, file], {encoding:"utf8", timeout:15000});
  assert.ifError(run.error);
  assert.equal(run.status, 0, run.stderr);
  assert.equal(run.stderr, "");
  process.stdout.write(run.stdout);
  const rows = [...run.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]);
  assert.deepEqual(rows, phase === "red" ? ["FAIL", "PASS", "PASS"] : Array(3).fill("PASS"));
} finally {
  rmSync(dir, {recursive:true, force:true});
}
