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
assert.ok(source && brs && ["red", "red-promotion", "red-content", "red-cold-alternate", "red-pending", "pending", "red-consume", "green-consume", "red-relative-refresh", "green-relative-refresh", "green-warm-primary", "red-primary-native", "green-primary-native", "green-primary-exhaustion", "red-long-alternate", "green-long-alternate", "red-cold-master", "green-cold-master", "green", "red-warm-container", "green-warm-container"].includes(phase),
  "Usage: node run_live_current_error.mjs SOURCE BRS red|green");
const read = (...names) => {
  const available = names.map((name) => join(source, name)).filter(existsSync);
  assert.equal(available.length, 1, "Missing or ambiguous source: " + names.join(", "));
  return readFileSync(available[0], "utf8");
};
const player = read("components/VideoPlayer/VideoPlayer.brs");
const projectionPath = join(source, "components/VideoPlayer/PlaybackStatusProjection.brs");
const projection = existsSync(projectionPath) ? readFileSync(projectionPath, "utf8") : player;
const watchdogPath = join(source, "components/VideoPlayer/vod/VodPlaybackWatchdog.brs");
const watchdog = existsSync(watchdogPath) ? readFileSync(watchdogPath, "utf8") : player;
const trans = read("components/VideoPlayer/hls/LiveManifestTransport.brs");
const consume = phase.endsWith("consume");
const relativeRefresh = phase.endsWith("relative-refresh");
const warmPrimary = phase === "green-warm-primary";
const primaryNative = phase.endsWith("primary-native");
const primaryExhaustion = phase === "green-primary-exhaustion";
const longAlternate = phase.endsWith("long-alternate");
const coldMaster = phase.endsWith("cold-master");
const containerChange = phase.endsWith("warm-container");
const parts = [`function CheckWarmContainerChange() as Boolean\nreturn ${containerChange}\nend function`,`function CheckColdMaster() as Boolean\nreturn ${coldMaster}\nend function`, `function CheckLongAlternate() as Boolean\nreturn ${longAlternate}\nend function`, `function CheckPrimaryExhaustion() as Boolean\nreturn ${primaryExhaustion}\nend function`, `function CheckWarmPrimaryNative() as Boolean\nreturn ${primaryNative}\nend function`, `function CheckWarmPrimary() as Boolean\nreturn ${warmPrimary}\nend function`, `function CheckWarmRelativeRefresh() as Boolean\nreturn ${relativeRefresh}\nend function`, `function CheckColdQueueConsumption() as Boolean\nreturn ${consume}\nend function`, `function CheckPendingNativeHandoff() as Boolean\nreturn ${phase.endsWith("pending")}\nend function`, routine(player, "OnVideoState"), routine(trans, "OnProxyError"), routine(trans, "RetireProxyForVod"), routine(projection, "SetPlaybackUiState"),
  ...(projection.includes("sub RefreshPlaybackForeground(") ? [routine(projection, "RefreshPlaybackForeground")] : []),
  readFileSync(new URL("WarmLiveTerminalFixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8")];
if (trans.includes("function LiveProxyPlaybackUrl(")) parts.push(routine(trans, "LiveProxyPlaybackUrl"));
if (watchdog.includes("sub OnVodWatchdog(")) {
  parts.push(...["ArmVodWatchdog", "RetireVodWatchdog", "OnVodWatchdog"].map((name) => routine(watchdog, name)));
}
const proxy = read("components/VideoPlayer/hls/ManifestProxy.brs");
parts.push(...["ServeOne", "AccumulateAndBuild", "IngestManifest", "IsSegmentLine", "AddSeg", "SegKey", "IsHlsMasterPlaylist", "HlsSafeRangeInteger"].map(name => routine(proxy, name)));
parts.push(read("source/ManifestWindowLayout.brs"), read("source/ManifestProxyEndpoint.brs"));
const dir = mkdtempSync(join(tmpdir(), "xpr-playing-notice-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const expected = Array(40).fill("PASS");
  if (phase === "red") expected[2] = expected[3] = "FAIL";
  if (phase === "red-promotion") expected[20] = expected[21] = "FAIL";
  if (phase === "red-content") expected[26] = expected[27] = "FAIL";
  if (phase === "red-cold-alternate") expected[36] = expected[38] = "FAIL";
  if (phase.endsWith("pending")) expected.splice(37, 0, phase === "red-pending" ? "FAIL" : "PASS");
  if (phase === "red-pending") expected[39] = "FAIL";
  if (consume) expected.push(...(phase === "red-consume" ? ["FAIL", "FAIL"] : ["PASS", "PASS"]), ...Array(3).fill("PASS"));
  if (relativeRefresh) expected.splice(36, 0, "PASS", ...(phase === "red-relative-refresh" ? Array(3).fill("FAIL") : Array(3).fill("PASS")), "PASS", "PASS");
  if (warmPrimary) expected.push(...Array(6).fill("PASS"));
  if (primaryNative) expected.push("PASS", ...Array(3).fill(phase === "red-primary-native" ? "FAIL" : "PASS"));
  if (primaryExhaustion) expected.push(...Array(7).fill("PASS"));
  if (longAlternate) expected.push(...Array(4).fill(phase === "red-long-alternate" ? "FAIL" : "PASS"));
  if (coldMaster) expected.push(...Array(2).fill(phase === "red-cold-master" ? "FAIL" : "PASS"), "PASS");
  if (containerChange) expected.push(...(phase === "red-warm-container" ? ["FAIL","PASS","FAIL","PASS"] : Array(4).fill("PASS")));
  const fails = expected.filter((outcome) => outcome === "FAIL").length;
  assert.deepEqual(outcomes, expected);
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${expected.length-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
