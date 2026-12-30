/** Ejecuta las etapas de activación productivas con un Portal y nodos dobles. */
import assert from "node:assert/strict";
import {createHash} from "node:crypto";
import { runDirectedBrs } from "./directed_brs.mjs";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const [interpreter, sourceRoot, phase] = process.argv.slice(2);
assert.ok(["red", "green"].includes(phase));
const scene = readFileSync(join(sourceRoot, "components", "MainScene.brs"), "utf8");
const utilities = readFileSync(join(sourceRoot, "source", "ChannelUtilities.brs"), "utf8");
const extract = (body, kind, name) =>
  body.match(new RegExp("^" + kind + " " + name + "\\([^\\r\\n]*\\)[\\s\\S]*?^end " + kind, "m"))?.[0];
const steps = ["RegisterAccount", "OnRenewSnToken", "OnRenewActive"];
const bodies = [...steps.map((name) => extract(scene, "sub", name)),
  ...["IsValidStr", "SafeStr"].map((name) => extract(utilities, "function", name))];
assert.ok(bodies.every(Boolean));
const scopeEnabled=scene.includes("BuildVerifiedWatchScope(");
if (scopeEnabled) {
  const context=readFileSync(join(sourceRoot,"source","WatchPersistenceContext.brs"),"utf8");
  const pairs=["watch-local-v1:11:direct-code","watch-local-v1:6:masnew"];
  const branches=pairs.map(pair=>`if pair = "${pair}" then return "v1:${createHash("sha256").update(pair).digest("hex")}"`);
  bodies.push(context.replace(/^function WatchScopeDigest\([^\n]*\n[\s\S]*?^end function/m,
    `function WatchScopeDigest(pair as String) as Dynamic
    ${branches.join("\n")}
    return invalid
end function`));
}
bodies.push(`function CheckActivationWatchScope() as Boolean
return ${scopeEnabled}
end function`);
const root = mkdtempSync(join(tmpdir(), "xpr-portal-activation-"));
try {
  const script = join(root, "Test.brs");
  writeFileSync(script, [
    ...bodies,
    ...["PortalActivationCodeTests.brs", "check_value.brs"].map((path) =>
      readFileSync(new URL("../../../tests/roku/" + path, import.meta.url), "utf8")),
  ].join("\n"));
  const result = runDirectedBrs(interpreter, ["-r", root, script], { encoding: "utf8", timeout: 15000 });
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((outcome) => outcome[1]);
  const expected = phase === "red" ? ["PASS", "PASS", "FAIL", "FAIL", "PASS", "PASS", "FAIL", "FAIL"] : Array(scopeEnabled?11:8).fill("PASS");
  assert.deepEqual(outcomes, expected);
  assert.match(result.stdout, new RegExp("^FAILURES=\\s*" + (phase === "red" ? "4" : "0") + "\\s*$", "m"));
} finally {
  rmSync(root, { recursive: true, force: true });
}
