import {videoBridgeFactory} from "./roku_harness_source.mjs";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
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
assert.ok(source && brs && ["red", "red-exhaustion", "green", "observer-red", "observer-green", "evidence-red", "evidence-green", "watchdog-green"].includes(phase),
  "Usage: node run_vod_fallback_capability.mjs SOURCE BRS red|green");
const read = (...names) => {
  const available = names.map((name) => join(source, name)).filter(existsSync);
  assert.equal(available.length, 1, "Missing or ambiguous source: " + names.join(", "));
  return readFileSync(available[0], "utf8");
};
const path = join(source, "components/VideoPlayer/vod/VodVariantRecovery.brs");
const recovery = existsSync(path) ? readFileSync(path, "utf8") : read("components/VideoPlayer/VideoPlayer.brs");
const watchdog = phase === "watchdog-green";
const parts = [routine(recovery, "TryNextVodVariant").replace('CreateObject("roSGNode", "Timer")', "MakeFallbackFixtureTimer()"), routine(recovery, "OnVodFallbackTimer"),
  routine(read("source/HardwareCapabilities.brs"), "Hardware_CodecSupported"),
  routine(read("source/HardwareCapabilities.brs"), "Hardware_VariantSupported"),
  `function CheckFallbackObserver() as Boolean\nreturn ${phase.startsWith("observer-")}\nend function`,
  `function CheckFallbackEvidence() as Boolean\nreturn ${phase.startsWith("evidence-")}\nend function`,
  readFileSync(new URL("VodFallbackCapabilityFixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8")];
parts.push('function CheckWatchdogFallback() as Boolean\nreturn ' + watchdog + '\nend function');
if (watchdog) {
  const watchdogSource = read("components/VideoPlayer/vod/VodPlaybackWatchdog.brs");
  for (const name of ["OnVodWatchdog", "RetireVodWatchdog"]) {
    parts.push(routine(watchdogSource, name));
  }
}
if (recovery.includes("ClearPlaybackError()")) {
  parts.push(routine(read("components/VideoPlayer/VideoPlayer.brs"), "ClearPlaybackError"));
}
if (recovery.includes("sub RetireVodFallbackTimer(")) parts.push(routine(recovery, "RetireVodFallbackTimer"));
if (recovery.includes("FindNextDirectVodVariant(")) {
  parts.push(routine(read("components/VideoPlayer/vod/VodFallbackSelection.brs"), "FindNextDirectVodVariant"));
}
if (recovery.includes("ReadVideoBridgeHost(")) {
  parts.push(routine(readFileSync(videoBridgeFactory({source}).path, "utf8"), "ReadVideoBridgeHost"));
}
const dir = mkdtempSync(join(tmpdir(), "xpr-vod-fallback-capability-"));
try {
  mkdirSync(join(dir, "components"));
  const program = join(dir, "components", "probe.brs");
  writeFileSync(join(dir, "manifest"), "title=Timer controls\nmajor_version=1\n");
  writeFileSync(join(dir, "components", "WatchFixture.xml"), '<component name="WatchFixture" extends="Group"><script type="text/brightscript" uri="pkg:/components/probe.brs" /></component>');
  const host = join(dir, "host.brs");
  writeFileSync(host, 'sub Main()\nCreateObject("roSGNode", "WatchFixture")\nend sub\n');
  writeFileSync(program, parts.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, host], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const expected = [...Array(3).fill(phase === "red" ? "FAIL" : "PASS"),
    ...Array(7).fill("PASS"), (phase === "green" || watchdog || phase.startsWith("observer-") || phase.startsWith("evidence-")) ? "PASS" : "FAIL", "PASS", "PASS"];
  if (phase.startsWith("observer-")) expected.push(...Array(2).fill(phase === "observer-red" ? "FAIL" : "PASS"), "PASS");
  if (phase.startsWith("evidence-")) expected.push("PASS", "PASS", phase === "evidence-red" ? "FAIL" : "PASS", "PASS");
  if (watchdog) expected.push(...Array(4).fill("PASS"));
  const fails = expected.filter((outcome) => outcome === "FAIL").length;
  assert.deepEqual(outcomes, expected);
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${expected.length-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
