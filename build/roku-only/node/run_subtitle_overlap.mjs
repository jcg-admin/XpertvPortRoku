import assert from "node:assert/strict";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green"].includes(phase),
  "Usage: node run_subtitle_overlap.mjs SOURCE BRS red|green");
const implementation = readFileSync(join(source, "components/VideoPlayer/subtitles/ApplicationSubtitles.brs"), "utf8");
const routine = implementation.match(/^sub RenderSubAt\([^\n]*\)[\s\S]*?^end sub$/m);
assert.ok(routine, "Missing production subtitle renderer");
const fixture = readFileSync(new URL("SubtitleOverlapFixture.brs", import.meta.url), "utf8");
const checks = readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8");
const directory = mkdtempSync(join(tmpdir(), "xpr-subtitle-overlap-"));
try {
  const program = join(directory, "probe.brs");
  writeFileSync(program, [routine[0], fixture, checks].join("\n"));
  const result = runDirectedBrs(brs, ["-r", directory, program], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)].map(([, state, data]) => ({state, ...JSON.parse(data)}));
  assert.equal(outcomes.length, 10);
  const failures = outcomes.filter((item) => item.state === "FAIL").map((item) => item.label);
  assert.deepEqual(failures, phase === "red" ? [
    "Simultaneous cues retain source order",
    "Cue end is exclusive",
    "Backward seek restores simultaneous cues",
    "Anomalous overlaps remain bounded",
  ] : []);
  assert.match(result.stdout, new RegExp(`FAILURES= ${failures.length}\\s*$`));
  console.log(`SUMMARY ${outcomes.length - failures.length} PASS ${failures.length} FAIL`);
} finally {
  rmSync(directory, {recursive:true, force:true});
}
