import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,writeFileSync,rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join,resolve} from "node:path";
const [source,brs]=process.argv.slice(2);
const transport=readFileSync(join(source,"components/VideoPlayer/PlaybackTransportControls.brs"),"utf8");
const player=readFileSync(join(source,"components/VideoPlayer/VideoPlayer.brs"),"utf8");
const routine=(body,name)=>body.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\n[\\s\\S]*?^end \\1","m"))?.[0];
const code=["OnTransport","PlaybackTransportAdmitted","TogglePlaybackPause"].map(n=>routine(transport,n));
code.push(routine(player,"OnVideoState"));
const work=mkdtempSync(join(tmpdir(),"xpr-vod-pause-owner-"));
try {
 const script=join(work,"Probe.brs");
 writeFileSync(script,[...code,...["VodPauseOwnershipFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));
 const result=runDirectedBrs(brs,["-r",work,script],{encoding:"utf8",timeout:15000});
 assert.equal(result.status,0,result.stderr);
 assert.equal(result.stderr,"");
 console.log(result.stdout);
 assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]),Array(11).fill("PASS"));
} finally {rmSync(work,{recursive:true,force:true});}
