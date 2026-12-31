import {sceneMember} from "../../build/roku-only/node/scene_source_locator.mjs";
/** Ejecuta las etapas de activación productivas con un Portal y nodos dobles. */
import assert from "node:assert/strict";
import { runDirectedBrs } from "../../build/roku-only/node/directed_brs.mjs";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const [interpreter, sourceRoot, phase] = process.argv.slice(2);
assert.ok(["red", "green"].includes(phase));
const scene = readFileSync(sceneMember(sourceRoot,"MainScene.brs"), "utf8");
const utilities = readFileSync(join(sourceRoot, "source", "ChannelUtilities.brs"), "utf8");
const extract = (body, kind, name) =>
  body.match(new RegExp("^" + kind + " " + name + "\\([^\\r\\n]*\\)[\\s\\S]*?^end " + kind, "m"))?.[0];
const steps = ["OnRenewActive"];
if (scene.includes("sub RetireOwnedPlaybackContext(")) steps.push("RetireOwnedPlaybackContext");
const bodies = [...steps.map((name) => extract(scene, "sub", name)),
  ...["IsValidStr", "SafeStr"].map((name) => extract(utilities, "function", name))];
assert.ok(bodies.every(Boolean));
if (scene.includes("BuildVerifiedWatchScope(")) {
  const context = readFileSync(join(sourceRoot, "source", "WatchPersistence", "WatchPersistenceContext.brs"), "utf8");
  // El caso de propiedad no afirma identidad del proveedor ni usa criptografía nativa.
  bodies.push(context.replace(/^function WatchScopeDigest\([^\n]*\n[\s\S]*?^end function/m,
    "function WatchScopeDigest(pair as String) as Dynamic\nreturn invalid\nend function"));
}
const root = mkdtempSync(join(tmpdir(), "xpr-portal-activation-owner-"));
try {
  const script = join(root, "Test.brs");
  writeFileSync(script, [
    ...bodies,
    ...["PortalActivationOwnerFixture.brs", "check_value.brs"].map((path) =>
      readFileSync(new URL(path, import.meta.url), "utf8")),
  ].join("\n"));
  const result = runDirectedBrs(interpreter, ["-r", root, script], { encoding: "utf8", timeout: 15000 });
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((outcome) => outcome[1]);
  const expected = phase === "red" ? ["PASS", "FAIL", "PASS", "PASS", "FAIL", "PASS"] : Array(6).fill("PASS");
  assert.deepEqual(outcomes, expected);
  assert.match(result.stdout, new RegExp("^FAILURES=\\s*" + (phase === "red" ? "2" : "0") + "\\s*$", "m"));
} finally {
  rmSync(root, { recursive: true, force: true });
}
