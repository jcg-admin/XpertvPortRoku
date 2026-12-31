import {liveCatalogContextFunctions} from "./live_catalog_context_fixture.mjs";
/** Comprueba callbacks productivos de categorías y canales ante alcance contradictorio. */
import assert from "node:assert/strict";
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";
import {liveCatalogCacheFunctions} from "./live_catalog_cache_fixture.mjs";
const [source,brs,phase="green"]=process.argv.slice(2);
assert.ok(["red","green","mixed-admission-red","mixed-admission-green","column-provider-red","column-provider-green"].includes(phase));
const home=readFileSync(join(source,"components/HomeScreen/HomeScreen.brs"),"utf8");
const routine=name=>{
    const entry=home.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1\\b","m"));
    assert.ok(entry,name);return entry[0];
};
const provider=phase.startsWith("column-provider-");
const mixed=phase.startsWith("mixed-admission-");
const portal=readFileSync(join(source,"source/PortalService/PortalSessionState.brs"),"utf8");
const parts=[portal.match(/^function CurrentPortalCatalogContext\([^\n]*\)[\s\S]*?^end function/m)[0],"function IncludeColumnProvider() as Boolean\nreturn "+provider+"\nend function",`function IncludeMixedAdmission() as Boolean\nreturn ${mixed}\nend function`,...["OnCategoriesResp","OnCategoriesError","OnItemsResp","LiveCategoryArray"].map(routine),...["LiveCatalogRowScopeFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))];
if (phase==="mixed-admission-green") {
    const admission=routine("ResolveLiveCatalogAdmission");
    assert.doesNotMatch(admission,/\bm\.|RenderGrid\(|SetGridError\(|RememberLiveCatalogCacheEntry\(/);
    for (const name of ["OnCategoriesResp","OnItemsResp"]) {
        const callback=routine(name);
        assert.match(callback,/ResolveLiveCatalogAdmission\(/);
        assert.doesNotMatch(callback,/\.childColumnList|\.channelList|\.liveList|AdmitLiveCatalogRows\(/);
    }
}
parts.push(...liveCatalogCacheFunctions(source,parts));
    parts.push(...liveCatalogContextFunctions(source,parts));
const dir=mkdtempSync(join(tmpdir(),"xpr-live-catalog-scope-"));
try{
    const entry=join(dir,"Probe.brs");writeFileSync(entry,parts.join("\n"));
    const result=runDirectedBrs(brs,["-r",dir,entry],{encoding:"utf8",timeout:15000});
    assert.ifError(result.error);assert.equal(result.status,0,result.stderr);assert.equal(result.stderr,"");process.stdout.write(result.stdout);
    const marks=[...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]);
    assert.deepEqual(marks,provider?[...Array(10).fill("PASS"),...(phase.endsWith("-red")?["FAIL","FAIL","FAIL","FAIL","PASS","FAIL"]:Array(6).fill("PASS"))]:phase==="red"?Array(8).fill("FAIL").concat(["PASS","FAIL"]):mixed?[...Array(10).fill("PASS"),...(phase.endsWith("-red")?["FAIL","PASS","FAIL","FAIL","FAIL","PASS","FAIL","FAIL","FAIL","FAIL","FAIL"]:Array(11).fill("PASS"))]:Array(10).fill("PASS"));
    assert.match(result.stdout,new RegExp("FAILURES= "+marks.filter(mark=>mark==="FAIL").length+"\\s*$"));
}finally{rmSync(dir,{recursive:true,force:true});}
