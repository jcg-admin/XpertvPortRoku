import {catalogRowContextSupport} from "./catalog_row_context_fixture.mjs";
/** Verifica filas de historial con un registro sintético en memoria. */
import {restrictionShape} from "./vod_restriction_fixture.mjs";
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red","green","shape-red","missing-key-green","nested-key-green","series-pair","scope","descriptor","legacy-restrictions","restriction-contract","confirmed-live","confirmed-storage-red","confirmed-storage-green","owner-red","owner-green","artwork-restart-red","artwork-restart-green","history-filter-red","history-filter-green","read-recovery-red","read-recovery-green","storage-artwork-red","storage-artwork-green","storage-artwork-conflict-red","overlay-history-red","overlay-history-green"].includes(phase));
function extract(filename, names) {
  const text = readFileSync(join(source, filename), "utf8");
  return names.map(name => {
    const matches = [...text.matchAll(new RegExp(
      "^(function|sub) " + name + "\\([^\\n]*\\)[\\s\\S]*?^end \\1\\b", "gmi"))];
    assert.equal(matches.length,1,name);
    return matches[0][0];
  });
}
const home = "components/HomeScreen/HomeScreen.brs";
const names = ["HistoryItems","HistoryAdd","ItemCode","IsLocked"];
if (/^function HasValidCatalogIdentity\(/m.test(readFileSync(join(source,home),"utf8"))) names.push("HasValidCatalogIdentity");
if (/^function HasValidHistoryIdentity\(/m.test(readFileSync(join(source,home),"utf8"))) names.push("HasValidHistoryIdentity");
if (/^function ReadRawHistoryRows\(/m.test(readFileSync(join(source,home),"utf8"))) names.push("ReadRawHistoryRows");
if (/^sub RefreshHistoryScope\(/m.test(readFileSync(join(source,home),"utf8"))) names.push("RefreshHistoryScope");
if (/^function ConfirmedHistoryStorageMatches\(/m.test(readFileSync(join(source,home),"utf8"))) names.push("ConfirmedHistoryStorageMatches","RestoreConfirmedHistoryStorage");
const history = extract(home, names).join("\n");
const watchFile = "source/WatchPersistence/WatchProgressStore.brs";
const watchSource = readFileSync(join(source,watchFile),"utf8");
const registry = 'CreateObject("roRegistrySection", "jglcustoms")';
assert.equal(history.split(registry).length,3);
const code = [
  restrictionShape(readFileSync(join(source,"source/ProtocolAndParentalControls.brs"),"utf8"),readFileSync(join(source,home),"utf8")),
  ...extract("source/WatchPersistence/WatchPersistenceContext.brs",["IsWatchScope"]),
  `function IncludeArtworkConflictCase() as Boolean\nreturn ${phase==="storage-artwork-green" || phase==="storage-artwork-conflict-red"}\nend function`,
  `function IncludeOverlaySnapshotCase() as Boolean\nreturn ${phase==="overlay-history-green"}\nend function`,
  `function IncludeHistoryOverlayCase() as Boolean\nreturn ${phase.startsWith("overlay-history-")}\nend function`,
  `function IncludeStorageArtworkCase() as Boolean\nreturn ${phase.startsWith("storage-artwork-")}\nend function`,
  `function IncludeHistoryReadRecoveryCase() as Boolean\nreturn ${phase.startsWith("read-recovery-")}\nend function`,
  `function IncludeHistoryFilter() as Boolean\nreturn ${phase.startsWith("history-filter-")}\nend function`,
  `function IncludeArtworkRestart() as Boolean\nreturn ${phase.startsWith("artwork-restart-")}\nend function`,
  `function IncludeLegacyHistoryStorage() as Boolean\nreturn ${phase==="confirmed-storage-red"}\nend function`,
  `function IncludeHistoryOwnerCase() as Boolean\nreturn ${phase.startsWith("owner-")}\nend function`,
  `function IncludeConfirmedHistoryStorageCase() as Boolean\nreturn ${phase.startsWith("confirmed-storage-")}\nend function`,
  `function IncludeConfirmedLiveHistory() as Boolean\nreturn ${phase === "confirmed-live"}\nend function`,
  `function IncludeRestrictionShapeCase() as Boolean\nreturn ${phase === "restriction-contract"}\nend function`,
  `function IncludeLegacyRestrictionsCase() as Boolean\nreturn ${phase === "legacy-restrictions"}\nend function`,
  `function IncludeHistoryDescriptorCase() as Boolean\nreturn ${phase === "descriptor"}\nend function`,
  `function IncludeHistoryScopeCase() as Boolean\nreturn ${phase === "scope"}\nend function`,
  `function IncludeSeriesPairCase() as Boolean\nreturn ${phase === "series-pair"}\nend function`,
  `function IncludeStoredShapeCase() as Boolean\nreturn ${phase !== "red"}\nend function`,
  `function IncludeMissingKeyCase() as Boolean\nreturn ${phase === "missing-key-green"}\nend function`,
  `function IncludeNestedKeyCase() as Boolean\nreturn ${phase === "nested-key-green"}\nend function`,
  history.replaceAll(registry,"FixtureRegistry()"),
  ...extract("source/ChannelUtilities.brs",["SafeStr"]),
  ...extract("components/HomeScreen/HomeScreen.brs",["HomeContinueWatchingRows","IsAvailableVodSeasonRow"]),
  readFileSync(join(source,"components/HomeScreen/HomeContinueWatching.brs"),"utf8"),
  ...extract(watchFile,[...(/^function IsWatchInteger\(/m.test(watchSource)?["IsWatchInteger"]:[]),"IsWatchProgressId","IsWatchProgressRecord"]),
  ...extract("components/HomeScreen/CatalogPosterArtwork.brs",["ImageUrlsForItem"]),
  ...((phase.startsWith("history-filter-") || phase.startsWith("overlay-history-")) ? [...extract(home,["ApplyVodFilter","IsVodFilterContext","IsVodSection"]),...extract("source/VisualTheme.brs",["Tern"])] : []),
  ...((phase.startsWith("artwork-restart-") || phase.startsWith("storage-artwork-")) ? extract(watchFile,[...(/^function WatchTrackLanguage\(/m.test(watchSource)?["WatchTrackLanguage"]:[]),"ProjectWatchRecord","WriteVodWatchRecord","VodWatchStorageMatches","RestoreVodWatchStorage","ReadVodWatchRecords","ReadVodWatchSnapshot"]).map(r=>r.replaceAll(registry,"FixtureRegistry()")) : []),
  ...(phase.startsWith("storage-artwork-") ? [
    ...extract(home,["ReadFavoriteGroups","FavSave","FavoriteStorageMatches","RecoverFavoriteStorage","PersistFavoriteStorage"]).map(r=>r.replaceAll(registry,"FixtureRegistry()")),
    ...extract("source/WatchPersistence/WatchPersistenceContext.brs",["WatchContextId"]),
    readFileSync(join(source,"components/HomeScreen/LiveFavorites.brs"),"utf8"),
    readFileSync(join(source,"components/SettingsScreen/SettingsStoragePresentation.brs"),"utf8")
  ] : []),
  ...(phase.startsWith("overlay-history-") ? [
    ...extract("components/MainScene/MainScene.brs",["OnShowSettings","OnSettingsAction"]).map(r=>r.replaceAll('m.homeScreen.CallFunc("RefreshHistoryScope", true)',"RefreshHistoryScope(true)").replaceAll('m.homeScreen.CallFunc("ResumeHistoryArtwork")',"' Artwork ownership is covered by run_history_artwork_hydration")),
    readFileSync(join(source,"components/MainScene/SceneOverlayNavigation.brs"),"utf8"),
    readFileSync(join(source,"components/SettingsScreen/SettingsStoragePresentation.brs"),"utf8")
  ] : []),
  ...extract("components/HomeScreen/VodMetadataCache.brs",["VodCacheArtwork","VodCacheMetadataRow","VodCacheMetadataScalar"]),
  ...extract(home,["HasPlayableEpisodeId"]),
  readFileSync(join(source,"components/HomeScreen/HistoryDescriptor.brs"),"utf8"),
  readFileSync(join(source,"source/CatalogSelection.brs"),"utf8"),
  ...["HistoryListIdentityFixture.brs","check_value.brs"].map(name => {
    let fixture=readFileSync(new URL("../../../tests/roku/" + name, import.meta.url),"utf8");
    if((phase.startsWith("artwork-restart-") || phase.startsWith("storage-artwork-")) && name==="HistoryListIdentityFixture.brs") fixture=fixture.replace(/^function ReadVodWatchSnapshot\([^\n]*\)[\s\S]*?^end function/m, "");
    return fixture;
  }),
];
const dir = mkdtempSync(join(tmpdir(),"xpr-history-identity-"));
try {
  const program = join(dir,"Probe.brs");
  code.push(...catalogRowContextSupport(source,code));
  writeFileSync(program,code.join("\n"));
  const result = runDirectedBrs(brs,["-r",dir,program],{encoding:"utf8",timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status,0,result.stderr);
  assert.equal(result.stderr,"");
  process.stdout.write(result.stdout);
  const marks = [...result.stdout.matchAll(/^(PASS|FAIL) /gm)].map(row => row[1]);
  if(phase.startsWith("overlay-history-")) {
    assert.equal(marks.length,phase==="overlay-history-green"?17:13);
    const failed=[...result.stdout.matchAll(/^FAIL (\{.*\})$/gm)].map(row=>JSON.parse(row[1]).label);
    assert.deepEqual(failed,phase.endsWith("-red") ? ["Owned Settings return retires stale History rows","Scope change under Settings retires predecessor and reads only successor"] : []);
  } else if(phase.startsWith("storage-artwork-")) {
    assert.equal(marks.length,phase==="storage-artwork-red"?21:25);
    const failed=[...result.stdout.matchAll(/^FAIL (\{.*\})$/gm)].map(row=>JSON.parse(row[1]).label);
    assert.deepEqual(failed,phase === "storage-artwork-red" ? ["Movie revisit retains the previous public cover","Confirmed Live revisit retains the previous public logo"] : phase === "storage-artwork-conflict-red" ? ["Protected matching legacy identity blocks artwork inheritance","Contradictory matching context blocks artwork inheritance"] : []);
  } else if(phase.startsWith("read-recovery-")) {
    assert.equal(marks.length,17);
    const failed=[...result.stdout.matchAll(/^FAIL (\{.*\})$/gm)].map(row=>JSON.parse(row[1]).label);
    assert.deepEqual(failed,phase.endsWith("-red") ? ["Reading after storage recovery restores previously saved history","Reading never recommits failed attempt or modifies foreign records","Repeated successful reads do not repeat recovery flush","Read recovery may roll back only its exact attempted bytes","Replacement during recovery flush remains inaccessible and guarded","Reading confirms original absence without writing a false history row"] : []);
  } else if(phase.startsWith("history-filter-")) {
    assert.equal(marks.length,11);
    const failed=[...result.stdout.matchAll(/^FAIL (\{.*\})$/gm)].map(row=>JSON.parse(row[1]).label);
    assert.deepEqual(failed,phase.endsWith("-red") ? ["H264-only history retains Live beside admitted H264","A Live-only saved history remains visible under H264-only"] : []);
  } else if(phase.startsWith("artwork-restart-")) {
    assert.equal(marks.length, 14);
    const failed=[...result.stdout.matchAll(/^FAIL (\{.*\})$/gm)].map(row=>JSON.parse(row[1]).label);
    assert.deepEqual(failed, phase.endsWith("-red") ? ["Nested public cover persists after reopen","Safe alternate cover survives a signed first candidate","Continuation after reopen retains nested cover"] : []);
  } else if(phase.startsWith("owner-")) {
    assert.equal(marks.length,18);
    const failed=[...result.stdout.matchAll(/^FAIL (\{.*\})$/gm)].map(row=>JSON.parse(row[1]).label);
    if(phase==="owner-red") assert.deepEqual(failed,["live","vod"].flatMap(kind=>["Stale history read cannot write ","History replacement preserves owner bytes ","History conflict denies consumption ","Successor cannot write through unsettled history ","Predecessor cannot overwrite foreign replacement ","Fresh runtime reads only actual successor history "].filter(label=>kind!=="vod"||label!=="History replacement preserves owner bytes ").map(label=>label+kind))); else assert.deepEqual(failed,[]);
  } else assert.deepEqual(marks, phase === "confirmed-storage-red" ? [...Array(6).fill("PASS"),"FAIL","FAIL","FAIL","FAIL","FAIL","FAIL","PASS","PASS"] : phase === "confirmed-storage-green" ? Array(14).fill("PASS") : phase === "red" ? ["FAIL","FAIL","PASS","PASS"] : phase === "shape-red" ? [...Array(4).fill("PASS"), "FAIL", "PASS"] : Array(phase === "confirmed-live" ? 12 : phase === "restriction-contract" ? 34 : phase === "legacy-restrictions" ? 10 : phase === "descriptor" ? 18 : phase === "scope" ? 17 : phase === "series-pair" ? 11 : ["missing-key-green", "nested-key-green"].includes(phase) ? 7 : 6).fill("PASS"));
  const failures = marks.filter(mark => mark === "FAIL").length;
  assert.match(result.stdout, new RegExp(`FAILURES= ${failures}\\s*$`));
  console.log(`SUMMARY ${phase} ${marks.filter(mark => mark === "PASS").length} PASS ${failures} FAIL`);
} finally {
  rmSync(dir,{recursive:true,force:true});
}
