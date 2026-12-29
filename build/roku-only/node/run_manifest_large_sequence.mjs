/** Prueba la selección de una primera ventana con respuestas sintéticas. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(["red", "red-boundary", "green-boundary", "green"].includes(phase));
const original = readFileSync(join(source, "components/VideoPlayer/hls/ManifestProxy.brs"), "utf8");
const sourceParts = ["AccumulateAndBuild", "IngestManifest", "IsSegmentLine", "AddSeg", "SegKey", ...(original.includes("function IsHlsMasterPlaylist(") ? ["IsHlsMasterPlaylist"] : []), ...(original.includes("function HlsSafeRangeInteger(") ? ["HlsSafeRangeInteger"] : [])].map((name) => {
    const matches = [...original.matchAll(new RegExp(
        `^(sub|function) ${name}\\([^\\n]*\\n[\\s\\S]*?^end \\1\\r?$`, "gmi"))];
    assert.equal(matches.length, 1, name);
    return matches[0][0];
});
if (original.includes("BuildManifestWindow(")) {
    sourceParts.push(readFileSync(join(source, "source/ManifestWindowLayout.brs"), "utf8"));
}
const dir = mkdtempSync(join(tmpdir(), "xpr-first-window-"));
try {
    const program = join(dir, "probe.brs");
    writeFileSync(join(dir, "manifest"), "title=Local HLS window\nmajor_version=1\n");
    const boundary = phase.endsWith("-boundary");
    const fixtureSwitch = `function CheckSequenceBoundary() as Boolean\nreturn ${boundary}\nend function`;
    writeFileSync(program, [fixtureSwitch, ...sourceParts, ...["ManifestLargeSequenceTests.brs", "check_value.brs"].map(
        (name) => readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"))].join("\n"));
    const run = spawnSync(resolve(brs), ["-r", dir, program], { encoding: "utf8", timeout: 15000 });
    assert.ifError(run.error);
    assert.equal(run.status, 0, run.stderr);
    assert.equal(run.stderr, "");
    process.stdout.write(run.stdout);
    const checks = [...run.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
    const expected = phase === "red" ? ["PASS", "PASS", "FAIL", "FAIL"] : Array(4).fill("PASS");
    if (boundary) {
        expected.push(...Array(3).fill(phase === "red-boundary" ? "FAIL" : "PASS"));
        expected.push(...Array(8).fill("PASS"));
    }
    assert.deepEqual(checks, expected);
    assert.match(run.stdout, new RegExp(`FAILURES= ${phase === "red" ? 2 : phase === "red-boundary" ? 3 : 0}\\s*$`));
} finally {
    rmSync(dir, { recursive: true, force: true });
}
