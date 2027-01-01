/** Ejecuta la elección manual real y los avisos de pista del renderer. */
import assert from "node:assert/strict";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red","green","terminal-red","terminal-green","numeric-green"].includes(phase));
const read = path => readFileSync(join(source, path), "utf8");
const player = read("components/VideoPlayer/VideoPlayer.brs");
const audio = read("components/VideoPlayer/audio/NativeAudioPreference.brs");
function routine(data, name) {
    const match = data.match(new RegExp(`^(sub|function) ${name}\\([^\\n]*\\n[\\s\\S]*?^end \\1`, "mi"));
    assert.ok(match, name);
    return match[0];
}
const work = mkdtempSync(join(tmpdir(), "xpr-audio-preference-entry-"));
try {
    const parts = [routine(player, "ApplyAudioChoice"),
        `function CheckNumericAudioEntry() as Boolean\nreturn ${phase === "numeric-green"}\nend function`,
        `function CheckTerminalAudioEntry() as Boolean\nreturn ${phase.startsWith("terminal-")}\nend function`,
        ...["OnCurrentAudioTrack","OnAvailableAudioTracks","NativeAudioLanguageIdentity",
            "RememberNativeAudioRequest","OwnsNativeAudioPreference",
            "ConfirmNativeAudioPreference","RestoreNativeAudioPreference"].map(name => routine(audio, name)),
        read("source/NativeAudioTracks.brs"), read("source/ChannelUtilities.brs")];
    for (const file of ["NativeAudioPreferenceEntryTests.brs","check_value.brs"])
        parts.push(readFileSync(new URL("../../../tests/roku/" + file, import.meta.url), "utf8"));
    const entry = join(work, "Probe.brs");
    writeFileSync(entry, parts.join("\n"));
    const result = runDirectedBrs(brs, ["-r", work, entry], {encoding:"utf8", timeout:15000});
    assert.ifError(result.error);
    assert.equal(result.status, 0, result.stderr);
    assert.equal(result.stderr, "");
    process.stdout.write(result.stdout);
    const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]);
    if(phase.startsWith("terminal-")) {
      assert.equal(outcomes.length,26);
      if(phase==="terminal-red") assert.deepEqual(outcomes,[...Array(12).fill("PASS"),...Array(12).fill("FAIL"),"PASS","PASS"]); else assert.deepEqual(outcomes,Array(26).fill("PASS"));
    } else assert.deepEqual(outcomes, phase === "numeric-green" ? Array(18).fill("PASS") : phase === "red"
        ? [...Array(8).fill("PASS"),"FAIL","FAIL","PASS","PASS"] : Array(12).fill("PASS"));
} finally { rmSync(work, {recursive:true, force:true}); }
