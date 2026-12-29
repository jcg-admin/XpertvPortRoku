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
assert.ok(source && brs && ["green", "index-red", "producer", "observer-red", "observer-green"].includes(phase),
  "Usage: node run_vod_route_context.mjs SOURCE BRS green|index-red|producer");
const read = (...names) => {
  const available = names.map((name) => join(source, name)).filter(existsSync);
  assert.equal(available.length, 1, "Missing or ambiguous source: " + names.join(", "));
  return readFileSync(available[0], "utf8");
};
const path = join(source, "components/VideoPlayer/vod/VodSourceProbe.brs");
const probe = existsSync(path) ? readFileSync(path, "utf8") : read("components/VideoPlayer/VideoPlayer.brs");
const producer = phase === "producer";
const parts = producer
  ? [routine(read("components/VideoPlayer/vod/VodProbeTask.brs"), "Probe")]
  : [routine(probe, "OnVodHostPicked"), routine(probe, "PlayVodUrlAt")];
if (!producer && probe.includes("StreamFormatForUrl(")) parts.push(routine(read("components/VideoPlayer/VideoPlayer.brs"), "StreamFormatForUrl"));
if (!producer) parts.push(`function CheckVodProbeStartup() as Boolean\nreturn ${phase.startsWith("observer-")}\nend function`);
if (!producer) parts.push(routine(probe, "PlayVodUrl").replace('createObject("roSGNode", "VodProbeTask")', "MakeVodProbeFixture()"));
if (!producer && probe.includes("sub FinishInitialVodProbeDeadline(")) {
  parts.push(routine(probe, "ArmVodAlternateProbeDeadline").replace('CreateObject("roSGNode", "Timer")', "MakeVodProbeDeadlineFixture()"),
    routine(probe, "RetireVodAlternateProbeDeadline"), routine(probe, "FinishInitialVodProbeDeadline"),
    routine(read("components/VideoPlayer/VideoPlayer.brs"), "SetVodPlaybackState"),
    'function MakeVodProbeDeadlineFixture() as Object\nreturn {ObserveField:ObserveVodProbeDeadline, UnobserveField:DetachVodProbeDeadline}\nend function',
    'function ObserveVodProbeDeadline(field as String, callback as String) as Boolean\nreturn field = "fire" and callback = "OnVodAlternateProbeDeadline"\nend function',
    'sub DetachVodProbeDeadline(field as String)\nend sub');
}
const fixture = producer ? "VodProbeSelectionFixture.brs" : "VodDirectProbeRetireFixture.brs";
parts.push(readFileSync(new URL(fixture, import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"));
if (!producer && probe.includes("ResolveVodRouteContext(")) {
  parts.push(read("components/VideoPlayer/vod/VodRouteContext.brs"));
}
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
  const expected = phase === "index-red" ? ["FAIL", "FAIL", "PASS"] : ["PASS", "PASS", "PASS"];
  if (phase.startsWith("observer-")) expected.push(...Array(2).fill(phase === "observer-red" ? "FAIL" : "PASS"), "PASS");
  assert.deepEqual(outcomes, expected);
  const fails = expected.filter((status) => status === "FAIL").length;
  assert.equal(result.stdout.trim().split(/\r?\n/).at(-1), "FAILURES= " + fails);
  console.log("SUMMARY " + phase + " " + (expected.length-fails) + " PASS " + fails + " FAIL");
} finally {
  rmSync(dir, {recursive: true, force: true});
}
