/** Ejecuta la fábrica Portal productiva con un nodo SceneGraph sintético. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [brs, api] = process.argv.slice(2);
assert.ok(brs && api, "Usage: run_portal_task_factory.mjs BRS PORTAL_API");
const source = readFileSync(api, "utf8");
const routine = source.match(/^function Api_OpTask\([^\n]+\n[\s\S]*?^end function/m)?.[0];
assert.ok(routine);
const calls = routine.match(/\bcreateObject\(/gi);
assert.equal(calls?.length, 1);
const dir = mkdtempSync(join(tmpdir(), "xpr-portal-factory-"));
try {
    const entry = join(dir, "Probe.brs");
    const fixtures = ["PortalTaskFactoryTests.brs", "check_value.brs"];
    const code = routine.replace(/\bcreateObject\(/i, "FixtureCreateObject(");
    writeFileSync(entry, [code, ...fixtures.map(name =>
        readFileSync(new URL(name, import.meta.url), "utf8"))].join("\n"));
    const result = spawnSync(resolve(brs), ["-r", dir, entry], { encoding: "utf8", timeout: 15000 });
    assert.ifError(result.error);
    process.stdout.write(result.stdout);
    assert.equal(result.stderr, "");
    assert.equal(result.status, 0);
    assert.equal((result.stdout.match(/^PASS /gm) || []).length, 4);
    assert.match(result.stdout, /^FAILURES=\s*0$/m);
} finally {
    rmSync(dir, { recursive: true, force: true });
}
