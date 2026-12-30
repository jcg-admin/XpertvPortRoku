import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join,resolve} from "node:path";
const [source,brs]=process.argv.slice(2);
const module=readFileSync(join(source,"components/VideoPlayer/vod/VodWatchProgress.brs"),"utf8");
const routine=module.match(/^function ResolveExplicitVodResume\([^\n]*\n[\s\S]*?^end function/m)?.[0];
assert.ok(routine,"Missing explicit resume contract");
const home=readFileSync(join(source,"components/HomeScreen/HomeScreen.brs"),"utf8");
const homeRoutines=["StartVodDetailPlayback","OfferVodResumeChoice","OnVodResumeChoice","RetireVodDetailWarning"].map(name=>{
  const method=home.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\n[\\s\\S]*?^end \\1","m"))?.[0];
  assert.ok(method,name);
  return method.replace('CreateObject("roSGNode", "StandardMessageDialog")',"FakeResumeDialog()");
});
const temp=mkdtempSync(join(tmpdir(),"xpr-resume-choice-"));
try {
  const file=join(temp,"probe.brs");
  writeFileSync(file,[routine,...homeRoutines,...["VodResumeChoiceFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));
  const result=runDirectedBrs(brs,["-r",temp,file],{encoding:"utf8",timeout:15000});
  assert.equal(result.status,0,result.stderr);
  assert.equal(result.stderr,"");
  console.log(result.stdout);
  assert.equal(result.stdout.match(/^PASS \{/gm)?.length,10);
  assert.match(result.stdout,/FAILURES= 0/);
} finally {rmSync(temp,{recursive:true,force:true});}
