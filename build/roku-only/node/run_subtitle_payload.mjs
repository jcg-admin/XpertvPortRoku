/** Prueba el análisis y la entrega al label sin depender de Roku físico. */
import assert from "node:assert/strict";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";
import {fileURLToPath} from "node:url";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "encoding-red", "encoding-green"].includes(phase));
const tests = fileURLToPath(new URL("../../../tests/roku/", import.meta.url));
const work = mkdtempSync(join(tmpdir(), "xpr-subtitle-payload-"));
try {
  writeFileSync(join(work, "manifest"), "title=Subtitle Payload Fixture\nmajor_version=1\n");
  const owner = resolve(source, "components/VideoPlayer/subtitles");
  const phaseFile = join(work, "EncodingChecks.brs");
  writeFileSync(phaseFile, `function RunEncodingChecks() as Boolean\nreturn ${phase !== "red"}\nend function\n`);
  // brs 0.45 no implementa roByteArray; sustituir sólo las operaciones
  // de almacenamiento y salida del objeto, no el validador UTF-8.
  const adapted = join(work, "SubtitleTaskFixtureSource.brs");
  writeFileSync(adapted, readFileSync(join(owner, "SubtitleTask.brs"), "utf8")
    .replaceAll('CreateObject("roByteArray")', "[]")
    .replace(/(\w+)\.ToAsciiString\(\)/g, "FixtureAscii($1)"));
  const files = [adapted, join(owner, "ApplicationSubtitles.brs"),
    phaseFile, join(tests, "SubtitlePayloadTests.brs"), join(tests, "check_value.brs")];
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
  ] : phase === "encoding-red" ? ["Malformed BOM-declared UTF-8 is not reinterpreted as CP1252"] : [];
  assert.equal(outcomes.length, phase === "red" ? 10 : 15);
  assert.deepEqual(outcomes.filter(([status]) => status === "FAIL").map(([, label]) => label), expected);
  assert.match(run.stdout, new RegExp("FAILURES= *" + expected.length + "\\s*$"));
} finally {
  rmSync(work, {recursive:true, force:true});
}
