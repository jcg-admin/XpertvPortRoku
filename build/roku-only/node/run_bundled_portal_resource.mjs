/** Evalúa selección de recursos sin datos reales ni operaciones de red. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [brs, source, phase] = process.argv.slice(2);
assert.ok(brs && source && ["red", "green"].includes(phase));
const body = readFileSync(source, "utf8");
function routine(name) {
  const match = [...body.matchAll(new RegExp(
    "^(sub|function) " + name + "\\([^\\n]*\\)[\\s\\S]*?^end \\1\\b", "gmi"))];
  assert.equal(match.length, 1, name);
  return match[0][0];
}
const adapter = [
  ...(phase === "red" ? ["v4a19_otaPref", "v4a19_setOtaPref"].map(routine) : []),
  routine("v4a21"),
].join("\n").replaceAll('CreateObject("roRegistrySection", "xuper_prefs")', "FixtureRegistry()")
  .replaceAll("ReadAsciiFile(", "FixtureRead(");
const contents = ["BundledPortalResourceFixture.brs", "check_value.brs"].map(name =>
  readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"));
const dir = mkdtempSync(join(tmpdir(), "xpr-portal-resource-"));
try {
  const script = join(dir,"Probe.brs");
  writeFileSync(script, [adapter, ...contents].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, script], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const actual = [...result.stdout.matchAll(/^(PASS|FAIL) /gm)].map(row => row[1]);
  assert.deepEqual(actual, phase === "red" ?
    ["PASS","FAIL","FAIL","FAIL","PASS","FAIL","FAIL","FAIL","PASS"] : Array(9).fill("PASS"));
  const fails = actual.filter(verdict => verdict === "FAIL").length;
  assert.match(result.stdout, new RegExp("FAILURES= " + fails + "\\s*$"));
  console.log(`SUMMARY ${phase} ${actual.length-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir,{recursive:true,force:true});
}
