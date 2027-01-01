/** Verifica los nodos de foco creados por catálogo y guía de Vivo. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {existsSync,mkdtempSync,readFileSync,writeFileSync,rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
const [source,brs,mode="green"]=process.argv.slice(2);
assert.ok(["red","green","layout-red","search-identity"].includes(mode));
const read=path=>readFileSync(join(source,path),"utf8");
const home=read("components/HomeScreen/HomeScreen.brs");
const names=["MakeTileGrid","RenderFullLivePanel","ApplyTileCodecBadge","CategoryDisplayName","VisRows","IsVodSection"];
const routines=names.map(name=>{
    const result=home.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1","m"));
    assert.ok(result,name);
    return result[0];
});
const modulePath="components/HomeScreen/CatalogTileLayout.brs";
const boundedLayout=existsSync(join(source,modulePath));
const includeLayout=boundedLayout || mode==="layout-red";
const searchIdentity=mode==="search-identity";
if(boundedLayout) routines.push(read(modulePath));
routines.push(`function IncludeSearchTileIdentity() as Boolean\nreturn ${searchIdentity}\nend function`,
              `function IncludeSafeGridLayout() as Boolean\nreturn ${includeLayout}\nend function`,
              `function UsesSafeGridLayout() as Boolean\nreturn ${boundedLayout}\nend function`);
const theme=read("source/VisualTheme.brs").replace(/^function ThemeFont\([^\n]*\)[\s\S]*?^end function\s*/m,"");
const fixture=name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8");
const work=mkdtempSync(join(tmpdir(),"xpr-catalog-rectangular-focus-"));
try {
    const entry=join(work,"Probe.brs");
    writeFileSync(entry,[...routines,theme,fixture("CatalogRectangularFocusFixture.brs"),fixture("check_value.brs")].join("\n"));
    const result=runDirectedBrs(brs,["-r",work,entry],{encoding:"utf8",timeout:15000});
    assert.ifError(result.error);assert.equal(result.status,0,result.stderr);assert.equal(result.stderr,"");
    process.stdout.write(result.stdout);
    const outcomes=[...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]);
    const legacy=mode==="red"?["FAIL","PASS","FAIL","PASS","FAIL","FAIL","PASS"]:Array(7).fill("PASS");
    const layout=mode==="layout-red"?["FAIL","PASS","FAIL","FAIL","PASS"]:Array(5).fill("PASS");
    assert.deepEqual(outcomes,searchIdentity?[...legacy,...layout,...Array(3).fill("PASS")]:includeLayout?[...legacy,...layout]:legacy);
} finally {rmSync(work,{recursive:true,force:true});}
