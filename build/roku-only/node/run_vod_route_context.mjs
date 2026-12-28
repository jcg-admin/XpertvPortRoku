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
assert.ok(source && brs && ["green", "index-red", "producer", "failed-red", "handoff-red", "budget-red", "budget-green", "budget-remainder", "empty-red", "empty-green", "explicit-rejection-green", "observed-format-green", "route-red", "route-green", "manifest-retry-red", "manifest-retry-green"].includes(phase),
  "Usage: node run_vod_route_context.mjs SOURCE BRS green|index-red|producer");
const read = (...names) => {
  const available = names.map((name) => join(source, name)).filter(existsSync);
  assert.equal(available.length, 1, "Missing or ambiguous source: " + names.join(", "));
  return readFileSync(available[0], "utf8");
};
const path = join(source, "components/VideoPlayer/vod/VodSourceProbe.brs");
const probe = existsSync(path) ? readFileSync(path, "utf8") : read("components/VideoPlayer/VideoPlayer.brs");
const budget = phase.startsWith("budget-");
const producer = phase === "producer" || budget;
const parts = producer
  ? [routine(read("components/VideoPlayer/vod/VodProbeTask.brs"), "Probe").replace('CreateObject("roTimespan")', budget ? "FixtureTimeSpan()" : 'CreateObject("roTimespan")')]
  : [routine(probe, "OnVodHostPicked"), routine(probe, "PlayVodUrlAt")];
const route = phase.startsWith("route-");
if (!producer) parts.push(`function CheckPerRouteHandoff() as Boolean\nreturn ${route}\nend function`);
const manifestRetry = phase.startsWith("manifest-retry-");
if (!producer) parts.push(`function CheckRouteEvidenceIdentity() as Boolean\nreturn ${phase === "manifest-retry-green"}\nend function`);
if (!producer) parts.push(`function CheckManifestRetry() as Boolean\nreturn ${manifestRetry}\nend function`);
const rejected = phase === "explicit-rejection-green";
const observed = phase === "observed-format-green";
const empty = phase.startsWith("empty-") || rejected;
if (!producer) parts.push(`function CheckEmptyOwnedRoute() as Boolean\nreturn ${empty}\nend function`);
if (!producer) parts.push(`function CheckExplicitRejection() as Boolean\nreturn ${rejected}\nend function`);
if (!producer) parts.push(`function CheckObservedRouteFormat() as Boolean\nreturn ${observed}\nend function`);
if (!producer && probe.includes("StreamFormatForUrl(")) {
  parts.push(routine(read("components/VideoPlayer/VideoPlayer.brs"), "StreamFormatForUrl"));
}
if (budget) parts.push(`function CheckReducedProbeBudget() as Boolean\nreturn ${phase === "budget-remainder"}\nend function`);
const fixture = budget ? "VodProbeBudgetFixture.brs" : producer ? "VodProbeSelectionFixture.brs" : "VodRouteContextFixture.brs";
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
  const expected = phase === "index-red" ? [...Array(8).fill("PASS"),"FAIL","PASS","FAIL"] : Array(producer ? 3 : 11).fill("PASS");
  if (budget) expected.splice(0, 3, ...(phase === "budget-red" ? ["FAIL", "PASS", "PASS"] : Array(3).fill("PASS")));
  if (phase === "budget-remainder") expected.push("PASS", "PASS");
  if (!producer) {
    expected.push(phase === "failed-red" ? "FAIL" : "PASS");
    expected.push(...Array(2).fill(phase === "handoff-red" ? "FAIL" : "PASS"));
  }
  if (empty) expected.push(phase === "empty-red" ? "FAIL" : "PASS", "PASS", "PASS");
  if (rejected) expected.push("PASS", "PASS");
  if (observed) expected.push("PASS", "PASS", "PASS", "PASS");
  if (route) expected.push(...(phase === "route-red" ? ["FAIL", "FAIL", "PASS", "PASS"] : Array(4).fill("PASS")));
  if (manifestRetry) expected.push(...(phase === "manifest-retry-red" ? ["PASS","FAIL","PASS","PASS"] : Array(4).fill("PASS")));
  if (phase === "manifest-retry-green") expected.push(...Array(4).fill("PASS"));
  assert.deepEqual(outcomes, expected);
  const fails = expected.filter((status) => status === "FAIL").length;
  assert.equal(result.stdout.trim().split(/\r?\n/).at(-1), "FAILURES= " + fails);
  console.log("SUMMARY " + phase + " " + (expected.length-fails) + " PASS " + fails + " FAIL");
} finally {
  rmSync(dir, {recursive: true, force: true});
}
