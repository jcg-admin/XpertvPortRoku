import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "handoff-red", "handoff-green", "trace-red", "trace-green", "legacy-red", "legacy-green"].includes(phase));
const script = readFileSync(join(source, "components/VideoPlayer/VideoPlayer.brs"), "utf8");
const routines = [...script.matchAll(/^sub PlayUrl\([^\n]*\n[\s\S]*?^end sub\r?$/gmi)];
assert.equal(routines.length, 1);
const markerCase = phase.startsWith("handoff-");
let routine = routines[0][0].replace(/\bCreateObject\(/gi, "CreateFixtureObject(");
if (markerCase) {
    const boundary = '    m.video.control = "play"';
    assert.equal(routine.split(boundary).length, 2);
    routine = routine.replace(boundary, [
        boundary,
        '    if m.video.control = "play" and m.video.content.url = url then print "FIXTURE_VIDEO_ASSIGNED"',
    ].join("\n"));
}
const legacy = phase.startsWith("legacy-");
const trace = phase.startsWith("trace-") || legacy;
const fixture = readFileSync(new URL("DirectPlayHandoffFixture.brs", import.meta.url), "utf8") +
    `\nfunction CheckHandoffTrace() as Boolean\nreturn ${trace}\nend function`;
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
    if (markerCase) {
        const sequence = run.stdout.split(/\r?\n/).filter(line =>
            line === "FIXTURE_VIDEO_ASSIGNED" || line === "XPR_NATIVE_VOD_HANDOFF");
        assert.deepEqual(sequence, phase === "handoff-red"
            ? ["FIXTURE_VIDEO_ASSIGNED", "FIXTURE_VIDEO_ASSIGNED"]
            : ["FIXTURE_VIDEO_ASSIGNED", "FIXTURE_VIDEO_ASSIGNED", "XPR_NATIVE_VOD_HANDOFF"]);
    }
    if (legacy) {
        const legacyLines = run.stdout.split(/\r?\n/).filter(line => line.startsWith("[XuperPlay]"));
        assert.deepEqual(legacyLines, phase === "legacy-red" ? [] :
            ["[XuperPlay] isLive=true fmt=hls", "[XuperPlay] isLive=false fmt=mp4", "[XuperPlay] isLive=false fmt=unknown"]);
    }
    if (trace) {
        const rows = run.stdout.split(/\r?\n/).filter(line => line.startsWith("XPR_VOD_TRACE "))
            .map(line => JSON.parse(line.slice("XPR_VOD_TRACE ".length)));
        if (phase === "trace-red") {
            assert.deepEqual(rows, []);
            assert.match(run.stdout, /TRACE_PRIVATE_DECLARED/);
        } else {
            assert.deepEqual(rows, [{stage:"handoff", codec:"avc", format:"mp4"},
                {stage:"handoff", codec:"unknown", format:"unknown"}]);
            assert.doesNotMatch(run.stdout, /TRACE_PRIVATE|synthetic\.invalid/);
        }
    }
    assert.match(run.stdout, new RegExp("FAILURES= " + failed.length + "\\s*$"));
    console.log("SUMMARY " + (outcomes.length - failed.length) + " PASS " + failed.length + " FAIL");
} finally {
    rmSync(dir, { recursive: true, force: true });
}
