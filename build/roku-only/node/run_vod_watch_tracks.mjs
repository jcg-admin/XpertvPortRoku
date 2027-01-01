import assert from "node:assert/strict";
import {mkdtempSync,readFileSync,writeFileSync,rmSync} from "node:fs";
import {join} from "node:path";
import {tmpdir} from "node:os";
import {runDirectedBrs} from "./directed_brs.mjs";
const [source,brs]=process.argv.slice(2);
const read=path=>readFileSync(join(source,path),"utf8");
const routine=(body,name)=>{
 const match=body.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1","m"));
 assert.ok(match,name);return match[0];
};
const root=mkdtempSync(join(tmpdir(),"xpr-watch-tracks-"));
try {
 const scope=routine(read("source/WatchPersistence/WatchPersistenceContext.brs"),"IsWatchScope");
 const store=read("source/WatchPersistence/WatchProgressStore.brs").replaceAll('CreateObject("roRegistrySection", "jglcustoms")',"FakeWatchRegistry()");
 const audio=read("components/VideoPlayer/audio/NativeAudioPreference.brs");
 const caption=read("components/VideoPlayer/subtitles/CaptionTrackSelection.brs");
 const external=read("components/VideoPlayer/subtitles/ApplicationSubtitles.brs");
 const fixture=readFileSync(new URL("../../../tests/roku/VodWatchTracksFixture.brs",import.meta.url),"utf8");
 const entry=join(root,"Probe.brs");
 writeFileSync(entry,[scope,store,read("components/VideoPlayer/vod/VodWatchProgress.brs"),
   audio.replace(routine(audio,"AutoSelectSpanishAudio"),""),routine(read("components/VideoPlayer/VideoPlayer.brs"),"ApplyAudioChoice"),
   caption,external.replace(routine(external,"OnVodOsdVisibilityChanged"),"").replace(routine(external,"SetLocalSubtitleOffset"),"").replace('CreateObject("roSGNode", "SubtitleTask")',"FixtureSubtitleTask()"),read("source/NativeAudioTracks.brs"),read("source/ChannelUtilities.brs"),
   fixture,readFileSync(new URL("../../../tests/roku/check_value.brs",import.meta.url),"utf8")].join("\n"));
 const result=runDirectedBrs(brs,["-r",root,entry],{encoding:"utf8",timeout:20000});
 assert.ifError(result.error);assert.equal(result.status,0,result.stderr);assert.equal(result.stderr,"");
 console.log(result.stdout);assert.equal([...result.stdout.matchAll(/^PASS \{/gm)].length,52);
 assert.ok(!result.stdout.includes("FAIL {"));
 assert.ok(result.stdout.includes("FAILURES= 0")||result.stdout.includes("FAILURES=0"));
}finally{rmSync(root,{recursive:true,force:true});}
