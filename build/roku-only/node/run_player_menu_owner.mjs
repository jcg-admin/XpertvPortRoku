/** Verifica el consumidor real del evento y el contrato de generación. */
import assert from "node:assert/strict";
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {join} from "node:path";
import {tmpdir} from "node:os";
import {runDirectedBrs} from "./directed_brs.mjs";
const [source,brs,phase="green"]=process.argv.slice(2);
assert.ok(source&&brs&&["red","green","owner-red","owner-green","missing-red","metadata-red","metadata-green","matched-red"].includes(phase));
const read=path=>readFileSync(join(source,path),"utf8");
const home=read("components/HomeScreen/HomeScreen.brs");
const player=read("components/VideoPlayer/VideoPlayer.brs");
const xml=read("components/VideoPlayer/VideoPlayer.xml");
const routine=(source,name)=>{
  const match=source.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1\\b","m"));
  assert.ok(match,name);return match[0];
};
const ownerParts=[
  ...["IsLocked","IsCatAdult","CanFavoriteLivePreview","IsLivePreviewCategoryProtected"].map(name=>routine(home,name).replaceAll("InStr(name,","InStr(1,name,")),
  ...["LivePreviewSnapshot","ResolveLivePreviewSelection","LivePreviewCandidates","PublishLivePreviewOwner"].map(name=>routine(read("components/HomeScreen/LivePreviewOwnerAdapter.brs"),name)),
  ...["LiveFavoriteIdentity","LiveFavoriteRestrictionAllowed","LiveFavoriteColumn","LiveFavoriteText","ProjectLiveFavoriteDescriptor"].map(name=>routine(read("components/HomeScreen/LiveFavorites.brs"),name)),
  ...["ReadLivePreview","ResolvePreviewRow","PreviewScalarId","PreviewIdentity","PreviewScopeAllowed","ConfigureLivePreview","ProjectPreviewItem"].map(name=>routine(read("components/LiveScreen/LiveScreen.brs"),name)),
  ...["WatchContextId","IsWatchScope"].map(name=>routine(read("source/WatchPersistence/WatchPersistenceContext.brs"),name)),
  routine(read("source/ProtocolAndParentalControls.brs"),"HasVodSeasonRestrictionShape"),
  routine(read("components/HomeScreen/VodMetadataCache.brs"),"VodCacheArtwork"),
  routine(read("source/PortalValueFormatting.brs"),"CoerceInteger"),
  routine(home,"ItemCode"),
  read("components/HomeScreen/HistoryDescriptor.brs"),
  routine(read("source/WatchPersistence/WatchProgressStore.brs"),"IsWatchProgressId"),
  routine(read("components/HomeScreen/CatalogPosterArtwork.brs"),"ImageUrlsForItem"),
  routine(home,"PlayLiveItem"),
  routine(home,"ToggleFavItem").replace("function ToggleFavItem(","function FixtureRealFavoriteImpl("),
  "function FixtureRealFavorite(row as Object,allowCategoryFallback as Boolean) as Dynamic\nreturn FixtureRealFavoriteImpl(row"+(home.includes("function ToggleFavItem(it as Object,")?",allowCategoryFallback":"")+")\nend function",
  "function IncludeMatchedMetadataCases() as Boolean\nreturn "+["owner-green","matched-red"].includes(phase)+"\nend function",
  "function IncludeMetadataCases() as Boolean\nreturn "+(phase.startsWith("metadata-")||phase==="owner-green"||phase==="matched-red")+"\nend function",
  "function IncludeHomeOwnerCases() as Boolean\nreturn "+(phase.startsWith("owner-")||phase==="missing-red"||phase.startsWith("metadata-")||phase==="matched-red")+"\nend function",
  "function IncludeMissingOwnerCases() as Boolean\nreturn "+["owner-green","missing-red","metadata-red","metadata-green","matched-red"].includes(phase)+"\nend function"
];
const consumer=home.match(/^sub OnPlayerMenuAction\([^\n]*\n[\s\S]*?^end sub\b/m);
assert.ok(consumer);
const dir=mkdtempSync(join(tmpdir(),"xpr-player-menu-owner-"));
try {
  const program=join(dir,"Probe.brs");
  writeFileSync(program,[consumer[0],...ownerParts,...["PlayerMenuOwnerFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));
  const result=runDirectedBrs(brs,["-r",dir,program],{encoding:"utf8",timeout:15000});
  assert.ifError(result.error);assert.equal(result.status,0,result.stderr);assert.equal(result.stderr,"");
  process.stdout.write(result.stdout);
  const checks=[...result.stdout.matchAll(/^(PASS|FAIL) /gm)].map(row=>row[1]);
  const expected=phase==="red"?["PASS","PASS",...Array(7).fill("FAIL"),"PASS","FAIL","PASS","FAIL","PASS"]:Array(14).fill("PASS");
  if(phase.startsWith("owner-")||phase==="missing-red"||phase.startsWith("metadata-")||phase==="matched-red") expected.push(...Array(7).fill(phase==="owner-red"?"FAIL":"PASS"));
  if(["owner-green","missing-red","metadata-red","metadata-green","matched-red"].includes(phase)) expected.push("PASS",...Array(2).fill(phase==="missing-red"?"FAIL":"PASS"),...Array(6).fill("PASS"));
  if(phase.startsWith("metadata-")||phase==="owner-green"||phase==="matched-red") expected.push(...(phase==="metadata-red"?["PASS","FAIL","FAIL","PASS","FAIL","FAIL","FAIL"]:Array(7).fill("PASS")));
  if(["owner-green","matched-red"].includes(phase)) expected.push(...(phase==="matched-red"?["FAIL","FAIL","PASS"]:Array(3).fill("PASS")));
  assert.deepEqual(checks,expected);
  if(phase==="green"||phase==="owner-green") {
    assert.match(xml,/<field id="menuAction"\s+type="string" alwaysNotify="true"\s*\/>/);
    assert.match(xml,/<field id="menuActionGeneration"\s+type="integer"\s*\/>/);
    assert.match(xml,/<field id="menuActionOwnerEpoch"\s+type="integer"\s*\/>/);
    assert.match(home,/ObserveField\("menuAction", "OnPlayerMenuAction", \["menuActionGeneration", "menuActionOwnerEpoch"\]\)/);
    const live=routine(home,"PlayLiveItem");
    const vod=routine(home,"StartVodPlayback");
    const close=routine(home,"ClosePlayer");
    for(const [body,boundary] of [[live,"PublishLivePreviewOwner(ticket)"],[vod,"RetireVodResumeSeason()"],[close,'m.player.control = "stop"']]){
      const epoch=body.indexOf("m.player.menuActionOwnerEpoch++");
      assert.ok(epoch>=0 && epoch<body.indexOf(boundary));
    }
    const increments=[...player.matchAll(/m\.vodGen = m\.vodGen \+ 1/g)];
    const advances=[...player.matchAll(/m\.vodGen = m\.vodGen \+ 1\n\s+m\.top\.menuActionGeneration = m\.vodGen/g)];
    assert.equal(increments.length,4);
    assert.equal(advances.length,increments.length);
  }
} finally {rmSync(dir,{recursive:true,force:true});}
