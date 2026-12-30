/** Evalúa selección de recursos sin datos reales ni operaciones de red. */
import assert from "node:assert/strict";
import { runDirectedBrs } from "./directed_brs.mjs";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { basename, dirname, join } from "node:path";

const [brs, source, phase] = process.argv.slice(2);
assert.ok(brs && source && ["namespace-red", "green"].includes(phase));
const body = readFileSync(source, "utf8");
const sessionDir = dirname(source);
const sharedSource = basename(sessionDir) === "PortalService" ? dirname(sessionDir) : sessionDir;
const util = readFileSync(join(sharedSource, "ChannelUtilities.brs"), "utf8");
function routine(text, name) {
  const match = [...text.matchAll(new RegExp(
    "^(sub|function) " + name + "\\([^\\n]*\\)[\\s\\S]*?^end \\1\\b", "gmi"))];
  assert.equal(match.length, 1, name);
  return match[0][0];
}
const adapter = [
  ...(phase === "green" ? [routine(util, "PackagedResourceUri")] : []),
  routine(body, "v4a21"),
].join("\n").replaceAll("ReadAsciiFile(", "FixtureRead(");
const contents = ["BundledPortalResourceFixture.brs", "check_value.brs"].map(name =>
  readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"));
const dir = mkdtempSync(join(tmpdir(), "xpr-portal-resource-"));
try {
  const script = join(dir,"Probe.brs");
  writeFileSync(script, [adapter, ...contents].join("\n"));
  const result = runDirectedBrs(brs, ["-r", dir, script], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const actual = [...result.stdout.matchAll(/^(PASS|FAIL) /gm)].map(row => row[1]);
  assert.deepEqual(actual, phase === "namespace-red" ?
    [...Array(9).fill("PASS"), ...Array(7).fill("FAIL")] : Array(16).fill("PASS"));
  const fails = actual.filter(verdict => verdict === "FAIL").length;
  assert.match(result.stdout, new RegExp("FAILURES= " + fails + "\\s*$"));
  console.log(`SUMMARY ${phase} ${actual.length-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir,{recursive:true,force:true});
}
