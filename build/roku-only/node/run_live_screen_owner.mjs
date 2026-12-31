/** Ejecuta el contrato real del propietario LiveScreen sin red ni dispositivo. */
import assert from "node:assert/strict";
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {join} from "node:path";
import {tmpdir} from "node:os";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source,brs]=process.argv.slice(2);
const read=path=>readFileSync(join(source,path),"utf8");
const xml=read("components/LiveScreen/LiveScreen.xml");
const home=read("components/HomeScreen/HomeScreen.brs");
const adapter=read("components/HomeScreen/LivePreviewOwnerAdapter.brs");
assert.match(xml,/<component name="LiveScreen" extends="Group">/);
assert.match(read("components/HomeScreen/HomeScreen.xml"),/<LiveScreen id="liveScreen" visible="false" \/>/);
assert.match(adapter,/CallFunc\("ConfigureLivePreview",ticket\)/);
assert.match(adapter,/CallFunc\("RetireLivePreview"\)/);
assert.match(home,/if not PublishLivePreviewOwner\(ticket\) then return/);
assert.doesNotMatch(home,/m\.livePreviewOwner\s*=\s*\{/);
const root=mkdtempSync(join(tmpdir(),"xpr-live-screen-owner-"));
try {
 const script=join(root,"probe.brs");
 const fixture=name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8");
 const utilities=read("source/ChannelUtilities.brs");
 const routine=(name,body=utilities)=>body.match(new RegExp("^function "+name+"\\([^\\n]*\\)[\\s\\S]*?^end function","m"))[0];
 const checks=[routine("WatchContextId",read("source/WatchPersistence/WatchPersistenceContext.brs")),routine("IsWatchScope",read("source/WatchPersistence/WatchPersistenceContext.brs")),routine("HasVodSeasonRestrictionShape",read("source/ProtocolAndParentalControls.brs"))];
 writeFileSync(script,[read("components/LiveScreen/LiveScreen.brs"),routine("SafeStr"),routine("IsValidStr"),...checks,fixture("LiveScreenOwnerFixture.brs"),fixture("check_value.brs")].join("\n"));
 const result=runDirectedBrs(brs,["-r",root,script],{encoding:"utf8",timeout:15000});
 assert.ifError(result.error);assert.equal(result.status,0,result.stderr);assert.equal(result.stderr,"");
 process.stdout.write(result.stdout);
 assert.equal(result.stdout.match(/^PASS /gm)?.length,30);
 assert.doesNotMatch(result.stdout,/^FAIL /m);
 // El intérprete ejecuta un ámbito global; el doble enlaza las llamadas
 // internas de LiveScreen a su instancia para modelar dos nodos distintos.
 const bound=read("components/LiveScreen/LiveScreen.brs")
   .replace(/(= )ProjectPreviewItem\(/g,"$1m.ProjectPreviewItem(")
   .replace(/(identity:|or |if |= )PreviewIdentity\(/g,"$1m.PreviewIdentity(")
   .replace(/= ResolvePreviewRow\(/g,"= m.ResolvePreviewRow(")
   .replace(/not PreviewScopeAllowed\(/g,"not m.PreviewScopeAllowed(");
 const common=fixture("LiveScreenOwnerFixture.brs").split("sub Main()")[0];
 writeFileSync(script,[bound,adapter,routine("SafeStr"),routine("IsValidStr"),...checks,common,
   fixture("LiveScreenBridgeFixture.brs"),fixture("check_value.brs")].join("\n"));
 const bridge=runDirectedBrs(brs,["-r",root,script],{encoding:"utf8",timeout:15000});
 assert.ifError(bridge.error);assert.equal(bridge.status,0,bridge.stderr);assert.equal(bridge.stderr,"");
 process.stdout.write(bridge.stdout);
 assert.equal(bridge.stdout.match(/^PASS /gm)?.length,12);
 assert.doesNotMatch(bridge.stdout,/^FAIL /m);

} finally {rmSync(root,{recursive:true,force:true});}
