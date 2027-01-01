/** Proyecta títulos con los dos renderizadores productivos y nodos sintéticos. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";
const [source, brs, mode] = process.argv.slice(2);
const technicalSeason = mode === "technical-season-labels";
const favoriteDetail = mode === "detail-favorites";
const seriesResume = mode==="series-resume";
const compactCards = mode==="episode-compact";
const progressCards = mode === "episode-progress";
const cards = mode === "episode-cards";
const rail = mode === "detail-rail";
const related = mode === "related-movies" || mode === "related-malformed-type" || mode === "related-malformed-parent";
const malformedField = mode === "related-malformed-type" ? "programType" : mode === "related-malformed-parent" ? "seriesContentId" : related ? "both" : "";
const cinematic = mode === "cinematic-movie";
const red = mode === "episode-number-red";
const seasonRed = mode === "season-viewport-red";
assert.ok(source && brs);
const read = path => readFileSync(join(source, path), "utf8");
const home = read("components/HomeScreen/HomeScreen.brs");
const themed = read("source/VisualTheme.brs");
const symbols = ["RenderVodDetail", "RenderVodMiniBackdrop", "RenderVodPlayableDetail", "RenderVodSeriesDetail", "OpenVodEpisodeDetail", "EpisodeNumberText", "EpisodeSeasonKey", "HasPlayableEpisodeId", "VodSynopsis", "ApplyTileCodecBadge", "HandleVodDetailKey", "OnCodecProbeResult", "OnDetailCodecProbeResult", "RenderVodErrorPanel"];
if(rail) symbols.push("RenderRail");
if(cards) symbols.push("RememberVodEpisodeFocus","RestoreVodEpisodeFocus","EnterVodSeasonEpisodes","ReturnToVodSeriesDetail");
const helpers = symbols.map(name => {
  const match = home.match(new RegExp("^(sub|function) " + name + "\\([^\\n]*\\)[\\s\\S]*?^end \\1", "m"));
  assert.ok(match, name);
  return match[0];
});
const dir = mkdtempSync(join(tmpdir(), "xpr-detail-title-"));
try {
  const entry = join(dir, "Probe.brs");
  const fixtures = ["VodDetailTitleFixture.brs", "check_value.brs"].map(name => {
    let fixture=readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8");
    if(related && name === "VodDetailTitleFixture.brs")
      fixture=fixture.replace(/^sub CloseVodDetail\([^\n]*\)[\s\S]*?^end sub/m,"").replace(/^sub AddVodTechnicalTags\([^\n]*\)[\s\S]*?^end sub/m,"");
    if(cards) for(const symbol of ["RememberVodEpisodeFocus","EnterVodSeasonEpisodes","ReturnToVodSeriesDetail"]) fixture=fixture.replace(new RegExp("^sub "+symbol+"\\([^\\n]*\\)[\\s\\S]*?^end sub","m"),"");
    if(red && name === "VodDetailTitleFixture.brs")
      fixture=fixture.replace(/    m\.vodDetailSeasonIdx = 8\n    RenderVodDetail\(\)[\s\S]*?(?=end sub\n\nsub CheckCinematicDetail)/,"");
    return fixture;
  });
  const safeStr = read("source/ChannelUtilities.brs").match(/^function SafeStr\([^\n]*\)[\s\S]*?^end function/m)[0];
  const tern = themed.match(/^function Tern\([^\n]*\)[\s\S]*?^end function/m)[0];
  const artworkUrls = read("components/HomeScreen/CatalogPosterArtwork.brs").match(/^function ImageUrlsForItem\([^\n]*\)[\s\S]*?^end function/m)[0];
  const artworkSafety = ["UrlHost","IsSafeArtworkHost"].map(name=>read("components/HomeScreen/CatalogPosterArtwork.brs").match(new RegExp("^function "+name+"\\([^\\n]*\\)[\\s\\S]*?^end function","m"))[0]);
  const scopeCheck = read("source/WatchPersistence/WatchPersistenceContext.brs").match(/^function IsWatchScope\([^\n]*\)[\s\S]*?^end function/m)[0];
  const favoriteSource = read("components/HomeScreen/VodFavorites.brs");
  const pick = (code,name) => code.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1","m"))?.[0];
  const favoriteHelpers = [
    ...["VodFavoriteKind","VodFavoriteKey","VodFavoriteLabel","CurrentVodDetailFavorite","RenderVodDetailFavorite","AnnounceVodDetailFavorite","ApplyVodDetailFavorite","ToggleVodFavorite","ProjectVodFavoriteDescriptor","LoadVodFavoriteRows","IsVodFavoriteArtwork"].map(name=>pick(favoriteSource,name)?.replaceAll('CreateObject("roRegistrySection", "jglcustoms")',"FixtureDetailFavoriteRegistry()").replaceAll('CreateObject("roAudioGuide")',"FixtureFavoriteAudioGuide()")),
    ...["IsSeries","IsLocked","IsCatAdult","ReadFavoriteGroups","RecoverFavoriteStorage","PersistFavoriteStorage","FavoriteStorageMatches"].map(name=>pick(home,name)?.replaceAll("InStr(name,", "InStr(1,name,")),
    pick(read("components/HomeScreen/LiveFavorites.brs"),"LiveFavoriteRestrictionAllowed"),
    pick(read("source/ProtocolAndParentalControls.brs"),"HasVodSeasonRestrictionShape"),
    pick(read("components/HomeScreen/HomeContinueWatching.brs"),"HomeHistoryVodContentId"),
    pick(read("components/HomeScreen/HistoryDescriptor.brs"),"HistoryDescriptorText"),
    pick(read("components/HomeScreen/VodMetadataCache.brs"),"VodCacheArtwork")
  ].filter(Boolean);
  const relatedHelpers = related ? [
    ...["CloseVodDetail","AddVodTechnicalTags","CurrentVodPageCacheKey","VodCacheFocusId","UniqueVodCacheFocusIndex","RememberVodCacheFocus","IsVodSection"].map(name=>pick(home,name)),
    pick(read("source/WatchPersistence/WatchPersistenceContext.brs"),"WatchContextId"),
    pick(read("source/VodCatalogPageData.brs"),"CatalogRowLocalScopeAllowed"),
    read("source/CatalogViewport.brs"),
    read("source/VodBadgeLayout.brs"),
    pick(themed,"TextW"),pick(themed,"ThemeScaledSize"),
    read("components/HomeScreen/VodRelatedMovies.brs")
  ] : [];
  writeFileSync(entry, [...helpers, ...favoriteHelpers, ...relatedHelpers, `function FixtureRelatedMalformedField() as String\nreturn "${malformedField}"\nend function`, `function IncludeRelatedMovies() as Boolean\nreturn ${related}\nend function`, `function IncludeSeriesResumeAction() as Boolean\nreturn ${seriesResume}\nend function`, `function IncludeEpisodeCompactCards() as Boolean\nreturn ${compactCards}\nend function`, `function IncludeTechnicalSeasonLabels() as Boolean\nreturn ${technicalSeason}\nend function`, `function IncludeDetailFavorites() as Boolean\nreturn ${favoriteDetail}\nend function`, `function IncludeEpisodeProgressCards() as Boolean\nreturn ${progressCards}\nend function`, `function IncludeCinematicMovie() as Boolean\nreturn ${cinematic}\nend function`, `function IncludeDetailRail() as Boolean\nreturn ${rail}\nend function`, `function IncludeEpisodeCards() as Boolean\nreturn ${cards}\nend function`, `function IncludeSeasonOptionLabels() as Boolean\nreturn ${!red&&!seasonRed&&!cards}\nend function`, read("components/HomeScreen/VodDetailLayout.brs"), scopeCheck, artworkUrls, ...artworkSafety, read("source/VodMetadataPresentation.brs"), (read("components/VideoPlayer/vod/VodWatchProgress.brs")+"\n"+read("source/WatchPersistence/WatchProgressStore.brs")).replaceAll('CreateObject("roRegistrySection", "jglcustoms")', "FakeWatchRegistry()"), safeStr, tern,
    ...themed.split("\n").filter(line => /^function (THEME_|RAIL_W_)/.test(line)), ...fixtures].join("\n"));
  const result = runDirectedBrs(brs, ["-r", dir, entry], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]);
  if(related) assert.deepEqual(outcomes,Array(13).fill("PASS"));
  else if(technicalSeason) assert.deepEqual(outcomes,Array(11).fill("PASS"));
  else if(seriesResume) assert.deepEqual(outcomes,Array(6).fill("PASS"));
  else if(compactCards) assert.deepEqual(outcomes,Array(4).fill("PASS"));
  else if(favoriteDetail) assert.deepEqual(outcomes,Array(16).fill("PASS"));
  else if(progressCards) assert.deepEqual(outcomes,Array(5).fill("PASS"));
  else if(cinematic) assert.deepEqual(outcomes,Array(26).fill("PASS"));
  else if(rail) assert.deepEqual(outcomes,Array(9).fill("PASS"));
  else if(red) { assert.equal(outcomes.length,46); assert.equal(outcomes.filter(row=>row==="FAIL").length,3); }
  else if (seasonRed) { assert.equal(outcomes.length,48); assert.equal(outcomes.filter(row=>row==="FAIL").length,2); }
  else assert.deepEqual(outcomes, Array(cards ? 22 : 51).fill("PASS"));
  if (!related && !red && !seasonRed && !cards && !rail && !progressCards && !favoriteDetail && !compactCards && !seriesResume && !cinematic && !technicalSeason) {
    // Emulate only storage boxing with the real roInt wrapper supported by
    // BRS. The actual Roku roInteger type is unavailable in this interpreter.
    const sourceText=readFileSync(entry,"utf8");
    const assignment="choices[candidateId] = choices.Count()+1";
    assert.ok(sourceText.includes(assignment));
    writeFileSync(entry,sourceText.replace(assignment,"choices[candidateId] = BoxFixtureSeasonOption(choices.Count()+1)")+
      "\nfunction BoxFixtureSeasonOption(value as Object) as Object\nreturn value\nend function");
    const boxed=runDirectedBrs(brs,["-r",dir,entry],{encoding:"utf8",timeout:15000});
    assert.ifError(boxed.error);
    assert.equal(boxed.status,0,boxed.stderr);
    assert.equal(boxed.stderr,"");
    process.stdout.write(boxed.stdout);
    assert.deepEqual([...boxed.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]),Array(51).fill("PASS"));
  }
} finally {
  rmSync(dir, {recursive:true, force:true});
}
