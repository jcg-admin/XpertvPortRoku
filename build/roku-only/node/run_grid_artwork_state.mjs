/** Ejecuta estados de arte de cuadrícula con nodos sintéticos sin abrir URLs. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
const [source,brs]=process.argv.slice(2);
const read=p=>readFileSync(join(source,p),"utf8");
const art=read("components/HomeScreen/CatalogPosterArtwork.brs");
const legacy=!(art.includes("sub SetupGridPoster("));
const adapter=legacy ? `sub SetupGridPoster(p as Object, item as Object, w as Integer, h as Integer, display as String)
SetupPoster(p,item,w,h,display)
end sub
sub OnGridPosterLoadStatus(event as Object)
OnPosterLoadStatus(event)
end sub
sub OnGridArtworkVisibility(event as Object)
end sub
sub OnGridArtworkDeadline(event as Object)
end sub
sub RetireGridPosterArtwork()
end sub` : "";
const safe=read("source/ChannelUtilities.brs").match(/^function SafeStr\([^\n]*\)[\s\S]*?^end function/m)?.[0];
const temp=mkdtempSync(join(tmpdir(),"xpr-grid-artwork-"));
try {
 const file=join(temp,"Probe.brs");
 const fixtures=["GridArtworkStateFixture.brs","check_value.brs"].map(n=>readFileSync(new URL("../../../tests/roku/"+n,import.meta.url),"utf8"));
 writeFileSync(file,[art.replaceAll('CreateObject("roSGNode", "Timer")',"FakeGridTimer()"),adapter,safe,...fixtures].join("\n"));
 const result=runDirectedBrs(brs,["-r",temp,file],{encoding:"utf8",timeout:15000});
 assert.equal(result.status,0,result.stderr); assert.equal(result.stderr,"");
 if (!legacy) {
   const home=read("components/HomeScreen/HomeScreen.brs");
   assert.match(home,/SetupGridPoster\(img, it, TILE_W\(\), tileH, "scaleToFill"\)/);
   assert.equal((home.match(/RetireGridPosterArtwork\(\)\s*m\.gridArea\.RemoveChildren/g)||[]).length,2);
 }
 console.log(result.stdout); assert.equal(result.stdout.match(/^PASS \{/gm)?.length,14); assert.match(result.stdout,/FAILURES= 0/);
}finally{rmSync(temp,{recursive:true,force:true});}
