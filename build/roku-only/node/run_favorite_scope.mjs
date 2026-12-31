import {addLivePreviewOwnerFixture} from "./live_preview_owner_fixture.mjs";
import {restrictionShape} from "./vod_restriction_fixture.mjs";
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,writeFileSync,rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join,resolve} from "node:path";
const [source,brs]=process.argv.slice(2);
const home=readFileSync(join(source,"components/HomeScreen/HomeScreen.brs"),"utf8");
const utils=readFileSync(join(source,"source/ChannelUtilities.brs"),"utf8");
const context=readFileSync(join(source,"source/WatchPersistence/WatchPersistenceContext.brs"),"utf8");
const routine=(body,name)=>body.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\n[\\s\\S]*?^end \\1","m"))?.[0];
const code=["FavLoad","FavSave","ItemCode","HasValidCatalogIdentity","IsLocked","OnPinVerifyButton"].map(n=>routine(home,n).replaceAll('CreateObject("roRegistrySection", "jglcustoms")',"FixtureRegistry()"));
for(const n of ["FavoriteStorageMatches","RecoverFavoriteStorage","PersistFavoriteStorage"]) if(routine(home,n)) code.push(routine(home,n));
code.push(routine(home,"RetirePinContext")??"sub RetirePinContext()\nend sub");
if (routine(home,"ReadFavoriteGroups")) code.push(routine(home,"ReadFavoriteGroups"));
code.push(routine(utils,"SafeStr"),routine(context,"IsWatchScope"));
if (routine(home,"RetirePinContext")) {
 const retire=routine(home,"RetirePlaybackContext");
 const start=routine(home,"OnStart");
 assert.ok(retire.includes("RetirePinContext()"));
 assert.match(start,/FavLoad\(true\)/);
}
if(home.includes("ProjectLiveFavoriteDescriptor(")) code.push(readFileSync(join(source,"components/HomeScreen/LiveFavorites.brs"),"utf8"),restrictionShape(readFileSync(join(source,"source/ProtocolAndParentalControls.brs"),"utf8"),home),routine(context,"WatchContextId"),routine(readFileSync(join(source,"components/HomeScreen/VodMetadataCache.brs"),"utf8"),"VodCacheArtwork"));
const work=mkdtempSync(join(tmpdir(),"xpr-favorite-scope-"));
try {
 const script=join(work,"Probe.brs");
 writeFileSync(script,[...code,...["FavoriteScopeFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));addLivePreviewOwnerFixture(script);
 const result=runDirectedBrs(brs,["-r",work,script],{encoding:"utf8",timeout:15000});
 assert.equal(result.status,0,result.stderr);
 assert.equal(result.stderr,"");
 console.log(result.stdout);
 assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]),Array(12).fill("PASS"));
} finally {rmSync(work,{recursive:true,force:true});}
