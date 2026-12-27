/** Prueba las decisiones de arranque Live con catálogo y reproductor sintéticos. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs] = process.argv.slice(2);
const home = readFileSync(join(source, "components/HomeScreen.brs"), "utf8");
const startup = home.includes("sub BeginLiveStartup(") ? home :
  readFileSync(join(source, "components/LiveStartupRecovery.brs"), "utf8");
const names = ["FindLiveCategory", "StartLiveCategory", "BeginLiveStartup", "TryNextStartupCategory",
  "FindStartupChannel", "ContinueLiveStartup", "TryStartupFallback", "ContinueLiveResume"];
const blocks = names.map(name => {
  const pattern = new RegExp("^(sub|function) " + name + "\\([^\\n]*\\)[\\s\\S]*?^end \\1\\b", "gm");
  const candidates = [...startup.matchAll(pattern)];
  assert.equal(candidates.length, 1, name);
  return candidates[0][0];
});
const fixtureRoot = new URL("../../../tests/roku/", import.meta.url);
const work = mkdtempSync(join(tmpdir(), "xpr-live-startup-"));
try {
  const file = join(work, "Test.brs");
  writeFileSync(file, [...blocks, ...["LiveStartupRecoveryFixture.brs", "check_value.brs"]
    .map(name => readFileSync(new URL(name, fixtureRoot), "utf8"))].join("\n"));
  const run = spawnSync(resolve(brs), ["-r", work, file], {timeout:15000, encoding:"utf8"});
  assert.ifError(run.error);
  assert.equal(run.status, 0, run.stderr);
  assert.equal(run.stderr, "");
  const outcomes = [...run.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]);
  assert.deepEqual(outcomes, Array(8).fill("PASS"));
  assert.match(run.stdout, /FAILURES= 0\s*$/);
  process.stdout.write(run.stdout);
} finally {
  rmSync(work, {recursive:true, force:true});
}
