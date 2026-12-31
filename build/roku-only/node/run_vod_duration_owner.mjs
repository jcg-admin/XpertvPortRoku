import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

function routine(data, symbol) {
  const pattern = new RegExp(`^(sub|function) ${symbol}\\([^\\n]*\\n[\\s\\S]*?^end \\1\\r?$`, "gmi");
  const matches = [...data.matchAll(pattern)];
  assert.equal(matches.length, 1, symbol);
  return matches[0][0];
}

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(["green", "red", "native-race-red"].includes(phase));
assert.ok(source && brs, "Usage: node run_vod_duration_owner.mjs SOURCE BRS");
const read = (path) => readFileSync(join(source, path), "utf8");
const durationProbe = read("components/VideoPlayer/vod/VodDurationProbe.brs");
const player = read("components/VideoPlayer/VideoPlayer.brs");
if (phase === "green") {
  const installation = routine(player, "PlayUrl");
  const reset = installation.indexOf("m.vodNativeDurationConfirmed = false");
  assert.ok(reset > installation.indexOf("UpdateVodProgress(0)") &&
    reset < installation.indexOf("m.video.content = content"),
    "Reset native duration evidence after retiring the old clock and before installation");
  for (const name of ["RetireVodSelection", "LaunchVodStream", "RenewTerminalVodRenderer", "OnControlChanged"])
    assert.ok(routine(player, name).includes("m.vodNativeDurationConfirmed = false"), name);
  assert.ok(routine(read("components/VideoPlayer/vod/VodSourceProbe.brs"), "PlayVodUrl")
    .includes("m.vodNativeDurationConfirmed = false"));
}
const parts = [
  ...["StopVodDurTask", "OnVodDurDone"].map((name) => routine(durationProbe, name)),
  routine(player, "CurPos"),
  routine(read("source/ChannelUtilities.brs"), "SafeStr"),
  routine(read("components/VideoPlayer/vod/VodProgressPresentation.brs"), "SyncVodDurationFromVideo"),
  readFileSync(new URL("VodDurationOwnerFixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"),
];
const dir = mkdtempSync(join(tmpdir(), "xpr-vod-duration-owner-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = runDirectedBrs(brs, ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const expected = [...Array(9).fill("PASS"), ...Array(2).fill(phase === "native-race-red" || phase === "red" ? "FAIL" : "PASS"), ...Array(3).fill(phase === "red" ? "FAIL" : "PASS"), "PASS"];
  assert.deepEqual(outcomes, expected);
  const fails = expected.filter(x => x === "FAIL").length;
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${expected.length-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
