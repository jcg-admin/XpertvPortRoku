/** Reproduce un RED de tipo antes de aceptar aserciones completas. */
import assert from "node:assert/strict";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green"].includes(phase));
const player = readFileSync(resolve(source, "components/VideoPlayer/VideoPlayer.brs"), "utf8");
const routine = player.match(/^function VodTrackNumber\([^\n]*\n[\s\S]*?^end function\r?$/mi);
assert.ok(routine);
const work = mkdtempSync(join(tmpdir(), "xpr-vod-track-number-"));
try {
  const parts = [routine[0], readFileSync(resolve(source, "source/ChannelUtilities.brs"), "utf8")];
  for (const file of ["VodTrackNumberTests.brs", "check_value.brs"]) {
    parts.push(readFileSync(new URL("../../../tests/roku/" + file, import.meta.url), "utf8"));
  }
  const program = join(work, "Probe.brs");
  writeFileSync(program, parts.join("\n"));
  const run = runDirectedBrs(brs, ["-r", work, program], {encoding:"utf8", timeout:15000});
  assert.ifError(run.error);
  assert.equal(run.status, 0, run.stderr);
  process.stdout.write(run.stdout);
  const outcomes = [...run.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)].map(
    ([, status, row]) => [status, JSON.parse(row).label]);
  if (phase === "red") {
    // brs puede devolver cero al abortar una función. Nunca tratarlo como GREEN.
    assert.match(run.stderr, /Attempting to return value of type Integer, but function VodTrackNumber declares return value of type Float/);
    assert.deepEqual(outcomes, [["PASS", "Missing frame rate remains unknown"]]);
    assert.doesNotMatch(run.stdout, /FAILURES=/);
    process.stdout.write("EXPECTED_RED_RUNTIME Float return mismatch\n");
  } else {
    assert.equal(run.stderr, "");
    assert.equal(outcomes.length, 3);
    assert.ok(outcomes.every(([status]) => status === "PASS"));
    assert.match(run.stdout, /FAILURES= *0\s*$/);
  }
} finally {
  rmSync(work, {recursive:true, force:true});
}
