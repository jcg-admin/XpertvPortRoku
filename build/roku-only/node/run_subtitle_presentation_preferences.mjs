import assert from "node:assert/strict";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";
const [source,brs,phase] = process.argv.slice(2);
assert.ok(["red","green"].includes(phase));
const read = path => readFileSync(join(source,path),"utf8");
function routine(code,name) {
    const match = code.match(new RegExp(`^(sub|function) ${name}\\([^\\n]*\\n[\\s\\S]*?^end \\1`, "mi"));
    assert.ok(match,name);
    return match[0];
}
const player=read("components/VideoPlayer/VideoPlayer.brs");
const transport=read("components/VideoPlayer/PlaybackTransportControls.brs");
const captions=read("components/VideoPlayer/subtitles/ApplicationSubtitles.brs");
const parts=[routine(player,"ApplySubItemChoice"),routine(player,"SubSizeConfigs"),
    routine(player,"ApplySubSize").replace('CreateObject("roSGNode", "Font")','FakeSubtitleFont()'),
    routine(transport,"NudgeSub"),routine(captions,"SubtitlePosition"),routine(captions,"RenderSubAt")];
if (phase==="green") {
    assert.match(read("components/VideoPlayer/VideoPlayer.xml"),/pkg:\/source\/SubtitlePresentationPreferences\.brs/);
    assert.match(routine(player,"OnVodContentSet"),/ResetSubContent\(\)[\s\S]*?LoadLocalSubtitlePresentationPreferences\(\)/);
    assert.match(routine(player,"init"),/SubtitleOffsetPreference\(\)/);
    assert.match(routine(player,"init"),/SubtitleSizePreference\(\)/);
    parts.push(read("source/SubtitlePresentationPreferences.brs").replaceAll('CreateObject("roRegistrySection", "xuper_prefs")','FakeSubtitleRegistry()'),
        routine(captions,"SetLocalSubtitleOffset"),
        ...["CreateLocalSubtitleFont","SetLocalSubtitleSize","LoadLocalSubtitlePresentationPreferences"].map(name=>routine(player,name).replace('CreateObject("roSGNode", "Font")','FakeSubtitleFont()')));
}
parts.push(`function CheckSubtitleStorage() as Boolean\nreturn ${phase==="green"}\nend function`,
    read("source/ChannelUtilities.brs"),...["SubtitlePresentationPreferenceTests.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8")));
const work=mkdtempSync(join(tmpdir(),"xpr-sub-prefs-"));
try {
    const entry=join(work,"Probe.brs");
    writeFileSync(entry,parts.join("\n"));
    const result=runDirectedBrs(brs,["-r",work,entry],{encoding:"utf8",timeout:15000});
    assert.ifError(result.error);
    assert.equal(result.status,0,result.stderr);
    assert.equal(result.stderr,"");
    process.stdout.write(result.stdout);
    const outcomes=[...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]);
    assert.deepEqual(outcomes,phase==="red"?["FAIL","FAIL","FAIL","FAIL","PASS"]:Array(12).fill("PASS"));
} finally {rmSync(work,{recursive:true,force:true});}
