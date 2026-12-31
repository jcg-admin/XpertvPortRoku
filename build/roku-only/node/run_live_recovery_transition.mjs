import {addLivePreviewOwnerFixture} from "./live_preview_owner_fixture.mjs";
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

const [source, brs, mode = "green"] = process.argv.slice(2);
assert.ok(["green", "observer", "direct-red", "direct-green"].includes(mode));
assert.ok(source && brs, "Usage: node run_live_recovery_transition.mjs SOURCE BRS");
const home = readFileSync(join(source, "components/HomeScreen/HomeScreen.brs"), "utf8");
const recovery = readFileSync(join(source, "components/HomeScreen/LivePlaybackRecovery.brs"), "utf8");
const utilities = readFileSync(join(source, "source/ChannelUtilities.brs"), "utf8");
const parts = [
  ...["RecoveryKey", "RecoveryEligible", "OnRecoveryTransition", "RecoveryOwnerRow"].filter(name=>recovery.includes(name+"(")).map((name) => routine(recovery, name)),
  ...["LiveStableId", "IsLocked"]
    .map((name) => routine(home, name)),
  ...["SafeStr", "IsValidStr"].map((name) => routine(utilities, name)),
  readFileSync(new URL("LiveRecoveryTransitionFixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"),
];
parts.push("function CheckDirectRecovery() as Boolean\nreturn "+mode.startsWith("direct-")+"\nend function");
parts.push("function CheckLiveDiagnostic() as Boolean\nreturn " + (mode === "direct-green") + "\nend function");
parts.push("function CheckRecoveryOwner() as Boolean\nreturn " + (mode === "direct-green") + "\nend function");
parts.push("function CheckRecoveryObserver() as Boolean\nreturn " + (mode === "observer") + "\nend function");
if (mode === "observer") {
  parts.push(routine(recovery, "RecoveryQueue").replace('CreateObject("roSGNode", "Timer")', "MakeRejectedRecoveryTimer()"));
}
if (recovery.includes("sub CompleteLiveRecoveryFailure(")) {
  for (const name of ["StopRecoveryTimers", "CompleteLiveRecoveryFailure", "GetRecentLiveDiagnostic"].filter(n=>recovery.includes(n+"("))) parts.push(routine(recovery, name));
}
const dir = mkdtempSync(join(tmpdir(), "xpr-live-recovery-transition-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));addLivePreviewOwnerFixture(program);
  const result = spawnSync(resolve(brs), ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  assert.deepEqual(outcomes,mode==="direct-red"?[...Array(8).fill("PASS"),"FAIL","FAIL","FAIL"]:Array(mode === "observer" ? 10 : mode==="direct-green"?23:8).fill("PASS"));
  assert.match(result.stdout, mode==="direct-red"?/FAILURES= 3\s*$/:/FAILURES= 0\s*$/);
  console.log("SUMMARY " + outcomes.filter(row=>row==="PASS").length + " PASS " + outcomes.filter(row=>row==="FAIL").length + " FAIL");
} finally {
  rmSync(dir, {recursive: true, force: true});
}
