/** Comprueba la persistencia de preferencia con un registro sintético. */
import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";

const [brs, path] = process.argv.slice(2);
const source = readFileSync(path, "utf8");
const bodies = ["Api_NormalizePortalHost", "Api_PreferredPortalHost",
  "Api_SavePreferredPortalHost", "Api_ClearPreferredPortalHost", "Api_PortalHosts",
  "Api_RemovePortalUrlScheme", "Api_HostFromUrl", "Api_BasePathOf",
  "Api_BuildPortalUrls", "Api_PlanPortalUrls"].map((name) => {
  const code = source.match(new RegExp("^(function|sub) " + name +
    "\\([^\\n]*\\n[\\s\\S]*?^end \\1\\r?$", "m"))?.[0];
  assert.ok(code, name);
  return code.replace('CreateObject("roRegistrySection", "xuper_prefs")', "FixtureRegistry()");
});
const read = (name) => readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8");
const dir = mkdtempSync(join(tmpdir(), "xpr-portal-registry-"));
try {
  const probe = join(dir, "Probe.brs");
  writeFileSync(probe, [...bodies, read("PortalPreferenceRegistryTests.brs"), read("check_value.brs")].join("\n"));
  const run = spawnSync(resolve(brs), ["-r", dir, probe], {encoding:"utf8", timeout:15000});
  assert.ifError(run.error);
  assert.equal(run.status, 0, run.stderr);
  assert.equal(run.stderr, "");
  process.stdout.write(run.stdout);
  assert.equal([...run.stdout.matchAll(/^PASS \{/gm)].length, 10);
  assert.match(run.stdout, /^FAILURES=\s*0\s*$/m);
} finally {
  rmSync(dir, {recursive:true, force:true});
}
