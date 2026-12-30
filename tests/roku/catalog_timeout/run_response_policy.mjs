import {readPortalSource} from "../../../build/roku-only/node/portal_source_locator.mjs";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "allowlist-red", "boundary-red", "boundary-green"].includes(phase));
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
const boundary = phase.startsWith("boundary-");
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
  .replace('response:"{}"', "response:m.responses[ix]")
  .replace("if n = 0 then return invalid", "if n = 0 then return invalid\n    if n = -999 then return {}");
const temp = mkdtempSync(join(tmpdir(), "xpr-portal-terminal-"));
try {
  const file = join(temp, "probe.brs");
  const fixture = here(boundary ? "TransportBoundaryFixture.brs" : "ResponsePolicyFixture.brs")
    .replace("    m.failures = 0", "    m.failures = 0\n    m.checkAccessRejections = " + (phase === "green"));
  const source = phase === "boundary-red" ? fixture.replace("    CheckCompletedHttpBoundaries()\n", "") : fixture;
  writeFileSync(file, [body, responsePolicy, attemptBudget, requestCandidates, support, source, here("../check_value.brs")].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", temp, file], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  if (phase === "red" || phase === "boundary-red") assert.equal(result.stderr, "");
  else if (boundary) assert.equal(result.stderr, "BRIGHTSCRIPT: ERROR: ParseJSON: Data is empty\n");
  else assert.match(result.stderr, /^BRIGHTSCRIPT: ERROR: ParseJSON: [^\n]+\n$/);
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((entry) => entry[1]);
  const expected = Array(boundary ? (phase === "boundary-red" ? 7 : 13) : (phase === "green" ? 26 : 18)).fill("PASS");
  if (phase === "red") expected[0] = expected[2] = expected[4] = expected[5] = expected[11] = "FAIL";
  if (phase === "allowlist-red") expected[16] = "FAIL";
  if (phase === "boundary-red") expected[0] = expected[2] = expected[3] = expected[4] = "FAIL";
  assert.deepEqual(outcomes, expected);
  console.log("SUMMARY " + phase + " " + outcomes.filter((status) => status === "PASS").length + "/" + expected.length);
} finally {
  rmSync(temp, {recursive: true, force: true});
}
