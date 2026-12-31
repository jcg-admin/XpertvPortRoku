import assert from "node:assert/strict";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "replacement-red"].includes(phase));
const read = path => readFileSync(join(source, path), "utf8");
function routine(data, name) {
    const match = data.match(new RegExp(`^(sub|function) ${name}\\([^\\n]*\\n[\\s\\S]*?^end \\1`, "mi"));
    assert.ok(match,name);
    return match[0];
}
const player = read("components/VideoPlayer/VideoPlayer.brs");
const audio = read("components/VideoPlayer/audio/NativeAudioPreference.brs");
const metadata = read("components/VideoPlayer/audio/VodAudioPreference.brs");
const preference = phase !== "red"
    ? read("source/AudioLanguagePreference.brs").replaceAll('CreateObject("roRegistrySection", "xuper_prefs")','FakeAudioPreferenceRegistry()')
    : 'function AudioLanguagePreference() as String\nreturn m.registry.raw\nend function';
const parts = [audio, preference, metadata, read("source/NativeAudioTracks.brs"),
    read("source/ChannelUtilities.brs"),
    ...["GetActiveAudioTrackId","VodVariantAudioTokens"].map(name => routine(player,name)),
    `function CheckPreferencePersistence() as Boolean\nreturn ${phase !== "red"}\nend function`,
    `function CheckInventoryReplacement() as Boolean\nreturn ${phase !== "red"}\nend function`];
for (const file of ["AudioLanguagePreferenceTests.brs","check_value.brs"])
    parts.push(readFileSync(new URL("../../../tests/roku/" + file, import.meta.url),"utf8"));
const dir = mkdtempSync(join(tmpdir(),"xpr-audio-pref-"));
try {
    const entry = join(dir,"Probe.brs");
    writeFileSync(entry,parts.join("\n"));
    const result=runDirectedBrs(brs,["-r",dir,entry],{encoding:"utf8",timeout:15000});
    assert.ifError(result.error);
    assert.equal(result.status,0,result.stderr);
    assert.equal(result.stderr,"");
    process.stdout.write(result.stdout);
    const outcomes=[...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]);
    assert.deepEqual(outcomes,phase==="red"?["FAIL","FAIL","FAIL","FAIL","PASS","FAIL","PASS","PASS"]:phase === "replacement-red" ? [...Array(15).fill("PASS"),"FAIL","PASS","PASS","PASS","PASS","PASS","FAIL","PASS","PASS"] : Array(24).fill("PASS"));
} finally {rmSync(dir,{recursive:true,force:true});}
