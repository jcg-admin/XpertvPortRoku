import {addLivePreviewOwnerFixture} from "./live_preview_owner_fixture.mjs";
import {catalogRowContextSupport} from "./catalog_row_context_fixture.mjs";
/** Verifica acción real del menú y diálogo de episodios con dobles locales. */
import {restrictionShape} from "./vod_restriction_fixture.mjs";
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {existsSync,mkdtempSync,readFileSync,writeFileSync,rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
const [source,brs,phase="green"]=process.argv.slice(2);
assert.ok(["red","green","episode-number-red","retained-identity-red","retained-identity-green","retained-dialog-red","retained-dialog-green"].includes(phase));
const read=name=>readFileSync(join(source,"components",name),"utf8");
function routine(body,name) {
    const result=body.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1","m"));
    assert.ok(result,name);
    return result[0];
}
const player=read("VideoPlayer/VideoPlayer.brs"), home=read("HomeScreen/HomeScreen.brs");
const listPath=join(source,"components/HomeScreen/HomeRetainedEpisodeList.brs");
const fixture=name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8");
const check=fixture("check_value.brs");
const root=mkdtempSync(join(tmpdir(),"xpr-retained-episode-list-"));
try {
    function run(name,parts) {
        const script=join(root,name+".brs");
        writeFileSync(script,[...parts,check].join("\n"));addLivePreviewOwnerFixture(script);
        const result=runDirectedBrs(brs,["-r",root,script],{encoding:"utf8",timeout:15000});
        assert.ifError(result.error);assert.equal(result.status,0,result.stderr);assert.equal(result.stderr,"");
        process.stdout.write(result.stdout);
        return [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]);
    }
    const menuFixture=readFileSync(new URL("PlayerMenuRowsFixture.brs",import.meta.url),"utf8");
    const menu=run("menu",[
        read("VideoPlayer/PlaybackMenuRows.brs"), read("VideoPlayer/vod/VodRetainedPause.brs"),
        routine(player,"HandleMenuKey"),menuFixture.slice(0,menuFixture.indexOf("sub Main()")),
        fixture("OwnedSeasonListMenuFixture.brs")]);
    assert.deepEqual(menu,phase==="red"?["FAIL","PASS","PASS","PASS","FAIL","PASS"]:Array(8).fill("PASS"));
    if(phase!=="red") {
        assert.ok(existsSync(listPath));
        assert.match(read("HomeScreen/HomeScreen.xml"),/HomeRetainedEpisodeList\.brs/);
        const existing=fixture("VodRetainedDetailFixture.brs");
        const lifecycle=run("home",[
            restrictionShape(readFileSync(join(source,"source/ProtocolAndParentalControls.brs"),"utf8"),home),
            ...catalogRowContextSupport(source,[]),
            routine(readFileSync(join(source,"source/WatchPersistence/WatchPersistenceContext.brs"),"utf8"),"WatchContextId"),
            ...["OnVodEpisodeAction","TryReturnVodDetailPaused","RetainedVodDetailMatches","RetainedVodContextCurrent","CloseRetiredVodDetail","IsHomeShelf",
                "OnVodRetainedPauseStatus","OnVodRetainedPauseTimeout","RetireVodRetainedPauseTimer",
                "ResumeRetainedVodDetail","ClosePlayer","HasPlayableEpisodeId","IsAvailableVodSeasonRow",
                "IsLocked","EpisodeNumberText"].map(name=>routine(home,name)
                .replaceAll('CreateObject("roSGNode", "Timer")',"FixtureTimer()")),
            readFileSync(join(source,"source/VodMetadataPresentation.brs"),"utf8"),
            readFileSync(listPath,"utf8").replaceAll('CreateObject("roSGNode", "StandardMessageDialog")',"NewListDialog()"),
            `function IncludeRetainedIdentityCases() as Boolean\nreturn ${phase.startsWith("retained-identity-")}\nend function`,
            `function IncludeRetainedDialogCases() as Boolean\nreturn ${phase.startsWith("retained-dialog-")}\nend function`,
            existing.slice(0,existing.indexOf("sub Main()")).replace('series = "" as Dynamic) as Dynamic','series = "" as Dynamic, episodeList = invalid as Dynamic) as Dynamic'),fixture("OwnedSeasonListHomeFixture.brs")]);
        if(phase==="episode-number-red") { assert.equal(lifecycle.length,20); assert.equal(lifecycle.filter(row=>row==="FAIL").length,3); }
        else if(phase.startsWith("retained-identity-")) assert.deepEqual(lifecycle,[...Array(20).fill("PASS"),...Array(3).fill(phase.endsWith("-red")?"FAIL":"PASS")]);
        else if(phase.startsWith("retained-dialog-")) assert.deepEqual(lifecycle,[...Array(20).fill("PASS"),...(phase.endsWith("-red")?["FAIL","FAIL","FAIL","FAIL","PASS","FAIL","FAIL","PASS"]:Array(8).fill("PASS"))]);
        else assert.deepEqual(lifecycle,Array(20).fill("PASS"));
    }
} finally {rmSync(root,{recursive:true,force:true});}
