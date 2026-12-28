/** Ejecuta el procesamiento productivo sin credenciales ni red. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [brs, player] = process.argv.slice(2);
assert.ok(brs && player, "Usage: run_vod_license_envelope.mjs BRS VIDEOPLAYER");
const source = readFileSync(player, "utf8");
const routine = source.match(/^function ExtractVodLicense\([^\n]+\n[\s\S]*?^end function/m);
assert.ok(routine);
const dir = mkdtempSync(join(tmpdir(), "xpr-vod-envelope-"));
try {
    const entry = join(dir, "Probe.brs");
    writeFileSync(entry, [routine[0], ...["VodLicenseEnvelopeTests.brs", "check_value.brs"]
        .map(name => readFileSync(new URL(name, import.meta.url), "utf8"))].join("\n"));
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
