/** Comprueba selección, propiedad y entrega de subtítulos con dobles Task. */
import assert from "node:assert/strict";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";
import {fileURLToPath} from "node:url";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "terminal-red", "terminal-green", "renderer-red", "renderer-green","index-alias-green"].includes(phase));
const tests = fileURLToPath(new URL("../../../tests/roku/", import.meta.url));
const work = mkdtempSync(join(tmpdir(), "xpr-subtitle-selection-"));
try {
  writeFileSync(join(work, "manifest"), "title=Subtitle Selection Fixture\nmajor_version=1\n");
  const owner = resolve(source, "components/VideoPlayer/subtitles");
  const application = readFileSync(join(owner, "ApplicationSubtitles.brs"), "utf8");
  const constructor = 'CreateObject("roSGNode", "SubtitleTask")';
  assert.equal(application.split(constructor).length, 2);
  const harness = join(work, "ApplicationSubtitles.brs");
  writeFileSync(harness, application.replace(constructor, "FixtureTask()"));
  const phaseFixture = join(work, "Phase.brs");
  writeFileSync(phaseFixture, `function CheckTerminalCaptionOwnership() as Boolean\nreturn ${phase.startsWith("terminal-") || phase.startsWith("renderer-")}\nend function\nfunction CheckRendererCaptionRace() as Boolean\nreturn ${phase.startsWith("renderer-") || phase === "terminal-green"}\nend function\n`);
  const captionPath=join(work,"CaptionTrackSelection.brs");
  let caption=readFileSync(join(owner,"CaptionTrackSelection.brs"),"utf8");
  if(phase==="index-alias-green") caption=caption.replace("Type(it.idx)","FixtureTrackIndexType(it.idx)");
  writeFileSync(captionPath,caption);
  writeFileSync(phaseFixture,readFileSync(phaseFixture,"utf8")+ `
function CheckBoxedSubtitleIndex() as Boolean
return ${phase==="green"||phase==="index-alias-green"}
end function
function FixtureTrackIndexType(value as Dynamic) as String
if Type(value)="roInt" then return "roInteger"
return Type(value)
end function
`);
  const files = [harness, phaseFixture, captionPath,
    resolve(source, "source/ChannelUtilities.brs"), join(tests, "SubtitleSelectionTests.brs"),
    join(tests, "check_value.brs")];
  const run = runDirectedBrs(brs, ["-r", work, ...files], {encoding:"utf8", timeout:15000});
  assert.ifError(run.error);
  assert.equal(run.status, 0, run.stderr);
  assert.equal(run.stderr, "");
  process.stdout.write(run.stdout);
  const outcomes = [...run.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)].map(
    ([, status, row]) => [status, JSON.parse(row).label]);
  const expected = phase === "red" ? [
    "Identical language labels distinguish independent external tracks",
    "Subtitle request reports loading rather than claiming display",
    "Pending selection is distinguished from an active cue roster",
    "A denied completion cannot publish otherwise valid captions",
    "Denied completion reports a sanitized error and refresh",
    "Owned successful completion becomes ready with actual overlay text",
    "Refresh reflects ready selection without changing playback position",
  ] : [];
  if (phase === "terminal-red") {
    for (const state of ["PLAYBACK_FAILED", "PLAYBACK_FINISHED", "PLAYBACK_CANCELLED"]) {
      expected.push(state + " rejects completion", state + " rejects track request", state + " rejects native track", state + " ignores cycle shortcut", state + " hides stale roster");
    }
  }
  if (phase === "renderer-red") {
    for (const state of ["error", "finished"]) {
      expected.push(state + " queued completion is rejected", state + " queued request is rejected", state + " queued native request is rejected", state + " queued cycle is rejected", state + " queued roster is hidden");
    }
  }
  assert.equal(outcomes.length, phase.startsWith("renderer-") || phase === "terminal-green" ? 36 : phase === "terminal-red" ? 25 : phase==="green"||phase==="index-alias-green"?13:9);
  assert.deepEqual(outcomes.filter(([status]) => status === "FAIL").map(([, label]) => label), expected);
  assert.match(run.stdout, new RegExp("FAILURES= *" + expected.length + "\\s*$"));
} finally {
  rmSync(work, {recursive:true, force:true});
}
