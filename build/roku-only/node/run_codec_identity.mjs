/** Contrasta declaraciones de códec y tokens observados contra evidencia explícita. */
import assert from "node:assert/strict";
import {mkdtempSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";
import {fileURLToPath} from "node:url";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "malformed-red", "malformed-green"].includes(phase));
const tests = fileURLToPath(new URL("../../../tests/roku/", import.meta.url));
const work = mkdtempSync(join(tmpdir(), "xpr-codec-identity-"));
try {
  writeFileSync(join(work, "manifest"), "title=Codec Identity Fixture\nmajor_version=1\n");
  const malformed = phase.startsWith("malformed-");
  const flag = join(work, "Case.brs");
  writeFileSync(flag, `function IncludeMalformedCodecIdentity() as Boolean\nreturn ${malformed}\nend function\n`);
  const files = [flag,resolve(source, "source/ChannelUtilities.brs"),
    resolve(source, "source/HardwareCapabilities.brs"), join(tests, "CodecIdentityTests.brs"),
    join(tests, "check_value.brs")];
  const run = runDirectedBrs(brs, ["-r", work, ...files], {encoding:"utf8", timeout:15000});
  assert.ifError(run.error);
  assert.equal(run.status, 0, run.stderr);
  process.stdout.write(run.stdout);
  const outcomes = [...run.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)].map(
    ([, status, row]) => [status, JSON.parse(row).label]);
  const expected = phase === "red" ? [
    "Negated HEVC text is not codec evidence",
    "Unrelated AVC text is not codec evidence",
    "Container alone is not codec evidence in direct label",
    "An unsupported MPEG subpart is not AVC",
    "AV1 substring in unrelated label remains unknown",
    "Contradictory AVC VC1 report is not a positive AVC identity",
    "Invalid AVC sample-entry syntax is not evidence",
    "False primary label cannot hide explicit alternate codec",
    "Unknown sample entry cannot invent codec from MP4",
  ] : [];
  if (phase === "malformed-red") {
    process.stdout.write(run.stderr);
    assert.match(run.stderr + run.stdout, /ToStr.*not a function/i);
    assert.equal(outcomes.length, 16);
    assert.ok(outcomes.every(([status]) => status === "PASS"));
    assert.doesNotMatch(run.stdout, /FAILURES=/);
  } else {
    assert.equal(run.stderr, "");
    assert.equal(outcomes.length, malformed ? 21 : 16);
    assert.deepEqual(outcomes.filter(([status]) => status === "FAIL").map(([, label]) => label), expected);
    assert.match(run.stdout, new RegExp("FAILURES= *" + expected.length + "\\s*$"));
  }
} finally {
  rmSync(work, {recursive:true, force:true});
}
