import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green"].includes(phase));
const product = readFileSync(source, "utf8");
let code = ["ReadVodRange", "VodRangeTotal"].map(name => {
  const match = product.match(new RegExp("^function " + name + "\\([^\\n]*\\)[\\s\\S]*?^end function", "m"));
  assert.ok(match, name);
  return match[0];
}).join("\n");
for (const [old, replacement] of [
  ["wait(100, port)", "FixtureWait()"],
  ['type(msg) = "roUrlEvent"', 'Type(msg) = "roAssociativeArray"'],
  ['CreateObject("roFileSystem").Stat(outPath)', "{size:1000}"],
  ['CreateObject("roByteArray")', '{ReadFile:FixtureStart, Count:FixtureCount}'],
]) {
  assert.equal(code.split(old).length, 2);
  code = code.replace(old, replacement);
}
const d = mkdtempSync(join(tmpdir(), "xpr-vod-duration-array-"));
try {
  const entry = join(d, "Probe.brs");
  writeFileSync(entry, [code, ...["VodDurationHeaderArrayTests.brs", "check_value.brs"].map(
    name => readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"))].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", d, entry], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]);
  assert.deepEqual(outcomes, phase === "red" ? ["FAIL","FAIL","PASS","PASS","PASS"] : Array(5).fill("PASS"));
} finally {
  rmSync(d, {recursive:true, force:true});
}
