import {readPortalSource} from "../../../build/roku-only/node/portal_source_locator.mjs";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green"].includes(phase));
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
  ['CreateObject("roMessagePort")', "{}"],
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
const support = here("TransportFixture.brs").split("sub Main()")[0]
  .replace('response:"{}"', 'response:"{""returnCode"":0}"');
const temp = mkdtempSync(join(tmpdir(), "xpr-portal-terminal-"));
try {
  const file = join(temp, "probe.brs");
  writeFileSync(file, [body, responsePolicy, attemptBudget, requestCandidates, support, here("TerminalStatusFixture.brs"), here("../check_value.brs")].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", temp, file], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((entry) => entry[1]);
  const expected = Array(9).fill("PASS");
  if (phase === "red") expected[1] = expected[4] = "FAIL";
  assert.deepEqual(outcomes, expected);
  console.log(`SUMMARY ${phase} ${outcomes.filter((status) => status === "PASS").length}/9`);
} finally {
  rmSync(temp, {recursive: true, force: true});
}
