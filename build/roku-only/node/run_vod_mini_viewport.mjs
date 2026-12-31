/** Verifica la geometría del mismo renderer con pausa y dueño sintéticos. */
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
const code=readFileSync(join(source,"components/VideoPlayer/VideoViewportLayout.brs"),"utf8");
const adapter=code.includes("function PresentVodRetainedViewport(")?"":`function PresentVodRetainedViewport(contentId as String, seriesId as String) as Dynamic
return invalid
end function
function RestoreVodRetainedViewport(contentId as String, seriesId as String) as Boolean
return false
end function`;
const home=readFileSync(join(source,"components/HomeScreen/HomeScreen.brs"),"utf8");
const backdrop=home.match(/^sub RenderVodMiniBackdrop\([^\n]*\)[\s\S]*?^end sub/m)?.[0];
assert.ok(backdrop,"Missing aperture presentation");
const xml=readFileSync(join(source,"components/HomeScreen/HomeScreen.xml"),"utf8");
assert.ok(xml.indexOf('<VideoPlayer id="player"') < xml.indexOf('<Group id="vodDetailOverlay"'));
const temp=mkdtempSync(join(tmpdir(),"xpr-mini-viewport-"));
try {
 const file=join(temp,"Probe.brs");
 writeFileSync(file,[code,formats,preference,adapter,backdrop,...["VodMiniViewportFixture.brs","check_value.brs"].map(n=>readFileSync(new URL("../../../tests/roku/"+n,import.meta.url),"utf8"))].join("\n"));
 const result=runDirectedBrs(brs,["-r",temp,file],{encoding:"utf8",timeout:15000});
 assert.equal(result.status,0,result.stderr); assert.equal(result.stderr,"");
 console.log(result.stdout); assert.equal(result.stdout.match(/^PASS \{/gm)?.length,10); assert.match(result.stdout,/FAILURES= 0/);
}finally{rmSync(temp,{recursive:true,force:true});}
