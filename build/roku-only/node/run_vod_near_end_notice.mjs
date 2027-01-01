import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,writeFileSync,rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
const [source,brs,phase]=process.argv.slice(2);
assert.ok(source && brs && ["red","green","rebuffer-red","rebuffer-green","caption-state-red"].includes(phase));
const read=path=>readFileSync(join(source,path),"utf8");
function routine(body,name) {
  const match=body.match(new RegExp(`^(sub|function) ${name}\\([^\\n]*\\n[\\s\\S]*?^end \\1\\r?$`,"mi"));
  assert.ok(match,name);return match[0];
}
const player=read("components/VideoPlayer/VideoPlayer.brs"), transport=read("components/VideoPlayer/PlaybackTransportControls.brs");
const watch=(read("components/VideoPlayer/vod/VodWatchProgress.brs")+"\n"+read("source/WatchPersistence/WatchProgressStore.brs"));
const parts=[...["OnPosition","OnVideoState"].map(name=>routine(player,name)),
  routine(transport,"SeekBy"), ...(/^function IsWatchInteger\(/m.test(watch)?[routine(watch,"IsWatchInteger")]:[]), ...["IsWatchProgressId","IsWatchProgressRecord","WatchNativeDuration","SameWatchAttempt","ObserveVodWatchProgress"].map(name=>routine(watch,name)),
  routine(read("source/ChannelUtilities.brs"),"SafeStr"),
  `function CheckNearEndProjection() as Boolean\nreturn ${phase!=="red"}\nend function`];
parts.push(`function CheckNearEndRebuffer() as Boolean\nreturn ${(phase.startsWith("rebuffer-") || phase === "caption-state-red")}\nend function`);
const captionState = phase === "rebuffer-green" || phase === "caption-state-red";
parts.push(`function CheckCaptionStateOwnership() as Boolean\nreturn ${captionState}\nend function`);
if (captionState) parts.push(routine(read("components/VideoPlayer/subtitles/ApplicationSubtitles.brs"),"RenderSubAt"));
if(phase!=="red") parts.push(read("components/VideoPlayer/vod/VodNearEndNotice.brs"));
const dir=mkdtempSync(join(tmpdir(),"xpr-vod-near-end-"));
try {
 const entry=join(dir,"Probe.brs");
 const fixtures = ["VodNearEndNoticeFixture.brs","check_value.brs"].map(name => {
     const code = readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8");
     if (captionState && name === "VodNearEndNoticeFixture.brs") {
         return code.replace(/sub RenderSubAt\(position as Dynamic\)\r?\nend sub\r?\n/, "");
     }
     return code;
 });
 writeFileSync(entry,[...parts,...fixtures].join("\n"));
 const result=runDirectedBrs(brs,["-r",dir,entry],{encoding:"utf8",timeout:15000});
 assert.ifError(result.error);assert.equal(result.status,0,result.stderr);assert.equal(result.stderr,"");
 process.stdout.write(result.stdout);
 const outcomes=[...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]);
 assert.deepEqual(outcomes,phase==="red"?["PASS","PASS","FAIL","FAIL",...Array(8).fill("PASS")]:[...Array(14).fill("PASS"),...(phase==="rebuffer-red"?["FAIL","PASS"]:captionState?["PASS","PASS",...(phase === "caption-state-red" ? ["PASS","PASS","FAIL","PASS","FAIL","PASS","PASS","FAIL"] : Array(8).fill("PASS"))]:[])]);
} finally {rmSync(dir,{recursive:true,force:true});}
