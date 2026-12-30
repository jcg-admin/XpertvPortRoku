import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {existsSync,mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join,resolve} from "node:path";
const [source,brs]=process.argv.slice(2);
const file=join(source,"components/VideoPlayer/vod/VodRetainedPause.brs");
const body=existsSync(file)?readFileSync(file,"utf8"):`
function RequestVodRetainedPause(title as String, series as String) as Boolean
    return false
end function
sub CancelVodRetainedPause()
end sub
sub ApplyVodRetainedPauseNotice(node as Object,state as String,epoch as Integer)
end sub`;
if (existsSync(file)) {
 const player=readFileSync(join(source,"components/VideoPlayer/VideoPlayer.brs"),"utf8");
 const xml=readFileSync(join(source,"components/VideoPlayer/VideoPlayer.xml"),"utf8");
 assert.match(xml,/pkg:\/components\/VideoPlayer\/vod\/VodRetainedPause\.brs/);
 for (const name of ["RequestVodRetainedPause","CancelVodRetainedPause","CanPresentVodRetainedPause","ResumeVodRetainedPause"]) assert.ok(xml.includes('<function name="'+name+'" />'));
 function routine(name) {
   return player.match(new RegExp("^sub "+name+"\\([^\\n]*\\n[\\s\\S]*?^end sub","m"))?.[0];
 }
 const state=routine("OnVideoState");
 assert.ok(state.indexOf("ApplyVodRetainedPauseNotice") > state.indexOf("noticeInfo.playbacknoticeepoch <> src.playbackNoticeEpoch"));
 for (const [name,change] of [["OnVodContentSet","m.vodGen = m.vodGen + 1"],["OnChannelCodeSet","m.vodGen = m.vodGen + 1"],["PlayUrl","m.video.content = content"],["OnControlChanged","m.vodGen = m.vodGen + 1"]]) {
   const block=routine(name);
   assert.ok(block.indexOf("CancelVodRetainedPause()") >= 0 && block.indexOf("CancelVodRetainedPause()") < block.indexOf(change),name);
 }
}
const work=mkdtempSync(join(tmpdir(),"xpr-retained-pause-"));
try {
 const script=join(work,"Probe.brs");
 writeFileSync(script,[body,...["VodRetainedPauseFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));
 const result=runDirectedBrs(brs,["-r",work,script],{encoding:"utf8",timeout:15000});
 assert.equal(result.status,0,result.stderr);
 assert.equal(result.stderr,"");
 console.log(result.stdout);
 assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]),Array(19).fill("PASS"));
} finally {rmSync(work,{recursive:true,force:true});}
