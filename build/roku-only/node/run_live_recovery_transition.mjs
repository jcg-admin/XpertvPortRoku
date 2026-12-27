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

const [source, brs] = process.argv.slice(2);
assert.ok(source && brs, "Usage: node run_live_recovery_transition.mjs SOURCE BRS");
const home = readFileSync(join(source, "components/HomeScreen.brs"), "utf8");
const recovery = readFileSync(join(source, "components/LivePlaybackRecovery.brs"), "utf8");
const utilities = readFileSync(join(source, "source/ChannelUtilities.brs"), "utf8");
const parts = [
  ...["RecoveryKey", "RecoveryEligible", "OnRecoveryTransition"].map((name) => routine(recovery, name)),
  ...["LiveStableId", "IsLocked"]
    .map((name) => routine(home, name)),
  ...["SafeStr", "IsValidStr"].map((name) => routine(utilities, name)),
  readFileSync(new URL("LiveRecoveryTransitionFixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"),
];
const dir = mkdtempSync(join(tmpdir(), "xpr-live-recovery-transition-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  assert.deepEqual(outcomes, Array(8).fill("PASS"));
  assert.match(result.stdout, /FAILURES= 0\s*$/);
  console.log("SUMMARY 8 PASS 0 FAIL");
} finally {
  rmSync(dir, {recursive: true, force: true});
}
