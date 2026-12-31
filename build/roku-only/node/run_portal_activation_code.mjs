import {sceneMember} from "./scene_source_locator.mjs";
/** Ejecuta las etapas de activación productivas con un Portal y nodos dobles. */
import assert from "node:assert/strict";
import {createHash} from "node:crypto";
import { runDirectedBrs } from "./directed_brs.mjs";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const [interpreter, sourceRoot, phase] = process.argv.slice(2);
assert.ok(["red", "storage-red", "green"].includes(phase));
const scene = readFileSync(sceneMember(sourceRoot,"MainScene.brs"), "utf8");
const utilities = readFileSync(join(sourceRoot, "source", "ChannelUtilities.brs"), "utf8");
const extract = (body, kind, name) =>
  body.match(new RegExp("^" + kind + " " + name + "\\([^\\r\\n]*\\)[\\s\\S]*?^end " + kind, "m"))?.[0];
const steps = ["RegisterAccount", "OnRenewSnToken", "OnRenewActive"];
if (scene.includes("sub RetireOwnedPlaybackContext(")) steps.push("RetireOwnedPlaybackContext");
const bodies = [...steps.map((name) => extract(scene, "sub", name)),
  ...["IsValidStr", "SafeStr"].map((name) => extract(utilities, "function", name))];
assert.ok(bodies.every(Boolean));
const scopeEnabled=scene.includes("BuildVerifiedWatchScope(");
let bindingEnabled=false;
if (scopeEnabled) {
  const context=readFileSync(join(sourceRoot,"source","WatchPersistence","WatchPersistenceContext.brs"),"utf8");
  bindingEnabled=context.includes("function WatchMigrationBinding(");
  const pairs=["watch-local-v1:11:direct-code","watch-local-v1:6:masnew","watch-v1:11:direct-code3:old"];
  const hash=pair=>"v1:"+createHash("sha256").update(pair).digest("hex");
  pairs.push("watch-migration-v1:"+hash(pairs[0])+":"+hash(pairs[2]));
  const branches=pairs.map(pair=>`if pair = "${pair}" then return "v1:${createHash("sha256").update(pair).digest("hex")}"`);
  bodies.push(context.replaceAll('CreateObject("roRegistrySection", "jglcustoms")',"FixtureMigrationRegistry()").replace(/^function WatchScopeDigest\([^\n]*\n[\s\S]*?^end function/m,
    `function WatchScopeDigest(pair as String) as Dynamic
    ${branches.join("\n")}
    return invalid
end function`));
}
bodies.push(`function CheckMigrationBinding() as Boolean
return ${bindingEnabled}
end function`);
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
  if (phase === "storage-red") {
    const marks = [...result.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)];
    assert.equal(marks.length,17);
    assert.deepEqual(marks.filter(([,state])=>state==="FAIL").map(([, ,row])=>JSON.parse(row).label),[
      "Rejected technical session save cannot advance Home",
      "Rejected session storage must not migrate watch rows",
      "Rejected activation keeps previous technical session",
      "Unavailable technical identity prevents activation transport",
    ]);
  } else {
    const expected = phase === "red" ? ["PASS", "PASS", "FAIL", "FAIL", "PASS", "PASS", "FAIL", "FAIL"] : Array(bindingEnabled?21:scopeEnabled?15:8).fill("PASS");
    assert.deepEqual(outcomes, expected);
    assert.match(result.stdout, new RegExp("^FAILURES=\\s*" + (phase === "red" ? "4" : "0") + "\\s*$", "m"));
  }
} finally {
  rmSync(root, { recursive: true, force: true });
}
