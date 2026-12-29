import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(["red", "green", "receipt-red", "receipt-green"].includes(phase));
const script = readFileSync(join(source, "components/VideoPlayer/subtitles/SubtitleTask.brs"), "utf8");
const fetch = script.match(/^sub RunSrt\(\)[\s\S]*?^end sub$/m)[0]
    .replaceAll("CreateObject(", "NewFixtureObject(")
    .replace("DeleteFile(", "RemoveFixtureFile(");
const completion = script.match(/^sub CompleteSubtitleTask\([^\n]*\)[\s\S]*?^end sub$/m)?.[0] ?? "";
const xml = readFileSync(join(source, "components/VideoPlayer/subtitles/SubtitleTask.xml"), "utf8");
const checksReceipt = phase.startsWith("receipt-");
const parser = script.slice(script.indexOf("function ParseSrt("));
const fixture = readFileSync(new URL("SubtitleStatusFixture.brs", import.meta.url), "utf8");
const checks = readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8");
const dir = mkdtempSync(join(tmpdir(), "xpr-subtitle-status-"));
try {
    const program = join(dir, "Probe.brs");
    writeFileSync(program, [fetch, completion, parser, fixture.replace("m.failures = 0", "m.failures = 0\n    m.checkReceipt = " + checksReceipt), checks].join("\n"));
    const run = spawnSync(resolve(brs), ["-r", dir, program], { encoding:"utf8", timeout:15000 });
    assert.ifError(run.error);
    assert.equal(run.status, 0, run.stderr);
    assert.equal(run.stderr, "");
    process.stdout.write(run.stdout);
    const outcomes = [...run.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(item => item[1]);
    assert.deepEqual(outcomes, phase === "red"
        ? [...Array(4).fill(["FAIL", "FAIL", "PASS"]).flat(), ...Array(5).fill("PASS")]
        : [...Array(17).fill("PASS"),
           ...Array(checksReceipt ? 7 : 0).fill(phase === "receipt-red" ? "FAIL" : "PASS")]);
    if (checksReceipt) {
        const fields = xml.includes('id="resultCode"') && /id="cues"[^>]+alwaysNotify="true"/.test(xml);
        assert.equal(fields, phase === "receipt-green");
    }
    assert.match(run.stdout, new RegExp(`FAILURES= ${phase === "red" ? 8 : phase === "receipt-red" ? 7 : 0}\\s*$`));
} finally {
    rmSync(dir, {recursive:true, force:true});
}
