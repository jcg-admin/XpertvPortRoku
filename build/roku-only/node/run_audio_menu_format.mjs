/** Separa códec observado, idioma de pista y calidad del video. */
import assert from "node:assert/strict";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green"].includes(phase));
const player = readFileSync(resolve(source, "components/VideoPlayer/VideoPlayer.brs"), "utf8");
const routine = (name) => {
  const result = player.match(new RegExp("^function " + name + "\\([^\\n]*\\n[\\s\\S]*?^end function\\r?$", "mi"));
  assert.ok(result, name);
  return result[0];
};
const work = mkdtempSync(join(tmpdir(), "xpr-audio-format-"));
try {
  const parts = ["VodMenuSourcePending", "GetAudioChoices", "GetQualityChoices", "GetActiveAudioTrackId"].map(routine);
  for (const file of ["source/ChannelUtilities.brs", "source/NativeAudioTracks.brs", "source/HardwareCapabilities.brs"]) {
    parts.push(readFileSync(resolve(source, file), "utf8"));
  }
  for (const file of ["AudioMenuFormatTests.brs", "check_value.brs"]) {
    parts.push(readFileSync(new URL("../../../tests/roku/" + file, import.meta.url), "utf8"));
  }
  const program = join(work, "Probe.brs");
  writeFileSync(program, parts.join("\n"));
  const run = runDirectedBrs(brs, ["-r", work, program], {encoding:"utf8", timeout:15000});
  assert.ifError(run.error);
  assert.equal(run.status, 0, run.stderr);
  assert.equal(run.stderr, "");
  process.stdout.write(run.stdout);
  const outcomes = [...run.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)].map(
    ([, status, row]) => [status, JSON.parse(row).label]);
  const expected = phase === "red" ? [
    "Documented AAC framing is shown as AAC: aac_adif",
    "Documented AAC framing is shown as AAC: aac_adts",
    "Documented AAC framing is shown as AAC: aac_latm",
    "Undocumented codec does not masquerade as a known format",
    "No playable audio is not called an active default track",
    "Automatic video quality does not expose an audio format",
  ] : [];
  assert.equal(outcomes.length, 8);
  assert.deepEqual(outcomes.filter(([status]) => status === "FAIL").map(([, label]) => label), expected);
  assert.match(run.stdout, new RegExp("FAILURES= *" + expected.length + "\\s*$"));
} finally {
  rmSync(work, {recursive:true, force:true});
}
