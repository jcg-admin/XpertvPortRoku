import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green"].includes(phase));
const script = readFileSync(join(source, "components", "VideoPlayer.brs"), "utf8");
const routines = [...script.matchAll(/^sub PlayUrl\([^\n]*\n[\s\S]*?^end sub\r?$/gmi)];
assert.equal(routines.length, 1);
const routine = routines[0][0].replace(/\bCreateObject\(/gi, "CreateFixtureObject(");
const fixture = readFileSync(new URL("direct_play_handoff_fixture.brs", import.meta.url), "utf8");
const assertions = readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8");
const dir = mkdtempSync(join(tmpdir(), "xpr-play-handoff-"));
try {
    const program = join(dir, "probe.brs");
    writeFileSync(program, [routine, assertions, fixture].join("\n"));
    const run = spawnSync(resolve(brs), ["-r", dir, program], { encoding: "utf8", timeout: 15000 });
    assert.ifError(run.error);
    assert.equal(run.status, 0, run.stderr);
    assert.equal(run.stderr, "");
    process.stdout.write(run.stdout);
    const outcomes = [...run.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)]
        .map((match) => [match[1], JSON.parse(match[2]).label]);
    assert.equal(outcomes.length, 8);
    const failed = outcomes.filter(([outcome]) => outcome === "FAIL").map(([, label]) => label);
    assert.deepEqual(failed, phase === "red" ? ["mp4 does not inherit source headers", "mp4 uses a new agent"] : []);
    assert.match(run.stdout, new RegExp("FAILURES= " + failed.length + "\\s*$"));
    console.log("SUMMARY " + (outcomes.length - failed.length) + " PASS " + failed.length + " FAIL");
} finally {
    rmSync(dir, { recursive: true, force: true });
}
