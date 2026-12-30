import assert from "node:assert/strict";
import { runDirectedBrs } from "./directed_brs.mjs";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(["red", "green", "receipt-red", "receipt-green", "read-red", "read-green","allocation-green", "encoding-green", "body-budget-red", "body-budget-green", "deadline-red", "deadline-green"].includes(phase));
const script = readFileSync(join(source, "components/VideoPlayer/subtitles/SubtitleTask.brs"), "utf8");
const fetch = script.match(/^sub RunSrt\(\)[\s\S]*?^end sub$/m)[0]
    .replaceAll("CreateObject(", "NewFixtureObject(")
    .replaceAll("DeleteFile(", "RemoveFixtureFile(")
    .replaceAll("wait(", "WaitSubtitleFixture(")
    .replaceAll("Type(msg)", "FixtureEventType(msg)");
const completion = script.match(/^sub CompleteSubtitleTask\([^\n]*\)[\s\S]*?^end sub$/m)?.[0] ?? "";
const xml = readFileSync(join(source, "components/VideoPlayer/subtitles/SubtitleTask.xml"), "utf8");
const checkAllocation = phase === "allocation-green";
const checkEncoding = phase === "encoding-green";
const checkPayloadBudget = phase.startsWith("body-budget-");
const checkDeadline = phase.startsWith("deadline-");
const readPolicy = phase.startsWith("read-") || checkAllocation || checkEncoding || checkPayloadBudget || checkDeadline;
const checksReceipt = phase.startsWith("receipt-") || readPolicy;
const fileSize = script.match(/^function SubtitleFileSize\([^\n]*\)[\s\S]*?^end function$/m)?.[0] ?? "";
const parser = script.slice(script.indexOf("function ParseSrt("));
const fixture = readFileSync(new URL("SubtitleStatusFixture.brs", import.meta.url), "utf8");
const checks = readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8");
const dir = mkdtempSync(join(tmpdir(), "xpr-subtitle-status-"));
try {
    const program = join(dir, "Probe.brs");
    writeFileSync(program, [fetch, completion, fileSize, parser, fixture.replace("m.failures = 0", "m.failures = 0\n    m.checkReceipt = " + checksReceipt + "\n    m.checkReadFailurePolicy = " + readPolicy + "\n    m.checkAllocation = " + checkAllocation + "\n    m.checkInvalidEncoding = " + checkEncoding + "\n    m.checkPayloadBudget = " + checkPayloadBudget + "\n    m.checkDeadline = " + checkDeadline), checks].join("\n"));
    const run = runDirectedBrs(brs, ["-r", dir, program], { encoding:"utf8", timeout:checkPayloadBudget ? 90000 : 15000 });
    assert.ifError(run.error);
    assert.equal(run.status, 0, run.stderr);
    assert.equal(run.stderr, "");
    process.stdout.write(run.stdout);
    const outcomes = [...run.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(item => item[1]);
    if (readPolicy) {
        assert.equal(outcomes.length, checkDeadline ? 33 : checkPayloadBudget ? 36 : checkAllocation ? 27 : checkEncoding ? 26 : 25);
        const failures = [...run.stdout.matchAll(/^FAIL (\{.*\})$/gm)].map(([, data]) => JSON.parse(data).label);
        assert.deepEqual(failures, phase === "read-red" ? [
            "A failed local read cannot cause a second unauthorized response",
            "A failed local read cannot deliver subtitle cues",
            "Local read failure has its own sanitized result",
        ] : phase === "body-budget-red" ? [
            "Oversized file rejected before byte read",
            "Missing file size is rejected",
            "String file size is rejected",
            "Exact file cap uses bounded read",
            "Empty file is not read",
            "Short byte read is rejected",
            "Changed file size is rejected",
            "Oversized cue rejects complete response",
            "Excessive cues reject complete response",
            "Expanded decoded text is bounded",
        ] : phase === "deadline-red" ? [
            "Transfer deadline cancels once and publishes timeout",
            "Foreign completion cannot deliver subtitles",
            "Nonfinal response cannot deliver subtitles",
            "Unexpected event cannot deliver subtitles",
            "Failed start never waits or reads bytes",
            "Missing message port cannot start transfer",
            "Owned completion preserves cues and bounded wait",
        ] : []);
    } else {
        assert.deepEqual(outcomes, phase === "red"
            ? [...Array(4).fill(["FAIL", "FAIL", "PASS"]).flat(), ...Array(5).fill("PASS")]
            : [...Array(17).fill("PASS"),
               ...Array(checksReceipt ? 7 : 0).fill(phase === "receipt-red" ? "FAIL" : "PASS")]);
    }
    if (checksReceipt) {
        const fields = xml.includes('id="resultCode"') && /id="cues"[^>]+alwaysNotify="true"/.test(xml);
        assert.equal(fields, phase === "receipt-green" || readPolicy);
    }
    assert.match(run.stdout, new RegExp(`FAILURES= ${phase === "red" ? 8 : phase === "receipt-red" ? 7 : phase === "read-red" ? 3 : phase === "body-budget-red" ? 10 : phase === "deadline-red" ? 7 : 0}\\s*$`));
} finally {
    rmSync(dir, {recursive:true, force:true});
}
