/** Comprueba el ciclo de foco y el contrato existente de recuperación técnica. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";

const [source,brs,phase]=process.argv.slice(2);
assert.ok(["red","green","reset-green"].includes(phase));
function readDebug(extension) {
    const paths = ["components/DebugScreen/DebugScreen.", "components/DebugScreen."].map(
        stem => join(source, stem + extension)).filter(existsSync);
    assert.equal(paths.length, 1, "Missing or ambiguous DebugScreen member");
    return readFileSync(paths[0], "utf8");
}
const product=readDebug("brs");
const xml=readDebug("xml");
if (phase !== "red") {
    for (let i=0;i<3;i++) {
        const y=678+i*72;
        assert.match(xml,new RegExp(`<FocusFrame id="dbgFrame${i}" translation="\\[260, ${y}\\]" frameWidth="1400" frameHeight="64" visible="false"`));
    }
    assert.doesNotMatch(xml,/cuenta nueva|Renovar cuenta/);
}
const routines=[...product.matchAll(/^(sub|function) (?:OnShown|Highlight|onKeyEvent|Activate|CancelDebugReset|ShowTechnicalResetFailure)\([^\n]*\)[\s\S]*?^end \1/gm)].map(row=>row[0]);
assert.ok(routines.length>=4);
if(phase==="reset-green") {
  assert.ok(routines.some(routine=>routine.startsWith("sub ShowTechnicalResetFailure(")));
  assert.match(xml,/<function name="ShowTechnicalResetFailure"\s*\/>/);
}
const lab=mkdtempSync(join(tmpdir(),"xpr-debug-interaction-"));
try {
    const entry=join(lab,"Probe.brs");
    writeFileSync(entry,[...routines,"function CheckResetFailureNotice() as Boolean\nreturn "+(phase==="reset-green")+"\nend function",...["DebugScreenInteractionFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));
    const result=runDirectedBrs(brs,["-r",lab,entry],{encoding:"utf8",timeout:15000});
    assert.ifError(result.error);
    assert.equal(result.status,0,result.stderr);
    assert.equal(result.stderr,"");
    console.log(result.stdout);
    const rows=[...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]);
    assert.equal(rows.length,phase==="reset-green"?18:16);
    if (phase==="red") assert.ok(rows.includes("FAIL"));
    else assert.deepEqual(rows,Array(phase==="reset-green"?18:16).fill("PASS"));
} finally {rmSync(lab,{recursive:true,force:true});}
