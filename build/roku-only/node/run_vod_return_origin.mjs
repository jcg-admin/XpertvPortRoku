import {addLivePreviewOwnerFixture} from "./live_preview_owner_fixture.mjs";
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,writeFileSync,rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join,resolve} from "node:path";
const [source,brs]=process.argv.slice(2);
const home=readFileSync(join(source,"components/HomeScreen/HomeScreen.brs"),"utf8");
const close=home.match(/^sub ClosePlayer\([^\n]*\n[\s\S]*?^end sub/m)?.[0];
assert.ok(close);
const temp=mkdtempSync(join(tmpdir(),"xpr-vod-return-"));
try {
 const script=join(temp,"Probe.brs");
 writeFileSync(script,[close,...["VodReturnOriginFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));addLivePreviewOwnerFixture(script);
 const result=runDirectedBrs(brs,["-r",temp,script],{encoding:"utf8",timeout:15000});
 assert.equal(result.status,0,result.stderr);
 assert.equal(result.stderr,"");
 console.log(result.stdout);
 assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]),Array(5).fill("PASS"));
 assert.ok(close.indexOf('CallFunc("CommitVodReturnProgress"') < close.indexOf('m.player.control = "stop"'));
 assert.ok(close.indexOf('m.player.control = "stop"') < close.indexOf("m.player.visible = false"));
} finally {rmSync(temp,{recursive:true,force:true});}
