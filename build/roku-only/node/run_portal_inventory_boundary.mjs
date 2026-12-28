/** Valida contrato de resolución con dominios exclusivamente sintéticos. */
import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";

const [interpreter, file, phase = "green"] = process.argv.slice(2);
assert.ok(["green", "scheme-red", "scheme-green"].includes(phase));
const schemeCases = phase.startsWith("scheme-");
const supplied = readFileSync(file, "utf8");
const source = /^function Api_BuildPortalUrls\(/m.test(supplied)
  ? supplied
  : readFileSync(join(dirname(file), "PortalRouting.brs"), "utf8");
const names = ["Api_DefaultPortalHosts", "Api_PortalHosts", "Api_NormalizePortalHost",
  "Api_BuildPortalUrls", "Api_HostFromUrl", "Api_BasePathOf"];
if (source.includes("function Api_RemovePortalUrlScheme(")) names.push("Api_RemovePortalUrlScheme");
if (source.includes("function Api_PlanPortalUrls(")) names.push("Api_PlanPortalUrls");
const bodies = names.map((name) => {
  const found = [...source.matchAll(new RegExp("^function " + name + "\\([^\\n]*\\n[\\s\\S]*?^end function\\r?$", "gm"))];
  assert.equal(found.length, 1, name);
  return found[0][0];
});
const docPath = new URL("../../../doc/engineering/portal-host-inventory.json", import.meta.url);
const inventory = JSON.parse(readFileSync(docPath, "utf8"));
assert.equal(inventory.length, 12, "Documentary inventory cardinality");
assert.equal(new Set(inventory.map((row) => row.host)).size, 12, "Documentary host identity");
assert.ok(inventory.every((row) => row.qualification === "not_verified"),
  "Inventory entries must not imply native provider qualification");
assert.equal(inventory.filter((row) => row.disposition === "candidate_only" &&
  row.role === "portal_core" && row.source === "windows_reference").length, 2, "Documentary candidate cardinality");
const docDefaults = inventory.filter((row) => row.disposition === "deployed_default" &&
  row.role === "portal_core" && row.source === "roku_existing").map((row) => row.host);
const defaultOrder = [...bodies[0].matchAll(/^\s*"([a-z0-9.-]+)"\s*$/gm)].map((row) => row[1]);
assert.equal(defaultOrder.length, 10, "Authorized fallback cardinality");
const digest = (hosts) => createHash("sha256").update(JSON.stringify(hosts)).digest("hex");
const expectedOrder = "dea0534a2c452db43ba089b0a8e0218589a57e95422c2f122b59daf905655681";
assert.equal(digest(defaultOrder), expectedOrder, "Runtime fallback order changed");
assert.equal(digest(docDefaults), expectedOrder, "Documentary fallback order changed");
console.log("Authorized default order SHA-256: " + expectedOrder);

let alias = 0;
bodies[0] = bodies[0].replace(/^(\s*)"[a-z0-9.-]+"(\s*)$/gm,
  (_row, indent, whitespace) => indent + '"fixture-' + (++alias) + '.invalid"' + whitespace);
assert.equal(alias, 10);
const tests = new URL("../../../tests/roku/", import.meta.url);
const read = (name) => readFileSync(new URL(name, tests), "utf8");
const lab = mkdtempSync(join(tmpdir(), "xpr-portal-inventory-boundary-"));
try {
  writeFileSync(join(lab, "manifest"), "title=Synthetic Portal routing\nmajor_version=1\n");
  const file = join(lab, "Probe.brs");
  const fixture = read("PortalInventoryBoundaryTests.brs").replace("m.failures = 0", "m.failures = 0\n    m.checkBaseScheme = " + schemeCases);
  writeFileSync(file, [...bodies, fixture, read("check_value.brs")].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", lab, file], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  const rows = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((row) => row[1]);
  const expected = Array(6).fill("PASS");
  if (schemeCases) expected.push(...Array(5).fill(phase === "scheme-red" ? "FAIL" : "PASS"));
  assert.deepEqual(rows, expected);
  assert.match(result.stdout, new RegExp("^FAILURES=\\s*" + (phase === "scheme-red" ? "5" : "0") + "\\s*$", "m"));
  console.log(result.stdout.trim());
} finally {
  rmSync(lab, {recursive:true, force:true});
}
