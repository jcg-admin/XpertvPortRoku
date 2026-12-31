import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

function routine(data, symbol) {
  const pattern = new RegExp(`^(sub|function) ${symbol}\\([^\\n]*\\n[\\s\\S]*?^end \\1\\r?$`, "gmi");
  const matches = [...data.matchAll(pattern)];
  assert.equal(matches.length, 1, symbol);
  return matches[0][0];
}

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "pause-owner-red", "pause-owner-green", "submenu-play-red", "panel-red", "panel-green", "episode-action", "episode-insert-red", "badge-red", "badge-green"].includes(phase),
  "Usage: node run_player_options.mjs SOURCE BRS red|green");
const read = (...names) => {
  const available = names.map((name) => join(source, name)).filter(existsSync);
  assert.equal(available.length, 1, "Missing or ambiguous source: " + names.join(", "));
  return readFileSync(available[0], "utf8");
};
const player = read("components/VideoPlayer/VideoPlayer.brs");
const pause = player.includes("TogglePlaybackPause(") ? (() => {
  const transport = readFileSync(join(source, "components/VideoPlayer/PlaybackTransportControls.brs"), "utf8");
  return [routine(transport, "TogglePlaybackPause"), routine(transport, "PlaybackTransportAdmitted"), "sub FlashAV(message as String)\nend sub"];
})() : [];
const parts = [...pause,
  `function CheckEpisodeMenuAction() as Boolean\nreturn ${(phase === "episode-action" || phase === "episode-insert-red")}\nend function`,
  (phase === "panel-green" || phase.startsWith("badge-")) ? routine(player, "RenderTrackPanel") : "sub RenderTrackPanel()\nend sub",
  `function CheckTrackPanel() as Boolean\nreturn ${phase.startsWith("panel-") || phase.startsWith("badge-")}\nend function`,
  `function CheckTrackBadges() as Boolean\nreturn ${phase.startsWith("badge-")}\nend function`,
  `function CheckMenuPauseOwner() as Boolean\nreturn ${(phase.startsWith("pause-owner-") || phase === "submenu-play-red")}\nend function`,routine(player, "HandleMenuKey"), routine(player, "ClosePlayerMenu"),
  readFileSync(new URL("player_options_fixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8")];
const dir = mkdtempSync(join(tmpdir(), "xpr-player-options-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = runDirectedBrs(brs, ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const initialFails = phase === "red" ? 2 : 0;
  const expected = [...Array(initialFails).fill("FAIL"), ...Array(4-initialFails).fill("PASS")];
  if (phase.startsWith("pause-owner-") || phase === "submenu-play-red") expected.push(...Array(2).fill(phase === "pause-owner-red" ? "FAIL" : "PASS"), "PASS", ...Array(2).fill(phase.endsWith("-red") ? "FAIL" : "PASS"), "PASS");
  if (phase.startsWith("panel-")) expected.push(...Array(4).fill(phase === "panel-red" ? "FAIL" : "PASS"));
  if (phase === "panel-green") expected.push(...Array(3).fill("PASS"));
  if (phase.startsWith("badge-")) expected.push(...Array(7).fill("PASS"), ...Array(6).fill(phase === "badge-red" ? "FAIL" : "PASS"));
  if ((phase === "episode-action" || phase === "episode-insert-red")) expected.push("PASS","PASS", phase === "episode-insert-red" ? "FAIL" : "PASS");
  assert.deepEqual(outcomes, expected);
  const fails = expected.filter(mark => mark === "FAIL").length;
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${expected.length-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
