import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,writeFileSync,rmSync} from "node:fs";
import {join} from "node:path";
import {tmpdir} from "node:os";
const [source,brs,phase="green"]=process.argv.slice(2);
const shelf=phase.startsWith("shelf-");
const home=readFileSync(join(source,"components/HomeScreen/HomeScreen.brs"),"utf8");
const theme=readFileSync(join(source,"source/VisualTheme.brs"),"utf8");
function routine(body,name) {
    const result=body.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1","m"));
    assert.ok(result,name);
    return result[0];
}
if (phase==="green" || shelf) {
    const xml=readFileSync(join(source,"components/HomeScreen/HomeScreen.xml"),"utf8");
    for (const id of ["railToggle","railToggleBg","railToggleFrame","railToggleLabel","brandMini"])
        assert.match(xml,new RegExp('id="'+id+'"'));
    assert.match(xml,/pkg:\/images\/brand_mini\.png/);
}
const work=mkdtempSync(join(tmpdir(),"xpr-catalog-rail-compact-"));
try {
    const script=join(work,"Probe.brs");
    const constants=theme.split("\n").filter(line=>/^function (THEME_|RAIL_W_)/.test(line));
    const routines=["RenderRail","Move","Select_","MoveBack","IsLiveSection","IsVodFavoriteShelf"];
    if(shelf) routines.push("ChooseCat","LoadItemsForCurrentCategory","LoadFavoriteShelf","IsCatAdult");
    const utility=shelf?[routine(readFileSync(join(source,"source/ChannelUtilities.brs"),"utf8"),"SafeStr")]:[];
    writeFileSync(script,[...routines.map(n=>routine(home,n).replaceAll("InStr(name,", "InStr(1,name,")),...utility,...constants,routine(theme,"ThemeScaledSize"),routine(theme,"TextW"),`function CheckFavoriteComposition() as Boolean\nreturn ${shelf}\nend function`,...["CatalogRailCompactFixture.brs","check_value.brs"].map(n=>readFileSync(new URL("../../../tests/roku/"+n,import.meta.url),"utf8"))].join("\n"));
    const result=runDirectedBrs(brs,["-r",work,script],{encoding:"utf8",timeout:15000});
    assert.ifError(result.error);assert.equal(result.status,0,result.stderr);assert.equal(result.stderr,"");
    process.stdout.write(result.stdout);
    assert.equal(result.stdout.match(/^PASS /gm)?.length,phase==="red"?18:phase==="shelf-red"?1:phase==="shelf-green"?3:27);
    assert.equal(result.stdout.match(/^FAIL /gm)?.length??0,phase==="red"?2:phase==="shelf-red"?2:0);
} finally {rmSync(work,{recursive:true,force:true});}
