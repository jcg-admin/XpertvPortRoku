import {addLivePreviewOwnerFixture} from "./live_preview_owner_fixture.mjs";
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
assert.ok(source && brs && ["red", "red-preinstall", "green", "terminal-red", "terminal-green", "finished-red", "finished-green", "cache-owner-red"].includes(phase),
  "Usage: node run_video_format_owner.mjs SOURCE BRS red|green");
const read = (...names) => {
  const available = names.map((name) => join(source, name)).filter(existsSync);
  assert.equal(available.length, 1, "Missing or ambiguous source: " + names.join(", "));
  return readFileSync(available[0], "utf8");
};
const player = read("components/VideoPlayer/VideoPlayer.brs");
const finished = phase.startsWith("finished-") || phase === "cache-owner-red";
const terminal = phase.startsWith("terminal-") || finished;
const parts = ["OnVideoFormat", "OnAudioFormat"].map((name) => routine(player, name));
parts.push(`function CheckTerminalFormats() as Boolean\nreturn ${terminal}\nend function`);
parts.push(`function CheckFinishedFormats() as Boolean\nreturn ${finished}\nend function`);
const cacheOwner = phase === "finished-green" || phase === "cache-owner-red";
parts.push(`function CheckVodCodecCacheOwner() as Boolean\nreturn ${cacheOwner}\nend function`);
if (cacheOwner) {
  const home = read("components/HomeScreen/HomeScreen.brs");
  parts.push(routine(read("source/WatchPersistence/WatchPersistenceContext.brs"),"IsWatchScope"), readFileSync(new URL("codec_scope_fixture.brs",import.meta.url),"utf8"));
  parts.push(...["OnDetectedVideoCodec","SaveVodCodec","ItemCode","VodCodecKey","VodContentVersion","VodCodecScopePrefix","EnsureVodCodecCache"].map(name => routine(home,name)));
}
if (player.includes("function OwnsVideoFormatEvent(")) {
  parts.push(routine(player, "OwnsVideoFormatEvent"));
}
parts.push(routine(read("source/HardwareCapabilities.brs", "source/hardware_capabilities.brs"), "Hardware_CodecLabel"),
  routine(read("source/ChannelUtilities.brs", "source/channel_utilities.brs"), "SafeStr"),
  readFileSync(new URL("VideoFormatOwnerFixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"));
const dir = mkdtempSync(join(tmpdir(), "xpr-video-format-owner-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));addLivePreviewOwnerFixture(program);
  const result = spawnSync(resolve(brs), ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const expected = [...Array(4).fill(phase === "red" ? "FAIL" : "PASS"), "PASS", "PASS",
    ...Array(2).fill(phase === "green" || terminal ? "PASS" : "FAIL"), "PASS"];
  if (terminal) expected.push(...Array(3).fill(phase === "terminal-red" ? "FAIL" : "PASS"), "PASS");
  if (finished) expected.push(...Array(2).fill(phase === "finished-red" ? "FAIL" : "PASS"), "PASS");
  if (cacheOwner) expected.push("PASS", ...Array(12).fill(phase === "cache-owner-red" ? "FAIL" : "PASS"), "PASS", "PASS");
  const fails = expected.filter((outcome) => outcome === "FAIL").length;
  assert.deepEqual(outcomes, expected);
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${expected.length-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
