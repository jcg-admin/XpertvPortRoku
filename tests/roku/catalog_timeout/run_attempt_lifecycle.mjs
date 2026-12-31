import {readPortalSource} from "../../../build/roku-only/node/portal_source_locator.mjs";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["characterize", "retired-port", "allocation"].includes(phase));
const allocation = phase === "allocation";
const retired = phase === "retired-port";
const here = (name) => readFileSync(new URL(name, import.meta.url), "utf8");
const task = readPortalSource(source, "PortalRequestTask.brs");
let body = task.match(/^sub PortalRequestTask\(\)[\s\S]*?^end sub\r?$/m)[0];
if (body.includes("RunPortalTransferAttempt(")) {
  const attempt = task.match(/^function RunPortalTransferAttempt\([^\n]*\n[\s\S]*?^end function\r?$/m);
  assert.ok(attempt, "Missing Portal attempt lifecycle");
  body += "\n" + attempt[0];
}
for (const [before, after] of [
  ['CreateObject("roUrlTransfer")', "SyntheticTransfer()"],
  ['CreateObject("roMessagePort")', retired || allocation ? "SyntheticPort()" : "{}"],
  ["wait(timeoutMs, port)", "WaitControlled(timeoutMs, port)"],
  ['type(msg) <> "roUrlEvent"', "msg.syntheticUrlEvent <> true"],
]) {
  assert.equal(body.split(before).length, 2, before);
  body = body.replace(before, after);
}
const responsePolicy = body.includes("ClassifyPortalEnvelope(")
  ? readPortalSource(source, "PortalResponsePolicy.brs")
  : "";
const attemptBudget = body.includes("PlanPortalAttemptBudget(")
  ? readPortalSource(source, "PortalAttemptBudget.brs")
  : "";
const requestCandidates = body.includes("ReadPortalRequestCandidates(")
  ? readPortalSource(source, "PortalRequestCandidates.brs")
  : "";
let support = here("TransportFixture.brs").split("sub Main()")[0]
  .replace("m.started = true\n    return true", "m.started = m.shouldStart\n    return m.shouldStart")
  .replace("started:false, cancelled:false", "started:false, cancelled:false, shouldStart:m.sent.Count() >= m.rejectCount")
  .replace('response:"{}"', "response:m.responses[ix]")
  .replace("if n = 0 then return invalid", "if n = 0 then return invalid\n    if n = -999 then return {}");
if (retired) {
  support = support.replace("SetMessagePort:noop_object", "SetMessagePort:AttachPort")
    .replace("m.cancelled = true", 'm.cancelled = true\n    m.port.pending.Push(PortalEvent(200, "retired", [], m.identity))')
    .replace(/^function WaitControlled\([^\n]+\n[\s\S]*?^end function/m, "");
}
if (allocation) {
  support = support.replace("function SyntheticTransfer() as Object", "function SyntheticTransfer() as Dynamic\n    m.allocations = m.allocations + 1\n    if m.unavailable = \"transfer\" then return invalid");
}
const temp = mkdtempSync(join(tmpdir(), "xpr-portal-terminal-"));
try {
  const file = join(temp, "probe.brs");
  writeFileSync(file, [body, responsePolicy, attemptBudget, requestCandidates, support, here(retired ? "RetiredPortalPortFixture.brs" : allocation ? "PortalAllocationFixture.brs" : "AttemptLifecycleFixture.brs"), here("../check_value.brs")].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", temp, file], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((entry) => entry[1]);
  const expected = Array(retired ? 6 : allocation ? 4 : 11).fill("PASS");
  assert.deepEqual(outcomes, expected);
  assert.match(result.stdout, /^FAILURES=\s*0\s*$/m);
  console.log("SUMMARY " + phase + " " + outcomes.filter((status) => status === "PASS").length + "/" + expected.length);
} finally {
  rmSync(temp, {recursive: true, force: true});
}
