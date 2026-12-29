import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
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
assert.ok(source && brs && ["red-transaction", "red-retry-scope", "green", "handoff", "red-context", "context", "state-rejection-red", "state-rejection-green"].includes(phase));
const read = (path) => readFileSync(join(source, path), "utf8");
const player = read("components/VideoPlayer/VideoPlayer.brs");
const launch = routine(player, "PlayUrl");
const playWrite = 'm.video.control = "play"';
assert.equal(launch.split(playWrite).length, 2);
const stateRejection = phase.startsWith("state-rejection-");
const parts = [launch.replace(playWrite, "RecordPlayWrite()\n    " + playWrite)];
parts.push(`function CheckStateObserverRejection() as Boolean\nreturn ${stateRejection}\nend function`);
parts.push(`function CheckRendererHandoff() as Boolean\nreturn ${phase === "handoff"}\nend function`);
parts.push(`function CheckQueuedNoticeContext() as Boolean\nreturn ${phase.endsWith("context")}\nend function`);
parts.push(`function CheckContextRegistrationFallback() as Boolean\nreturn ${phase === "context"}\nend function`);
if (phase === "handoff" || phase.endsWith("context")) parts.push(routine(player, "OnVideoState"));
else parts.push("sub OnVideoState(event as Object)\nend sub");
parts.push(routine(player, "ObserveVideoRenderer"), routine(player, "RenewTerminalVodRenderer")
  .replace('CreateObject("roSGNode", "Video")', 'CreateFixtureRenderer()'));
parts.push(routine(read("source/ChannelUtilities.brs"), "SafeStr"),
  readFileSync(new URL("TerminalVideoRenewalFixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"),
);
const dir = mkdtempSync(join(tmpdir(), "xpr-vod-progress-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const expected = [...Array(8).fill("PASS"),
    phase === "red-transaction" ? "FAIL" : "PASS", "PASS",
    ...Array(3).fill(phase === "red-transaction" || phase === "red-retry-scope" ? "FAIL" : "PASS")];
  if (phase === "handoff") expected.push(...Array(4).fill("PASS"));
  if (phase.endsWith("context")) expected.push(phase === "red-context" ? "FAIL" : "PASS", phase === "red-context" ? "FAIL" : "PASS", "PASS");
  if (phase === "context") expected.push(...Array(3).fill("PASS"));
  if (stateRejection) expected.push(phase.endsWith("-red") ? "FAIL" : "PASS", "PASS");
  const fails = expected.filter((mark) => mark === "FAIL").length;
  assert.deepEqual(outcomes, expected);
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${expected.length-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
