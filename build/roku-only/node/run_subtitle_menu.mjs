import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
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
assert.ok(source && brs && ["red", "green"].includes(phase),
  "Usage: node run_subtitle_menu.mjs SOURCE BRS red|green");
const read = (...names) => {
  const available = names.map((name) => join(source, name)).filter(existsSync);
  assert.equal(available.length, 1, "Missing or ambiguous source: " + names.join(", "));
  return readFileSync(available[0], "utf8");
};
const player = read("components/VideoPlayer/VideoPlayer.brs");
const renderRegistration = player.match(/^ *RememberSubtitleMenu\(\)$/m)?.[0] ?? "";
const pause = player.includes("TogglePlaybackPause(") ? (() => {
  const transport = readFileSync(join(source, "components/VideoPlayer/PlaybackTransportControls.brs"), "utf8");
  return [routine(transport, "TogglePlaybackPause"), routine(transport, "PlaybackTransportAdmitted"), "sub FlashAV(message as String)\nend sub"];
})() : [];
const parts = [...pause, routine(player, "HandleMenuKey"), routine(player, "AudioKeyPart"),
  ...["SubtitleMenuKey", "RememberSubtitleMenu"].filter((name) => player.includes(" " + name + "(")).map((name) => routine(player, name)),
  readFileSync(new URL("subtitle_menu_fixture.brs", import.meta.url), "utf8"),
  "sub RememberRenderedSubtitleMenu()\n" + renderRegistration + "\nend sub",
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8")];
const dir = mkdtempSync(join(tmpdir(), "xpr-seek-context-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const fails = phase === "red" ? 2 : 0;
  assert.deepEqual(outcomes, [...Array(fails).fill("FAIL"), ...Array(4-fails).fill("PASS")]);
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${4-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
