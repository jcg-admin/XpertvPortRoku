/** Ejecuta el inicio VOD productivo con nodos Portal sintéticos. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [brs, player] = process.argv.slice(2);
assert.ok(brs && player, "Usage: run_vod_startup_observers.mjs BRS VIDEOPLAYER");
const source = readFileSync(player, "utf8");
const routines = ["OnVodContentSet", "DetachVodPortalTask", "FailVodPortalSelection"].map(name => {
    const routine = source.match(new RegExp("^sub " + name + "\\([^\\n]+\\n[\\s\\S]*?^end sub", "m"));
    assert.ok(routine, name);
    return routine[0];
});
const dir = mkdtempSync(join(tmpdir(), "xpr-vod-startup-"));
try {
    const entry = join(dir, "Probe.brs");
    const fixtures = ["VodStartupObserversTests.brs", "check_value.brs"];
    writeFileSync(entry, [...routines, ...fixtures.map(name =>
        readFileSync(new URL(name, import.meta.url), "utf8"))].join("\n"));
    const run = spawnSync(resolve(brs), ["-r", dir, entry], { encoding: "utf8", timeout: 15000 });
    assert.ifError(run.error);
    process.stdout.write(run.stdout);
    assert.equal(run.stderr, "");
    assert.equal(run.status, 0);
    assert.equal((run.stdout.match(/^PASS /gm) || []).length, 6);
    assert.match(run.stdout, /^FAILURES=\s*0$/m);
} finally {
    rmSync(dir, { recursive: true, force: true });
}
