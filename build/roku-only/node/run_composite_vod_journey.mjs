import {addLivePreviewOwnerFixture} from "./live_preview_owner_fixture.mjs";
/** Verifica juntos el cierre Home, persistencia y retiro de transporte VOD. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,writeFileSync,rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
const [source,brs,phase="green"]=process.argv.slice(2);
const read=name=>readFileSync(join(source,name),"utf8");
function routine(data,name) {
    const found=[...data.matchAll(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1\\b","gm"))];
    assert.equal(found.length,1,name);
    return found[0][0];
}
const home=read("components/HomeScreen/HomeScreen.brs");
const player=read("components/VideoPlayer/VideoPlayer.brs");
const progress=(read("components/VideoPlayer/vod/VodWatchProgress.brs")+"\n"+read("source/WatchPersistence/WatchProgressStore.brs"))
    .replaceAll('CreateObject("roRegistrySection", "jglcustoms")',"FakeWatchRegistry()")
    .replace('CreateObject("roDateTime").AsSeconds()', "FixtureReturnNow()");
const parts=[
    `function CheckTerminalReturn() as Boolean\nreturn ${phase !== "red"}\nend function`,
    routine(home,"ClosePlayer"),
    routine(home,"RetireVodRetainedPauseTimer"),
    ...["OnControlChanged","QueueVodPausedSourceChoice","ResumeDeferredVodSourceChoice","SetVodPlaybackState"].map(name=>routine(player,name)),
    read("components/VideoPlayer/vod/VodRetainedPause.brs"),
    routine(read("source/WatchPersistence/WatchPersistenceContext.brs"),"IsWatchScope"),progress,
    ...["CompositeVodJourneyFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8")),
];
const temp=mkdtempSync(join(tmpdir(),"xpr-composite-vod-"));
try {
    const script=join(temp,"Probe.brs");
    writeFileSync(script,parts.join("\n"));addLivePreviewOwnerFixture(script);
    const result=runDirectedBrs(brs,["-r",temp,script],{encoding:"utf8",timeout:15000});
    assert.ifError(result.error);
    assert.equal(result.status,0,result.stderr);
    assert.equal(result.stderr,"");
    process.stdout.write(result.stdout);
    assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]),phase === "terminal-red" ? [...Array(20).fill("PASS"),"FAIL","FAIL","PASS","PASS","PASS"] : phase === "red" ? [...Array(16).fill("PASS"),"FAIL","FAIL","PASS","PASS"] : Array(25).fill("PASS"));
    assert.match(result.stdout, phase === "terminal-red" ? /FAILURES= 2/ : phase === "red" ? /FAILURES= 2/ : /FAILURES= 0/);
} finally {rmSync(temp,{recursive:true,force:true});}
