/** Prueba que la PMT no atribuya audio por posición sin un inventario completo. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(["red", "green", "anchor-red", "anchor-green"].includes(phase));
const sourceParts = ["TsProgramTables.brs", "TsAudioLanguagePolicy.brs",
    "ChannelUtilities.brs"].map(name => readFileSync(join(source, "source", name), "utf8"));
const dir = mkdtempSync(join(tmpdir(), "xpr-ts-audio-roster-"));
try {
    const program = join(dir, "probe.brs");
    writeFileSync(join(dir, "manifest"), "title=Local TS audio roster\nmajor_version=1\n");
    writeFileSync(program, [...sourceParts,
        `function RunTsMetadataAnchorCases() as Boolean\nreturn ${phase !== "red"}\nend function`, ...["TsAudioRosterFixture.brs", "transport_packets.brs", "check_value.brs"].map(
        (name) => readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"))].join("\n"));
    const run = spawnSync(resolve(brs), ["-r", dir, program], { encoding: "utf8", timeout: 15000 });
    assert.ifError(run.error);
    assert.equal(run.status, 0, run.stderr);
    assert.equal(run.stderr, "");
    process.stdout.write(run.stdout);
    const checks = [...run.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
    const expected = phase === "red" ? ["FAIL","FAIL","PASS","FAIL","FAIL","PASS",...Array(4).fill("PASS"),"FAIL","PASS"] : [...Array(12).fill("PASS"), ...Array(4).fill(phase === "anchor-red" ? "FAIL" : "PASS")];
    assert.deepEqual(checks, expected);
    assert.match(run.stdout, new RegExp(`FAILURES= ${phase === "red" ? 5 : phase === "anchor-red" ? 4 : 0}\\s*$`));
} finally {
    rmSync(dir, { recursive: true, force: true });
}
