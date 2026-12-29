/** Prueba el análisis y la entrega al label sin depender de Roku físico. */
import assert from "node:assert/strict";
import {mkdtempSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";
import {fileURLToPath} from "node:url";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green"].includes(phase));
const tests = fileURLToPath(new URL("../../../tests/roku/", import.meta.url));
const work = mkdtempSync(join(tmpdir(), "xpr-subtitle-payload-"));
try {
  writeFileSync(join(work, "manifest"), "title=Subtitle Payload Fixture\nmajor_version=1\n");
  const owner = resolve(source, "components/VideoPlayer/subtitles");
  const files = [join(owner, "SubtitleTask.brs"), join(owner, "ApplicationSubtitles.brs"),
    join(tests, "SubtitlePayloadTests.brs"), join(tests, "check_value.brs")];
  const run = runDirectedBrs(brs, ["-r", work, ...files], {encoding:"utf8", timeout:15000});
  assert.ifError(run.error);
  assert.equal(run.status, 0, run.stderr);
  assert.equal(run.stderr, "");
  process.stdout.write(run.stdout);
  const outcomes = [...run.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)].map(
    ([, status, row]) => [status, JSON.parse(row).label]);
  const expected = phase === "red" ? [
    "WebVTT accepts minutes and seconds without hours",
    "WebVTT fractional time and cue payload are preserved",
    "Parsed WebVTT payload reaches the application caption and shadow",
    "WebVTT NOTE cannot become a caption",
    "WebVTT metadata blocks are never displayed",
    "Segmented WebVTT without timeline context is rejected",
  ] : [];
  assert.equal(outcomes.length, 10);
  assert.deepEqual(outcomes.filter(([status]) => status === "FAIL").map(([, label]) => label), expected);
  assert.match(run.stdout, new RegExp("FAILURES= *" + expected.length + "\\s*$"));
} finally {
  rmSync(work, {recursive:true, force:true});
}
