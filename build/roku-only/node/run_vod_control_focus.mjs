/** Verifica navegación real del control VOD con renderer y nodos sintéticos. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,rmSync,writeFileSync,existsSync} from "node:fs";
import {tmpdir} from "node:os";
import {join,resolve} from "node:path";
const [source,brs,phase="green"]=process.argv.slice(2);
assert.ok(["green","geometry-red","first-ok-red"].includes(phase));
const folder=join(source,"components/VideoPlayer");
const player=readFileSync(join(folder,"VideoPlayer.brs"),"utf8");
const path=join(folder,"VodControlFocus.brs");
const routines=existsSync(path)?readFileSync(path,"utf8"):"function HandleVodControlKey(key as String) as Boolean\nreturn false\nend function";
const hide=player.match(/^sub HideOSD\([^\r\n]*\)[\s\S]*?^end sub/m)?.[0];
const retire=player.match(/^sub RetireOsdTimer\([^\r\n]*\)[\s\S]*?^end sub/m)?.[0];
assert.ok(hide && retire);
const menu=["OpenPlayerMenu","ClosePlayerMenu","HandleMenuKey"].map(name=>player.match(new RegExp("^function "+name+"\\([^\\r\\n]*\\)[\\s\\S]*?^end function","m"))?.[0]);
assert.ok(menu.every(Boolean));
const temp=mkdtempSync(join(tmpdir(),"xpr-control-focus-"));
try {
  const file=join(temp,"Probe.brs");
  writeFileSync(file,[routines,hide,retire,...menu,...["VodControlFocusFixture.brs","check_value.brs"].map(n=>readFileSync(new URL("../../../tests/roku/"+n,import.meta.url),"utf8"))].join("\n"));
  const result=runDirectedBrs(brs,["-r",temp,file],{encoding:"utf8",timeout:15000});
  assert.ifError(result.error); assert.equal(result.status,0,result.stderr); assert.equal(result.stderr,"");
  console.log(result.stdout);
  if (existsSync(path)) {
    const home=readFileSync(join(source,"components/HomeScreen/HomeScreen.brs"),"utf8");
    assert.match(home,/if isVod and m\.player\.CallFunc\("HandleVodControlKey", key\) = true then return true/);
    const xml=readFileSync(join(folder,"VideoPlayer.xml"),"utf8");
    assert.match(xml,/<function name="HandleVodControlKey"\s*\/>/);
    assert.match(xml,/uri="pkg:\/components\/VideoPlayer\/VodControlFocus\.brs"/);
    if (phase === "green") {
      assert.match(xml,/<FocusFrame id="vodControlHighlight"[^>]*visible="false"/);
      for (const [id,uri] of [["vodSeekBackIcon","seek_back"],["vodSeekForwardIcon","seek_forward"],["vodPlayIcon","play"],["vodPauseIcon","pause"],["vodOptionsIcon","menu"]]) {
        assert.match(xml,new RegExp('<Poster id="' + id + '" uri="pkg:/images/ui/' + uri + '\\.png"'));
      }
    }
  }
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(m=>m[1]),phase==="geometry-red"? ["PASS","FAIL","FAIL","PASS","FAIL",...Array(11).fill("PASS"),"FAIL","PASS"]:phase==="first-ok-red"? ["PASS","FAIL",...Array(14).fill("PASS"),"FAIL","PASS"]:Array(43).fill("PASS"));
} finally {rmSync(temp,{recursive:true,force:true});}
