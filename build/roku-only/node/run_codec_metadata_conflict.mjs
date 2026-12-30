/** Verifica que una declaración de variante no borre evidencia contradictoria. */
import assert from "node:assert/strict";
import {mkdtempSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";
import {fileURLToPath} from "node:url";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green"].includes(phase));
const tests = fileURLToPath(new URL("../../../tests/roku/", import.meta.url));
const work = mkdtempSync(join(tmpdir(), "xpr-codec-conflict-"));
try {
  writeFileSync(join(work, "manifest"), "title=Codec Metadata Conflict Fixture\nmajor_version=1\n");
  const files = [resolve(source, "source/ChannelUtilities.brs"),
    resolve(source, "source/HardwareCapabilities.brs"), join(tests, "CodecMetadataConflictTests.brs"),
    join(tests, "check_value.brs")];
  const run = runDirectedBrs(brs, ["-r", work, ...files], {encoding:"utf8", timeout:15000});
  assert.ifError(run.error);
  assert.equal(run.status, 0, run.stderr);
  assert.equal(run.stderr, "");
  process.stdout.write(run.stdout);
  const outcomes = [...run.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)].map(
    ([, status, row]) => [status, JSON.parse(row).label]);
  const expected = phase === "red" ? [
    "Conflicting explicit codec aliases remain unknown",
    "Conflicting nested rendition evidence remains unknown",
    "Conflicting siblings within one rendition remain unknown",
    "Later codec identity cannot erase a mixed-family declaration",
    "Conflicting family in a nested mixed list cannot certify the parent",
    "Ambiguous rendition retains container without inheriting decoder denial",
    "Oversized nested evidence cannot certify from partial data",
  ] : [];
  assert.equal(outcomes.length, 11);
  assert.deepEqual(outcomes.filter(([status]) => status === "FAIL").map(([, label]) => label), expected);
  assert.match(run.stdout, new RegExp("FAILURES= *" + expected.length + "\\s*$"));
} finally {
  rmSync(work, {recursive:true, force:true});
}
