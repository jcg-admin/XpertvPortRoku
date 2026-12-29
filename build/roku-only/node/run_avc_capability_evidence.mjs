/** Conserva la incertidumbre entre capacidad de familia y dimensiones. */
import assert from "node:assert/strict";
import {mkdtempSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";
import {fileURLToPath} from "node:url";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green"].includes(phase));
const tests = fileURLToPath(new URL("../../../tests/roku/", import.meta.url));
const work = mkdtempSync(join(tmpdir(), "xpr-avc-evidence-"));
try {
  writeFileSync(join(work, "manifest"), "title=AVC Capability Fixture\nmajor_version=1\n");
  const files = [resolve(source, "source/ChannelUtilities.brs"),
    resolve(source, "source/HardwareCapabilities.brs"),
    resolve(source, "components/VideoPlayer/vod/VodFallbackSelection.brs"),
    join(tests, "AvcCapabilityEvidenceTests.brs"), join(tests, "check_value.brs")];
  const run = runDirectedBrs(brs, ["-r", work, ...files], {encoding:"utf8", timeout:15000});
  assert.ifError(run.error);
  assert.equal(run.status, 0, run.stderr);
  assert.equal(run.stderr, "");
  process.stdout.write(run.stdout);
  const outcomes = [...run.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)].map(
    ([, status, row]) => [status, JSON.parse(row).label]);
  const expected = phase === "red" ? [
    "AVC family alone cannot confirm UHD",
    "HD output cannot confirm an AVC UHD stream",
    "A rejected AVC High 1080 probe does not confirm every 1080 stream",
    "A rejected AVC High 720 probe does not confirm every 720 stream",
    "Contradictory HD acceptance cannot become a definitive rejection",
  ] : [];
  assert.equal(outcomes.length, 11);
  assert.deepEqual(outcomes.filter(([status]) => status === "FAIL").map(([, label]) => label), expected);
  assert.match(run.stdout, new RegExp("FAILURES= *" + expected.length + "\\s*$"));
} finally {
  rmSync(work, {recursive:true, force:true});
}
