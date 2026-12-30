import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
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
const work=mkdtempSync(join(tmpdir(),"xpr-retained-pause-"));
try {
 const script=join(work,"Probe.brs");
 writeFileSync(script,[body,...["VodRetainedPauseFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));
 const result=spawnSync(resolve(brs),["-r",work,script],{encoding:"utf8",timeout:15000});
 assert.equal(result.status,0,result.stderr);
 assert.equal(result.stderr,"");
 console.log(result.stdout);
 assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]),Array(11).fill("PASS"));
} finally {rmSync(work,{recursive:true,force:true});}
