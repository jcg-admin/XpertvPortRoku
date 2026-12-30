import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,writeFileSync,rmSync} from "node:fs";
import {join} from "node:path";
import {tmpdir} from "node:os";
const [source,brs,phase="green"]=process.argv.slice(2);
const home=readFileSync(join(source,"components/HomeScreen/HomeScreen.brs"),"utf8");
const theme=readFileSync(join(source,"source/VisualTheme.brs"),"utf8");
function routine(body,name) {
    const result=body.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1","m"));
    assert.ok(result,name);
    return result[0];
}
if (phase==="green") {
    const xml=readFileSync(join(source,"components/HomeScreen/HomeScreen.xml"),"utf8");
    for (const id of ["railToggle","railToggleBg","railToggleFrame","railToggleLabel","brandMini"])
        assert.match(xml,new RegExp('id="'+id+'"'));
    assert.match(xml,/pkg:\/images\/brand_mini\.png/);
}
const work=mkdtempSync(join(tmpdir(),"xpr-catalog-rail-compact-"));
try {
    const script=join(work,"Probe.brs");
    const constants=theme.split("\n").filter(line=>/^function (THEME_|RAIL_W_)/.test(line));
    writeFileSync(script,[...["RenderRail","Move","Select_","MoveBack","IsLiveSection"].map(n=>routine(home,n)),...constants,...["CatalogRailCompactFixture.brs","check_value.brs"].map(n=>readFileSync(new URL("../../../tests/roku/"+n,import.meta.url),"utf8"))].join("\n"));
    const result=runDirectedBrs(brs,["-r",work,script],{encoding:"utf8",timeout:15000});
    assert.ifError(result.error);assert.equal(result.status,0,result.stderr);assert.equal(result.stderr,"");
    process.stdout.write(result.stdout);
    assert.equal(result.stdout.match(/^PASS /gm)?.length,phase==="red"?6:14);
    assert.equal(result.stdout.match(/^FAIL /gm)?.length??0,phase==="red"?8:0);
} finally {rmSync(work,{recursive:true,force:true});}
