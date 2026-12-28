/** Prueba composición de inventario y rutas sin efectos de red. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";

const [interpreter, path, phase] = process.argv.slice(2);
assert.ok(["red", "green", "null-red"].includes(phase));
const supplied = readFileSync(path, "utf8");
const source = /^function Api_BuildPortalUrls\(/m.test(supplied)
  ? supplied
  : readFileSync(join(dirname(path), "PortalRouting.brs"), "utf8");
const symbols = ["Api_PortalHosts", "Api_BuildPortalUrls", "Api_HostFromUrl", "Api_BasePathOf"];
const hasDefaults = source.includes("function Api_DefaultPortalHosts(");
const hasInventory = source.includes("function Api_PortalInventory(");
if (hasDefaults) symbols.push("Api_DefaultPortalHosts", "Api_NormalizePortalHost");
if (hasInventory) {
  symbols.push("Api_PortalInventory", "Api_NormalizePortalHost");
}
if (source.includes("function Api_RemovePortalUrlScheme(")) symbols.push("Api_RemovePortalUrlScheme");
if (source.includes("function Api_PlanPortalUrls(")) symbols.push("Api_PlanPortalUrls");
const bodies = symbols.map((symbol) => {
  const matches = [...source.matchAll(new RegExp("^function " + symbol + "\\([^\\n]*\\n[\\s\\S]*?^end function\\r?$", "gm"))];
  assert.equal(matches.length, 1, symbol);
  return matches[0][0];
});
const tests = new URL("../../../tests/roku/", import.meta.url);
let fixture = readFileSync(new URL("PortalInventoryTests.brs", tests), "utf8");
if (hasDefaults) {
  const docPath = new URL("../../../doc/engineering/portal-host-inventory.json", import.meta.url);
  const inventory = JSON.parse(readFileSync(docPath, "utf8"));
  const aliases = new Map(inventory.map((row, index) => [row.host, "fixture-" + (index + 1) + ".invalid"]));
  const defaultsIndex = symbols.indexOf("Api_DefaultPortalHosts");
  bodies[defaultsIndex] = bodies[defaultsIndex].replace(/"([a-z0-9.-]+)"/g, (_match, host) => {
    assert.ok(aliases.has(host), "Undocumented runtime default");
    return JSON.stringify(aliases.get(host));
  });
  const rows = inventory.map((row) => "        {host:" + JSON.stringify(aliases.get(row.host))
    + ", disposition:" + JSON.stringify(row.disposition) + "}");
  bodies.push(["function FixtureInventory() as Object", "    return [", ...rows, "    ]", "end function"].join("\n"));
  const candidate = inventory.find((row) => row.disposition === "candidate_only");
  assert.ok(candidate);
  fixture = fixture.replace(JSON.stringify(candidate.host), JSON.stringify(aliases.get(candidate.host)));
} else if (hasInventory) {
  fixture = fixture.replace("FixtureInventory()", "Api_PortalInventory()");
} else {
  bodies.push([
    "function FixtureInventory() as Object",
    "    rows = []",
    "    for each host in Api_PortalHosts()",
    '        rows.Push({host:host, disposition:"deployed_default"})',
    "    end for",
    "    return rows",
    "end function",
  ].join("\n"));
}
const lab = mkdtempSync(join(tmpdir(), "xpr-portal-inventory-"));
try {
  writeFileSync(join(lab, "manifest"), "title=Portal route model\nmajor_version=1\n");
  const entry = join(lab, "Probe.brs");
  writeFileSync(entry, [...bodies, fixture, readFileSync(new URL("check_value.brs", tests), "utf8")].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", lab, entry], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((row) => row[1]);
  assert.equal(outcomes.length, 12);
  const count = outcomes.filter((mark) => mark === "FAIL").length;
  assert.equal(count, phase === "red" ? 11 : phase === "null-red" ? 1 : 0);
  assert.equal([...result.stdout.matchAll(/^FAILURES=\s*(\d+)$/gm)][0]?.[1], String(count));
  console.log("SUMMARY portal_inventory " + (12 - count) + " PASS " + count + " FAIL");
} finally {
  rmSync(lab, {recursive: true, force: true});
}
