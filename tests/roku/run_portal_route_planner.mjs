/** Caracteriza preferencias de rutas con dominios sintéticos. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [brs, file, phase] = process.argv.slice(2);
assert.ok(brs && file && ["red", "green"].includes(phase));
const source = readFileSync(file, "utf8").replace(
    /^function Api_DefaultPortalHosts\([^\n]+\n[\s\S]*?^end function/m,
    'function Api_DefaultPortalHosts() as Object\n    return ["default.invalid"]\nend function');
const projected = source.replace(/^function Api_PreferredPortalHost\([^\n]+\n[\s\S]*?^end function/m, "");
const dir = mkdtempSync(join(tmpdir(), "xpr-route-planner-"));
try {
    const entry = join(dir, "Probe.brs");
    const fixtures = ["PortalRoutePlannerTests.brs", "check_value.brs"];
    writeFileSync(entry, [projected, ...fixtures.map(name =>
        readFileSync(new URL(name, import.meta.url), "utf8"))].join("\n"));
    const run = spawnSync(resolve(brs), ["-r", dir, entry], { encoding: "utf8", timeout: 15000 });
    assert.ifError(run.error);
    process.stdout.write(run.stdout);
    assert.equal(run.stderr, "");
    assert.equal(run.status, 0);
    const rows = [...run.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]);
    assert.deepEqual(rows, phase === "red" ? ["FAIL", "PASS", "PASS"] : Array(4).fill("PASS"));
    assert.match(run.stdout, phase === "red" ? /^FAILURES=\s*1$/m : /^FAILURES=\s*0$/m);
} finally {
    rmSync(dir, { recursive: true, force: true });
}
