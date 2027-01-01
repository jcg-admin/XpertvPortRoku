import assert from "node:assert/strict";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";
const [source,brs,phase="green"] = process.argv.slice(2);
assert.ok(["red","green","same-language-red","same-language-green","provisional-red","live-red","terminal-red","terminal-green","index-alias-green"].includes(phase));
const read = path => readFileSync(join(source,path),"utf8");
function routine(code,name) {
    const match=code.match(new RegExp(`^(sub|function) ${name}\\([^\\n]*\\n[\\s\\S]*?^end \\1`,"mi"));
    assert.ok(match,name);
    return match[0];
}
let player=read("components/VideoPlayer/VideoPlayer.brs");
if(phase==="index-alias-green") player=player.replace("Type(it.idx)","FixtureTrackIndexType(it.idx)");
const audio=read("components/VideoPlayer/audio/NativeAudioPreference.brs");
const prefs=read("source/AudioLanguagePreference.brs").replaceAll('CreateObject("roRegistrySection", "xuper_prefs")','FakeInventoryRegistry()');
const metadata=read("components/VideoPlayer/audio/VodAudioPreference.brs");
const parts=[audio,prefs,metadata,read("source/NativeAudioTracks.brs"),read("source/ChannelUtilities.brs"),
    ...["GetAudioChoices","ApplyAudioChoice","VodMenuSourcePending","VodVariantAudioTokens",
        "GetActiveAudioTrackId","LangName","SingleLangName","CurPos"].map(name=>routine(player,name)),
    ...["DynamicAudioInventoryTests.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))];
parts.push(`function CheckBoxedTsIndex() as Boolean
return ${phase==="green"||phase==="index-alias-green"}
end function
function FixtureTrackIndexType(value as Dynamic) as String
if Type(value)="roInt" then return "roInteger"
return Type(value)
end function`);
parts.push("function CheckSameLanguageChoices() as Boolean\nreturn " + (phase === "green" || phase.startsWith("same-language-")) + "\nend function");
parts.push("function CheckProvisionalInventory() as Boolean\nreturn " + (phase === "green" || phase === "provisional-red") + "\nend function");
parts.push("function CheckLiveNativeInventory() as Boolean\nreturn " + (phase === "green" || phase === "live-red") + "\nend function");
parts.push("function CheckAudioTerminalInventory() as Boolean\nreturn " + phase.startsWith("terminal-") + "\nend function");
const work=mkdtempSync(join(tmpdir(),"xpr-dynamic-audio-"));
try {
    const entry=join(work,"Probe.brs");
    writeFileSync(entry,parts.join("\n"));
    const result=runDirectedBrs(brs,["-r",work,entry],{encoding:"utf8",timeout:15000});
    assert.ifError(result.error);
    assert.equal(result.status,0,result.stderr);
    assert.equal(result.stderr,"");
    process.stdout.write(result.stdout);
    const outcomes=[...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]);
    const expected=[...Array(14).fill("PASS"),...Array(4).fill(phase === "red" ? "FAIL" : "PASS")];
    if (phase === "green" || phase==="index-alias-green") expected.push("PASS","PASS");
    if (phase === "green" || phase.startsWith("same-language-")) expected.push("PASS",phase.endsWith("-red")?"FAIL":"PASS",phase.endsWith("-red")?"FAIL":"PASS","PASS","PASS");
    if (phase === "green" || phase === "provisional-red") expected.push("PASS",phase === "provisional-red"?"FAIL":"PASS","PASS","PASS","PASS");
    if (phase === "green" || phase === "live-red") expected.push(...(phase === "live-red" ? ["FAIL","FAIL","FAIL","PASS","PASS","FAIL","FAIL","FAIL","FAIL","FAIL","FAIL","FAIL"] : Array(12).fill("PASS")));
    if(phase.startsWith("terminal-")) expected.push(...Array(12).fill(phase.endsWith("-red")?"FAIL":"PASS"),"PASS");
    assert.deepEqual(outcomes,expected);
} finally {rmSync(work,{recursive:true,force:true});}
