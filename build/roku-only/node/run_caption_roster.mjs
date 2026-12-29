/** Ejecuta el contrato de selección de subtítulos sobre las fuentes completas. */
import assert from "node:assert/strict";
import {mkdtempSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";
import {fileURLToPath} from "node:url";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green"].includes(phase));
const tests = fileURLToPath(new URL("../../../tests/roku/", import.meta.url));
const work = mkdtempSync(join(tmpdir(), "xpr-caption-roster-"));
try {
  writeFileSync(join(work, "manifest"), "title=Caption Selection Fixture\nmajor_version=1\n");
  const files = [
    join(tests, "check_value.brs"),
    resolve(source, "source/ChannelUtilities.brs"),
    resolve(source, "components/VideoPlayer/subtitles/CaptionTrackSelection.brs"),
    join(tests, "CaptionRosterShapeTests.brs"),
  ];
  const run = runDirectedBrs(brs, ["-r", work, ...files], {encoding:"utf8", timeout:15000});
  assert.ifError(run.error);
  assert.equal(run.status, 0, run.stderr);
  assert.equal(run.stderr, "");
  process.stdout.write(run.stdout);
  const outcomes = [...run.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)].map(
    ([, status, row]) => [status, JSON.parse(row).label]);
  assert.equal(outcomes.length, 23);
  const expected = phase === "red" ? [
    "System selected native track is active without local request",
    "System caption mode On does not report Off",
    "System Off overrides a previous native selection",
    "Remembered native track is not displayed as active when disabled",
    "Conditional caption mode keeps the system track selected",
    "Mute caption mode keeps the system track selected",
    "External overlay does not also mark a native track",
  ] : [];
  assert.deepEqual(outcomes.filter(([status]) => status === "FAIL").map(([, label]) => label), expected);
  assert.match(run.stdout, new RegExp("FAILURES= *" + expected.length + "\\s*$"));
} finally {
  rmSync(work, {recursive:true, force:true});
}
