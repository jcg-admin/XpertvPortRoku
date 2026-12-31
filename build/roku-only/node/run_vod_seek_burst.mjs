import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,writeFileSync,rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join,resolve} from "node:path";
const [source,brs,phase="green"]=process.argv.slice(2);
assert.ok(["green","interval-red","interval-green","landing-red","switch-landing-red"].includes(phase));
const transport=readFileSync(join(source,"components/VideoPlayer/PlaybackTransportControls.brs"),"utf8");
const player=readFileSync(join(source,"components/VideoPlayer/VideoPlayer.brs"),"utf8");
const routine=(body,name)=>body.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\n[\\s\\S]*?^end \\1","m"))?.[0];
const code=["OnTransport","PlaybackTransportAdmitted","SeekBy"].map(n=>routine(transport,n));
code.push(routine(player,"OnPosition"),routine(player,"VodSourceSwitchPosition"),routine(player,"CurPos"),routine(player,"GetVodRetrySnapshot"));
if(transport.includes("SeekIntervalPreference()")) {
  code.push(readFileSync(join(source,"source/SeekIntervalPreference.brs"),"utf8")
    .replaceAll('CreateObject("roRegistrySection", "xuper_prefs")',"FakeSeekIntervalRegistry()"));
}
code.push(`function CheckPostSeekSwitch() as Boolean\nreturn ${phase === "green" || phase === "switch-landing-red"}\nend function`,
  `function CheckPostSeekObservation() as Boolean\nreturn ${phase === "green" || phase === "landing-red"}\nend function`,
  `function CheckSeekIntervals() as Boolean\nreturn ${phase.startsWith("interval-")}\nend function`,
  `function CheckSeekIntervalStorage() as Boolean\nreturn ${phase === "interval-green"}\nend function`);
const work=mkdtempSync(join(tmpdir(),"xpr-vod-seek-burst-"));
try {
 const script=join(work,"Probe.brs");
 writeFileSync(script,[...code,...["VodSeekBurstFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));
 const result=runDirectedBrs(brs,["-r",work,script],{encoding:"utf8",timeout:15000});
 assert.equal(result.status,0,result.stderr);
 assert.equal(result.stderr,"");
 console.log(result.stdout);
 assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]),[...Array(13).fill("PASS"),
    ...(phase==="landing-red"?["FAIL","PASS","FAIL","PASS","FAIL","PASS","FAIL","PASS","PASS",...Array(6).fill("PASS")]:phase==="green"?Array(15).fill("PASS"):[]),
    ...(phase==="switch-landing-red"?["FAIL","PASS"]:phase==="green"?Array(2).fill("PASS"):[]),
    ...(phase==="interval-red"?["FAIL","FAIL","PASS","PASS","FAIL","FAIL","FAIL","FAIL","PASS","PASS","FAIL","FAIL","FAIL","PASS"]
      :phase==="interval-green"?Array(24).fill("PASS"):[])]);
} finally {rmSync(work,{recursive:true,force:true});}
