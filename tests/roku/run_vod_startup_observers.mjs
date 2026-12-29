/** Ejecuta el inicio VOD productivo con nodos Portal sintéticos. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [brs, player, phase = "normal"] = process.argv.slice(2);
assert.ok(brs && player && ["normal", "deadline-red", "deadline-green", "selection-red", "selection-green"].includes(phase), "Usage: run_vod_startup_observers.mjs BRS VIDEOPLAYER");
const componentWatchdog = join(resolve(player), "../vod/VodPlaybackWatchdog.brs");
const componentLayout = existsSync(componentWatchdog);
const source = readFileSync(player, "utf8");
const selection = phase.startsWith("selection-");
const playerRoutines = ["OnVodContentSet", "DetachVodPortalTask", "FailVodPortalSelection"];
if (selection) playerRoutines.push("TryStartVod", "VodCollectCdns");
const routines = playerRoutines.map(name => {
    const routine = source.match(new RegExp("^(?:sub|function) " + name + "\\([^\\n]+\\n[\\s\\S]*?^end (?:sub|function)", "m"));
    assert.ok(routine, name);
    return routine[0];
});
if (selection && source.includes("Hardware_VariantSupported(")) {
    const hardware = readFileSync(join(resolve(player), componentLayout ? "../../../source/HardwareCapabilities.brs" : "../../source/HardwareCapabilities.brs"), "utf8");
    const variantRule = hardware.match(/^function Hardware_VariantSupported\([^\r\n]*\)[\s\S]*?^end function\b/m);
    assert.ok(variantRule);
    routines.push(variantRule[0]);
}
const watchdog = readFileSync(componentLayout ? componentWatchdog : join(resolve(player), "../VodPlaybackWatchdog.brs"), "utf8");
for (const name of ["ArmVodWatchdog", "RetireVodWatchdog", "OnVodWatchdog"]) {
    const routine = watchdog.match(new RegExp("^sub " + name + "\\([^\\n]+\\n[\\s\\S]*?^end sub", "m"));
    assert.ok(routine, name);
    routines.push(routine[0].replace('CreateObject("roSGNode", "Timer")', "MakePortalTimerFixture()"));
}
routines.push(`function IncludePortalDeadline() as Boolean\nreturn ${phase.startsWith("deadline-")}\nend function`);
const dir = mkdtempSync(join(tmpdir(), "xpr-vod-startup-"));
try {
    const entry = join(dir, "Probe.brs");
    const fixtures = ["VodStartupObserversTests.brs", "check_value.brs"];
    if (selection) {
        fixtures.push("VodSelectionCompletionFixture.brs");
        routines.push("sub CheckSelectionCompletion()\nRunSelectionCompletionCases()\nend sub");
    } else {
        routines.push("sub CheckSelectionCompletion()\nend sub");
    }
    writeFileSync(entry, [...routines, ...fixtures.map(name =>
        readFileSync(new URL(name, import.meta.url), "utf8"))].join("\n"));
    const run = spawnSync(resolve(brs), ["-r", dir, entry], { encoding: "utf8", timeout: 15000 });
    assert.ifError(run.error);
    process.stdout.write(run.stdout);
    assert.equal(run.stderr, "");
    assert.equal(run.status, 0);
    const outcomes = [...run.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((item) => item[1]);
    const expected = Array(6).fill("PASS");
    if (phase === "deadline-red") expected.push("FAIL", "FAIL", "FAIL", "PASS", "FAIL");
    if (phase === "deadline-green") expected.push(...Array(5).fill("PASS"));
    if (phase === "selection-red") expected.push("FAIL", "FAIL", "FAIL", "PASS", "PASS");
    if (phase === "selection-green") expected.push(...Array(5).fill("PASS"));
    assert.deepEqual(outcomes, expected);
    assert.equal(run.stdout.trim().split(/\r?\n/).at(-1),
                 "FAILURES= " + expected.filter((item) => item === "FAIL").length);
} finally {
    rmSync(dir, { recursive: true, force: true });
}
