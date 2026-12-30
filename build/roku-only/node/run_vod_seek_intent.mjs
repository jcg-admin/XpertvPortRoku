import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green"].includes(phase));
const read = path => readFileSync(join(source, "components/VideoPlayer", path), "utf8");
function extract(code, name) {
    const match = code.match(new RegExp(`^(sub|function) ${name}\\([^\\n]*\\n[\\s\\S]*?^end \\1`, "mi"));
    assert.ok(match, name);
    return match[0];
}
const transport = read("PlaybackTransportControls.brs");
const progress = read("vod/VodProgressPresentation.brs");
const player = read("VideoPlayer.brs");
const parts = [extract(transport, "SeekBy"), extract(progress, "UpdateVodProgress"),
    extract(progress, "SyncVodDurationFromVideo"), extract(player, "FmtTime")];
if (phase === "green") {
    for (const name of ["StartVodSeekIntent", "ClearVodSeekIntent", "OnVodSeekIntentExpiry"])
        parts.push(extract(transport, name).replace('CreateObject("roSGNode", "Timer")', "CreateSeekTimerFixture()"));
} else parts.push("sub OnVodSeekIntentExpiry(event as Object)\nend sub");
parts.push(readFileSync(join(source, "source/ChannelUtilities.brs"), "utf8"));
for (const name of ["VodSeekIntentFixture.brs","check_value.brs"])
    parts.push(readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"));
const dir = mkdtempSync(join(tmpdir(), "xpr-seek-intent-"));
try {
    const program = join(dir, "Probe.brs");
    writeFileSync(program, parts.join("\n"));
    const run = runDirectedBrs(brs, ["-r", dir, program], {encoding:"utf8", timeout:15000});
    assert.ifError(run.error);
    assert.equal(run.status, 0, run.stderr);
    assert.equal(run.stderr, "");
    process.stdout.write(run.stdout);
    const outcomes = [...run.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]);
    assert.deepEqual(outcomes, phase === "red" ? ["FAIL","FAIL","PASS","PASS","PASS","FAIL","PASS"] : Array(7).fill("PASS"));
} finally { rmSync(dir, {recursive:true, force:true}); }
