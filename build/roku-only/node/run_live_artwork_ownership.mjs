/** Caracteriza propiedad de imágenes Live y límites del inventario sin red. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
const [source,brs,phase]=process.argv.slice(2);
assert.ok(["red","green"].includes(phase));
const read=p=>readFileSync(join(source,p),"utf8");
const art=read("components/HomeScreen/CatalogPosterArtwork.brs");
const live=read("components/HomeScreen/LiveBrowserPresentation.brs");
const owned=live.includes("SetupGridPoster(art, previewArtwork");
const adapter=`function IncludeOwnedExtras() as Boolean
    return ${owned}
end function
sub SetupLiveProbe(p as Object, item as Object)
${owned?'SetupGridPoster(p,item,50,42,"scaleToFit")':'SetupPoster(p,item,50,42,"scaleToFit")'}
end sub
sub SendLiveProbe(p as Object, state as String)
${owned?'OnGridPosterLoadStatus(Notice(p,state))':'OnPosterLoadStatus(Notice(p,state))'}
end sub`;
const safe=read("source/ChannelUtilities.brs").match(/^function SafeStr\([^\n]*\)[\s\S]*?^end function/m)?.[0];
const fixture=readFileSync(new URL("../../../tests/roku/GridArtworkStateFixture.brs",import.meta.url),"utf8");
const temp=mkdtempSync(join(tmpdir(),"xpr-live-artwork-"));
try {
 const file=join(temp,"Probe.brs");
 writeFileSync(file,[art.replaceAll('CreateObject("roSGNode", "Timer")',"FakeGridTimer()"),adapter,safe,fixture.slice(0,fixture.indexOf("sub Main()")),...["LiveArtworkOwnershipFixture.brs","check_value.brs"].map(n=>readFileSync(new URL("../../../tests/roku/"+n,import.meta.url),"utf8"))].join("\n"));
 const result=runDirectedBrs(brs,["-r",temp,file],{encoding:"utf8",timeout:15000});
 assert.equal(result.status,0,result.stderr);assert.equal(result.stderr,"");
 console.log(result.stdout);
 const outcomes=[...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(x=>x[1]);
 assert.deepEqual(outcomes,phase==="red"?["FAIL","FAIL","FAIL","PASS","FAIL","FAIL"]:Array(13).fill("PASS"));
}finally{rmSync(temp,{recursive:true,force:true});}
