/** Ejecuta la composición productiva de la lista vertical de categorías. */
import assert from "node:assert/strict";
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";
const [source,brs,phase="green"]=process.argv.slice(2);
assert.ok(["red","green"].includes(phase));
const home=readFileSync(join(source,"components/HomeScreen/HomeScreen.brs"),"utf8");
const actual=home.match(/^sub RenderLiveCategories\([^\n]*\)[\s\S]*?^end sub/m);
assert.ok(actual);
const fullGuide=home.match(/^sub RenderFullLivePanel\([^\n]*\)[\s\S]*?^end sub/m);
assert.ok(fullGuide);
const xml=readFileSync(join(source,"components/HomeScreen/HomeScreen.xml"),"utf8");
const interp=xml.match(/keyValue="(\[\[.*?\]\])"\s+fieldToInterp="liveCatOverlay\.translation"/);
assert.ok(interp);
const offset=Math.min(...JSON.parse(interp[1]).map(point=>point[0]));
const config="function IncludeFullGuide() as Boolean\nreturn "+(phase==="green")+"\nend function\nfunction GuideSlideOffset() as Integer\nreturn "+offset+"\nend function";
const fixture=name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8");
const root=mkdtempSync(join(tmpdir(),"xpr-live-overlay-focus-"));
try {
  const entry=join(root,"Probe.brs");writeFileSync(entry,[actual[0],fullGuide[0],config,fixture("LiveOverlayFocusFixture.brs"),fixture("check_value.brs")].join("\n"));
  const result=runDirectedBrs(brs,["-r",root,entry],{encoding:"utf8",timeout:15000});
  assert.ifError(result.error);assert.equal(result.status,0,result.stderr);assert.equal(result.stderr,"");
  process.stdout.write(result.stdout);
  const marks=[...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]);
  assert.deepEqual(marks,phase==="red"?["FAIL","FAIL","PASS","PASS","FAIL","FAIL","PASS","PASS","PASS","PASS","FAIL"]:Array(18).fill("PASS"));
  assert.match(result.stdout,phase==="red"?/FAILURES= 5\s*$/:/FAILURES= 0\s*$/);
}finally{rmSync(root,{recursive:true,force:true});}
