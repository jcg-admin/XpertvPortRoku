/** Prueba la selección de una primera ventana con respuestas sintéticas. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(["red", "green"].includes(phase));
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
    writeFileSync(program, [...sourceParts, ...["ManifestOpaqueUriTests.brs", "check_value.brs"].map(
        (name) => readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"))].join("\n"));
    const run = spawnSync(resolve(brs), ["-r", dir, program], { encoding: "utf8", timeout: 15000 });
    assert.ifError(run.error);
    assert.equal(run.status, 0, run.stderr);
    assert.equal(run.stderr, "");
    process.stdout.write(run.stdout);
    const checks = [...run.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
    const expected = phase === "red" ? ["FAIL", "FAIL", "PASS", "PASS"] : Array(4).fill("PASS");
    assert.deepEqual(checks, expected);
    const failures = phase === "red" ? 2 : 0;
    assert.match(run.stdout, new RegExp(`FAILURES= ${failures}\\s*$`));
    console.log(`SUMMARY ${phase} ${4-failures} PASS ${failures} FAIL`);
} finally {
    rmSync(dir, {recursive: true, force: true});
}
