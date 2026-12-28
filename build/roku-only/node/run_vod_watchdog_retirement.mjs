/** Ejercita la liberación del watchdog VOD sin renderizador nativo. */
import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "registration-red", "registration"].includes(phase));
const registration = phase.startsWith("registration");
let watchdog = readFileSync(join(source, "components/VideoPlayer/vod/VodPlaybackWatchdog.brs"), "utf8");
if (registration) {
  const timerFactory = 'CreateObject("roSGNode", "Timer")';
  assert.equal(watchdog.split(timerFactory).length, 2);
  watchdog = watchdog.replace(timerFactory, "CreateWatchdogRegistrationTimer()");
}
const tests = new URL("../../../tests/roku/", import.meta.url);
const dir = mkdtempSync(join(tmpdir(), "xpr-retire-vod-watchdog-"));
try {
  const entry = join(dir, "Probe.brs");
  const fixtures = [registration ? "VodWatchdogRegistrationTests.brs" : "VodWatchdogRetirementTests.brs", "check_value.brs"].map(name =>
    readFileSync(new URL(name, tests), "utf8"));
  writeFileSync(entry, [watchdog, ...fixtures].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, entry], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const rows = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]);
  assert.deepEqual(rows, registration ? [...Array(4).fill(phase === "registration-red" ? "FAIL" : "PASS"), "PASS"] : phase === "red" ? ["FAIL", "FAIL", "PASS"] : Array(3).fill("PASS"));
} finally {
  rmSync(dir, {recursive:true, force:true});
}
