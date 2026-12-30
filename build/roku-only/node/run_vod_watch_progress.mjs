import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join,resolve} from "node:path";
const [source,brs] = process.argv.slice(2);
const body = readFileSync(join(source,"components/VideoPlayer/vod/VodWatchProgress.brs"),"utf8")
  .replaceAll('CreateObject("roRegistrySection", "jglcustoms")',"FakeWatchRegistry()");
const terminal = body.includes("sub FinalizeVodWatchProgress(");
const adapter = `function HasWatchTerminal() as Boolean
return ${terminal}
end function
sub CompleteFixtureTerminal(state as String, now as Integer)
${terminal ? "FinalizeVodWatchProgress(state,now)" : ""}
end sub`;
const root = mkdtempSync(join(tmpdir(),"xpr-watch-progress-"));
try {
  const script = join(root,"probe.brs");
  writeFileSync(script,[body,adapter,...["VodWatchProgressFixture.brs","check_value.brs"].map(name =>
    readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));
  const result=runDirectedBrs(brs,["-r",root,script],{encoding:"utf8",timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status,0,result.stderr);
  assert.equal(result.stderr,"");
  console.log(result.stdout);
  assert.equal(result.stdout.match(/^PASS \{/gm)?.length,18);
  assert.match(result.stdout,/FAILURES= 0/);
} finally {rmSync(root,{recursive:true,force:true});}
