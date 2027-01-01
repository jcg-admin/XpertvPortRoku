import {addLivePreviewOwnerFixture} from "./live_preview_owner_fixture.mjs";
/** Ejecuta juntos el permiso de retención y la geometría de producción. */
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
const player=join(source,"components/VideoPlayer");
const modules=["vod/VodRetainedPause.brs","VideoViewportLayout.brs"]
    .map(name=>readFileSync(join(player,name),"utf8"));
const home=readFileSync(join(source,"components/HomeScreen/HomeScreen.brs"),"utf8");
const close=home.match(/^sub ClosePlayer\([^\n]*\)[\s\S]*?^end sub/m)?.[0];
const resume=home.match(/^function ResumeRetainedVodDetail\([^\n]*\)[\s\S]*?^end function/m)?.[0];
assert.ok(close && resume);
assert.ok(close.indexOf('m.player.control = "stop"') >= 0);
assert.ok(close.indexOf('m.player.displayMode = "fullscreen"') > close.indexOf('m.player.control = "stop"'));
assert.ok(resume.indexOf('CallFunc("RestoreVodRetainedViewport"') >= 0);
assert.ok(resume.indexOf('CallFunc("ResumeVodRetainedPause"') > resume.indexOf('CallFunc("RestoreVodRetainedViewport"'));
const temp=mkdtempSync(join(tmpdir(),"xpr-retained-lifecycle-"));
try {
    const script=join(temp,"Probe.brs");
    writeFileSync(script,[...modules,formats,preference,...["RetainedViewportLifecycleFixture.brs","check_value.brs"].map(name=>
        readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));addLivePreviewOwnerFixture(script);
    const result=runDirectedBrs(brs,["-r",temp,script],{encoding:"utf8",timeout:15000});
    assert.ifError(result.error); assert.equal(result.status,0,result.stderr);
    assert.equal(result.stderr,"");
    console.log(result.stdout);
    assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]),Array(21).fill("PASS"));
    assert.match(result.stdout,/FAILURES= 0/);
} finally {rmSync(temp,{recursive:true,force:true});}
