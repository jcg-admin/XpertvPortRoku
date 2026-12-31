import assert from "node:assert/strict";
import { runDirectedBrs } from "./directed_brs.mjs";
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

function routine(data, symbol) {
  const pattern = new RegExp(`^(sub|function) ${symbol}\\([^\\n]*\\n[\\s\\S]*?^end \\1\\r?$`, "gmi");
  const matches = [...data.matchAll(pattern)];
  assert.equal(matches.length, 1, symbol);
  return matches[0][0];
}

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "epoch-red", "epoch-green", "terminal-red", "terminal-green", "effective-green", "restore-red", "restore-green", "override-red", "override-green", "roster-confirmation-red", "roster-confirmation-green"].includes(phase),
  "Usage: node run_audio_tracks_owner.mjs SOURCE BRS red|green|epoch-red|epoch-green");
const read = (...names) => {
  const available = names.map((name) => join(source, name)).filter(existsSync);
  assert.equal(available.length, 1, "Missing or ambiguous source: " + names.join(", "));
  return readFileSync(available[0], "utf8");
};
const path = join(source, "components/VideoPlayer/audio/NativeAudioPreference.brs");
const audio = existsSync(path) ? readFileSync(path, "utf8") : read("components/VideoPlayer/VideoPlayer.brs");
const effective = phase === "effective-green";
const restore = phase.startsWith("restore-");
const override = phase.startsWith("override-");
const rosterConfirmation = phase.startsWith("roster-confirmation-");
const parts = [routine(audio, "OnAvailableAudioTracks"),
  (effective || restore || override || rosterConfirmation) ? routine(audio, "OnCurrentAudioTrack") : "sub OnCurrentAudioTrack(event as Object)\nend sub",
  `function CheckAudioRosterConfirmation() as Boolean\nreturn ${rosterConfirmation}\nend function`,
  `function CheckAudioOverride() as Boolean\nreturn ${override}\nend function`,
  `function CheckAudioRemember() as Boolean\nreturn ${phase === "restore-green"}\nend function`,
  `function CheckAudioRestore() as Boolean\nreturn ${restore}\nend function`,
  `function CheckEffectiveTrackNotice() as Boolean\nreturn ${effective}\nend function`,
  `function CheckTerminalAudioNotice() as Boolean\nreturn ${phase.startsWith("terminal-")}\nend function`,
  `function CheckAudioNoticeEpoch() as Boolean\nreturn ${phase.startsWith("epoch-")}\nend function`,
  readFileSync(new URL("AudioTracksOwnerFixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8")];
if (phase === "restore-green" || override || rosterConfirmation) {
  parts.push(...["NativeAudioLanguageIdentity","RememberNativeAudioRequest","OwnsNativeAudioPreference","ConfirmNativeAudioPreference","RestoreNativeAudioPreference"].map(name => routine(audio, name)));
  parts.push(read("source/NativeAudioTracks.brs"));
} else if (audio.includes("NativeAudioSelectionRetired(")) {
  parts.push(routine(read("source/NativeAudioTracks.brs"),"NativeAudioSelectionRetired"));
}
const dir = mkdtempSync(join(tmpdir(), "xpr-audio-tracks-owner-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = runDirectedBrs(brs, ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const expected = {
    red: ["FAIL", "FAIL", "PASS", "PASS"],
    green: Array(4).fill("PASS"),
    "epoch-red": [...Array(4).fill("PASS"), "FAIL", "FAIL", "PASS", "PASS"],
    "epoch-green": Array(8).fill("PASS"),
    "terminal-red": [...Array(4).fill("PASS"), ...Array(3).fill("FAIL"), "PASS"],
    "terminal-green": Array(8).fill("PASS"),
    "effective-green": Array(10).fill("PASS"),
    "restore-red": [...Array(4).fill("PASS"),"FAIL","FAIL","PASS","PASS","PASS"],
    "restore-green": Array(15).fill("PASS"),
    "override-red": [...Array(7).fill("PASS"),"FAIL","FAIL"],
    "override-green": Array(9).fill("PASS"),
    "roster-confirmation-red": [...Array(11).fill("PASS"), "FAIL", "FAIL", "PASS"],
    "roster-confirmation-green": Array(14).fill("PASS"),
  }[phase];
  assert.deepEqual(outcomes, expected);
  const fails = expected.filter(mark => mark === "FAIL").length;
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${expected.length-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
