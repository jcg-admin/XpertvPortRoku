/** Ejerce las rutas productivas del sondeo sin abrir conexiones. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green"].includes(phase));
const text = readFileSync(join(source, "components/HomeScreen/CodecProbeTask/CodecProbeTask.brs"), "utf8");
const probe = text.match(/^function ProbeVariantBytes\([^\n]*\)[\s\S]*?^end function/m)?.[0];
assert.ok(probe);
const read = (name) => readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8");
const dir = mkdtempSync(join(tmpdir(), "xpr-probe-route-"));
try {
    const program = join(dir, "Probe.brs");
    writeFileSync(program, [probe, read("CodecProbeRouteTests.brs"), read("check_value.brs")].join("\n"));
    const run = spawnSync(resolve(brs), ["-r", dir, program], { encoding: "utf8", timeout: 15000 });
    assert.ifError(run.error);
    assert.equal(run.status, 0, run.stderr);
    assert.equal(run.stderr, "");
    process.stdout.write(run.stdout);
    const statuses = [...run.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(match => match[1]);
    assert.deepEqual(statuses, phase === "red" ? ["FAIL", "FAIL", "PASS"] : ["PASS", "PASS", "PASS"]);
} finally {
    rmSync(dir, { recursive: true, force: true });
}
