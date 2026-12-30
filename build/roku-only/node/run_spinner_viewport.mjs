/** Comprueba geometría de la región de video con nodos sintéticos. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,writeFileSync,rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
const [source,brs]=process.argv.slice(2);
const module=readFileSync(join(source,"components/VideoPlayer/VideoViewportLayout.brs"),"utf8");
const spinner=readFileSync(join(source,"components/LoadingIndicator.brs"),"utf8");
const temp=mkdtempSync(join(tmpdir(),"xpr-spinner-viewport-"));
try {
  const file=join(temp,"probe.brs");
  writeFileSync(file,[module,spinner,...["SpinnerViewportFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));
  const result=runDirectedBrs(brs,["-r",temp,file],{encoding:"utf8",timeout:15000});
  assert.equal(result.status,0,result.stderr); assert.equal(result.stderr,"");
  console.log(result.stdout);
  assert.equal(result.stdout.match(/^PASS \{/gm)?.length,7);
  assert.match(result.stdout,/FAILURES= 0/);
} finally {rmSync(temp,{recursive:true,force:true});}
