/** Valida contrato de resolución con dominios exclusivamente sintéticos. */
import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [interpreter, file] = process.argv.slice(2);
const source = readFileSync(file, "utf8");
const names = ["Api_PortalInventory", "Api_PortalHosts", "Api_NormalizePortalHost",
  "Api_BuildPortalUrls", "Api_HostFromUrl", "Api_BasePathOf"];
const bodies = names.map((name) => {
  const found = [...source.matchAll(new RegExp("^function " + name + "\\([^\\n]*\\n[\\s\\S]*?^end function\\r?$", "gm"))];
  assert.equal(found.length, 1, name);
  return found[0][0];
});
const inventoryRows = [...bodies[0].matchAll(/\{host:"([^"]+)", source:"([^"]+)", role:"([^"]+)", disposition:"([^"]+)"\}/g)];
assert.equal(inventoryRows.length, 12, "Documentary inventory cardinality");
assert.equal(new Set(inventoryRows.map((row) => row[1])).size, 12, "Documentary host identity");
assert.equal(inventoryRows.filter((row) => row[4] === "candidate_only").length, 2, "Documentary candidate cardinality");
const defaultOrder = inventoryRows.filter((row) => row[4] === "deployed_default").map((row) => row[1]);
assert.equal(defaultOrder.length, 10, "Authorized fallback cardinality");
console.log("Authorized default order SHA-256: " + createHash("sha256").update(JSON.stringify(defaultOrder)).digest("hex"));

let alias = 0;
bodies[0] = bodies[0].replace(/host:"[^"]+"/g, () => 'host:"fixture-' + (++alias) + '.invalid"');
assert.equal(alias, 12);
const tests = new URL("../../../tests/roku/", import.meta.url);
const read = (name) => readFileSync(new URL(name, tests), "utf8");
const lab = mkdtempSync(join(tmpdir(), "xpr-portal-inventory-boundary-"));
try {
  writeFileSync(join(lab, "manifest"), "title=Synthetic Portal routing\nmajor_version=1\n");
  const file = join(lab, "Probe.brs");
  writeFileSync(file, [...bodies, read("PortalInventoryBoundaryTests.brs"), read("check_value.brs")].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", lab, file], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  const rows = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((row) => row[1]);
  assert.deepEqual(rows, Array(6).fill("PASS"));
  assert.match(result.stdout, /^FAILURES=\s*0\s*$/m);
  console.log(result.stdout.trim());
} finally {
  rmSync(lab, {recursive:true, force:true});
}
