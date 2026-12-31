import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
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

// El modo red conserva la regresión histórica 28e38cd852e765afd2953ad1539e51a652fba014.
// El modo green ejercita fuentes de un solo layout; no acredita Roku físico.
const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "access-red"].includes(phase),
  "Usage: node run_vod_first_error.mjs SOURCE BRS red|green");
const read = (...names) => {
  const available = names.map((name) => join(source, name)).filter(existsSync);
  assert.equal(available.length, 1, "Missing or ambiguous source: " + names.join(", "));
  return readFileSync(available[0], "utf8");
};
const player = read("components/VideoPlayer/VideoPlayer.brs", "components/VideoPlayer.brs");
const projectionPath = join(source, "components/VideoPlayer/PlaybackStatusProjection.brs");
const projection = existsSync(projectionPath) ? readFileSync(projectionPath, "utf8") : player;
const watchdogPath = join(source, "components/VideoPlayer/vod/VodPlaybackWatchdog.brs");
const watchdog = existsSync(watchdogPath) ? readFileSync(watchdogPath, "utf8") : player;
const parts = [`function CheckAccessErrors() as Boolean\nreturn ${phase !== "red"}\nend function`,routine(player, "OnVideoState"), routine(player, "PlayUrl"), routine(projection, "SetPlaybackUiState"),
  ...(projection.includes("sub RefreshPlaybackForeground(") ? [routine(projection, "RefreshPlaybackForeground")] : []),
  readFileSync(new URL("vod_first_error_fixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8")];
if (watchdog.includes("sub OnVodWatchdog(")) {
  parts.push(...["ArmVodWatchdog", "RetireVodWatchdog", "OnVodWatchdog"].map((name) => routine(watchdog, name)));
}
// Incluye las dependencias reales que alcanzan los escenarios actuales.
if (parts.some((part) => /\bSafeStr\(/i.test(part))) {
  parts.push(routine(read("source/ChannelUtilities.brs", "source/channel_utilities.brs",
    "source/d29a3.brs"), "SafeStr"));
}
const dir = mkdtempSync(join(tmpdir(), "xpr-playing-notice-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = runDirectedBrs(brs, ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const fails = phase === "red" ? 1 : phase === "access-red" ? 4 : 0;
  assert.deepEqual(outcomes, phase === "red" ? ["PASS","FAIL","PASS","PASS"] : phase === "access-red" ? [...Array(4).fill("PASS"),"FAIL","FAIL","FAIL","FAIL","PASS"] : Array(9).fill("PASS"));
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${outcomes.length-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
