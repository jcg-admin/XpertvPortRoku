/** Comprueba geometría de la región de video con nodos sintéticos. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,writeFileSync,rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
const [source,brs]=process.argv.slice(2);
// Estas pruebas de geometría modelan la preferencia vigente, no el Registry.
const formats=readFileSync(join(source,"source/ScreenModePreference.brs"),"utf8")
    .match(/^function ScreenFormats\([^\n]*\)[\s\S]*?^end function/m)?.[0];
assert.ok(formats,"Missing shared screen formats");
const preference=`function ScreenModePreference() as Integer
return m.screenModeIdx
end function`;
const module=readFileSync(join(source,"components/VideoPlayer/VideoViewportLayout.brs"),"utf8");
const spinner=readFileSync(join(source,"components/LoadingIndicator/LoadingIndicator.brs"),"utf8");
const temp=mkdtempSync(join(tmpdir(),"xpr-spinner-viewport-"));
try {
  const file=join(temp,"probe.brs");
  writeFileSync(file,[module,formats,preference,spinner,...["SpinnerViewportFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));
  const result=runDirectedBrs(brs,["-r",temp,file],{encoding:"utf8",timeout:15000});
  assert.equal(result.status,0,result.stderr); assert.equal(result.stderr,"");
  console.log(result.stdout);
  assert.equal(result.stdout.match(/^PASS \{/gm)?.length,7);
  assert.match(result.stdout,/FAILURES= 0/);
} finally {rmSync(temp,{recursive:true,force:true});}
