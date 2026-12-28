import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";

const [brs, source, phase] = process.argv.slice(2);
assert.ok(["red", "green"].includes(phase));
const task = readFileSync(source, "utf8");
const routine = task.match(/^function TryHead\([^\n]*\)[\s\S]*?^end function/m);
assert.ok(routine);
const usesBudget = routine[0].includes("clock as Object");
const entry = routine[0]
  .replace('CreateObject("roUrlTransfer")', "FakeTransfer()")
  .replace('CreateObject("roMessagePort")', "{}")
  .replace(/wait\((?:6000|remaining), port\)/, "FakeWait()")
  .replace('type(msg) <> "roUrlEvent"', 'type(msg) <> "roAssociativeArray"');
const fixture = (name) => readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8");
const dir = mkdtempSync(join(tmpdir(), "xpr-vod-probe-cancel-"));
try {
  const program = join(dir, "Probe.brs");
  const check = fixture("VodProbeCancelTests.brs").replaceAll("TryHead(", "FixtureTryHead(");
  const probe = usesBudget
    ? 'function FixtureTryHead(url as String, headers as Dynamic) as Boolean\nreturn TryHead(url, headers, {TotalMilliseconds:FixtureElapsed}) = "accepted"\nend function'
    : 'function FixtureTryHead(url as String, headers as Dynamic) as Boolean\nreturn TryHead(url, headers)\nend function';
  const related = [...task.matchAll(/^(function|sub) (?:VodFormatForContentType|VodReadConsistentMime|VodHasExplicitZeroLength|LogVodCdnResponse)\([^\n]*\)[\s\S]*?^end \1/gm)]
    .map(match => match[0]);
  writeFileSync(program, [entry, ...related, probe, check, fixture("check_value.brs")].join("\n"));
  const run = spawnSync(resolve(brs), ["-r", dir, program], {encoding:"utf8", timeout:15000});
  assert.ifError(run.error);
  assert.equal(run.status, 0, run.stderr);
  assert.equal(run.stderr, "");
  process.stdout.write(run.stdout);
  const marks = [...run.stdout.matchAll(/^(PASS|FAIL) /gm)].map((row) => row[1]);
  assert.deepEqual(marks, [phase === "red" ? "FAIL" : "PASS", "PASS", "PASS", "PASS", "PASS"]);
} finally {
  rmSync(dir, {recursive:true, force:true});
}
