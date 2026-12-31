import {addVodDetailOwnerFixture} from "./vod_detail_owner_fixture.mjs";
import {searchCatalogContextFunctions} from "./live_catalog_context_fixture.mjs";
import {catalogRowContextSupport} from "./catalog_row_context_fixture.mjs";
/** Ejecuta selección y propiedad de temporadas con tareas sintéticas. */
import {restrictionShape} from "./vod_restriction_fixture.mjs";
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
const [source, brs, mode = "green"] = process.argv.slice(2);
const composite = mode === "search-composite";
assert.ok(source && brs);
const read = path => readFileSync(join(source, path), "utf8");
const home = read("components/HomeScreen/HomeScreen.brs");
const helper = (code, name) => {
  const match = code.match(new RegExp("^(sub|function) " + name +
    "\\([^\\n]*\\)[\\s\\S]*?^end \\1", "m"));
  assert.ok(match, name);
  return match[0];
};
const names = ["OpenVodDetail", "IsSeries", "VodContentVersion", "ApplyVodDetailData", "ApplyVodSeasonData","BuildVodSeasons", "EpisodeSeasonKey", "OnVodDetailResp", "OnVodDetailError",
  "TakeVodDetailTask", "RetireVodDetailTask", "StartVodDetailRequest", "HasPlayableEpisodeId",
  "HandleVodDetailKey", "OpenVodEpisodeDetail", "ReturnToVodSeriesDetail", "StartVodDetailPlayback", "CloseVodDetail", "IsLocked"];
const helpers = ["EnterVodSeasonEpisodes", "CancelVodSeasonRequest", "FinishVodSeasonResponse", "IsAvailableVodSeasonRow", "LogVodDetailTrace", "RememberVodEpisodeFocus", "RestoreVodEpisodeFocus"];
const code = [
  restrictionShape(read("source/ProtocolAndParentalControls.brs"),home),
  `function IncludeSeasonIdentity() as Boolean\nreturn ${mode === "season-identity"}\nend function`,
  `function IncludeSearchComposite() as Boolean\nreturn ${composite}\nend function`,
  `function IncludeDetailCoalescing() as Boolean\nreturn ${mode.startsWith("detail-inflight-") || mode === "detail-provider-red"}\nend function`,
  `function IncludeDetailProvider() as Boolean\nreturn ${mode === "detail-inflight-green" || mode === "detail-provider-red"}\nend function`,
  `function IncludeMetadataCache() as Boolean\nreturn ${mode.startsWith("metadata-cache")}\nend function`,
  `function IncludeHorizontalRail() as Boolean\nreturn ${mode === "horizontal-rail"}\nend function`,
  `function IncludeEpisodeOrder() as Boolean\nreturn ${mode === "episode-order"}\nend function`,
  `function IncludeSeasonOrder() as Boolean\nreturn ${mode.startsWith("season-order-")}\nend function`,
  `function IncludeSeasonOwnership() as Boolean\nreturn ${mode === "season-order-green"}\nend function`,
  `function IncludeArtworkChain() as Boolean\nreturn ${mode.startsWith("art-chain-")}\nend function`,
  `function IncludeEpisodeArtworkFallback() as Boolean\nreturn ${mode.startsWith("artwork-")}\nend function`,
  `function IncludeDuplicateSeasonDirectory() as Boolean\nreturn ${mode === "duplicate-directory"}\nend function`,
  `function IncludeMalformedSeason() as Boolean\nreturn ${mode === "malformed-season"}\nend function`,
  `function IncludeEmptySeasonFocus() as Boolean\nreturn ${mode === "empty-season-focus"}\nend function`,
  ...names.map(name => helper(home, name)),
  ...helpers.filter(name => home.includes(name + "(")).map(name => helper(home, name)),
  read("source/VodSeasonPresentation.brs"),
  read("components/HomeScreen/VodMetadataCache.brs"),
  helper(read("source/PortalService/PortalSessionState.brs"),"CurrentPortalCatalogContext"),
  `function IncludeMetadataProvider() as Boolean\nreturn ${mode === "metadata-cache" || mode === "metadata-cache-provider-red"}\nend function`,
  ...["IsWatchScope","WatchContextId"].map(name => helper(read("source/WatchPersistence/WatchPersistenceContext.brs"),name)),
  ...["VodRawValue","VodTextValue", "ChooseVodSynopsis", "VodSynopsisText"].map(name => helper(read("source/VodMetadataPresentation.brs"),name)),
  helper(read("source/ChannelUtilities.brs"),"SafeStr"),
  ...["VodSeasonIdsFixture.brs","check_value.brs"].map(name =>
    readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8")),
];
if (composite) {
  for (const name of ["Select_","OpenItem","ApplyVodFilter","ItemCode","IsVodSection","IsLiveSection"]) code.push(helper(home,name));
  const search=read("components/HomeScreen/SearchCatalog.brs");
  for (const name of ["RunSearch","RetireSearchTask","LoadSearchPage","TakeOwnedSearchTask","OnSearchResp","ResolveSearchPageAdmission","AppendSearchRows","FinishSearchPageFailure","SearchRowKey","MergeSearchPageRows","RequestMoreSearchResults"]) code.push(helper(search,name));
  code.push(helper(read("source/VodCatalogPageData.brs"),"IsMergeableVodRow"),helper(read("source/VodCatalogPageData.brs"),"MergeVodPageRows"),readFileSync(new URL("../../../tests/roku/SearchDetailCompositeSupport.brs",import.meta.url),"utf8"));
}
const work = mkdtempSync(join(tmpdir(), "xpr-season-ids-"));
try {
  const file = join(work, "Probe.brs");
  code.push(...catalogRowContextSupport(source,code));
  if (composite) code.push(...searchCatalogContextFunctions(source,code));
  writeFileSync(file, code.join("\n"));addVodDetailOwnerFixture(file);
  const result = runDirectedBrs(brs, ["-r", work, file], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]);
  assert.deepEqual(outcomes, mode === "season-identity" ? Array(15).fill("PASS") : composite ? Array(9).fill("PASS") : mode === "art-chain-red" ? [...Array(14).fill("PASS"),"FAIL","FAIL","FAIL"] : mode === "art-chain-green" ? Array(17).fill("PASS") : mode === "metadata-cache-provider-red" ? [...Array(23).fill("PASS"),"FAIL","FAIL","FAIL","FAIL","FAIL","FAIL","PASS"] : mode === "metadata-cache-red" ? [...Array(18).fill("PASS"),"FAIL","PASS","PASS"] : mode === "detail-inflight-red" ? ["FAIL",...Array(6).fill("PASS"),"FAIL","PASS","PASS"] : mode === "detail-provider-red" ? [...Array(13).fill("PASS"),...Array(4).fill("FAIL"),"PASS"] : mode === "detail-inflight-green" ? Array(18).fill("PASS") : mode === "season-order-red" ? [...Array(13).fill("PASS"), "FAIL", "PASS", "FAIL"] : mode === "season-order-green" ? Array(27).fill("PASS") : mode === "artwork-red" ? [...Array(5).fill("PASS"), "FAIL", ...Array(7).fill("PASS"), "FAIL", "PASS", "FAIL", "FAIL"] : Array(mode === "metadata-cache" ? 30 : mode === "horizontal-rail" ? 7 : mode === "episode-order" ? 17 : mode === "duplicate-directory" ? 15 : mode === "empty-season-focus" ? 16 : mode === "malformed-season" || mode === "artwork-green" ? 17 : 13).fill("PASS"));
  assert.match(result.stdout, mode === "art-chain-red" ? /^FAILURES= 3\s*$/m : mode === "metadata-cache-provider-red" ? /^FAILURES= 6\s*$/m : mode === "metadata-cache-red" ? /^FAILURES= 1\s*$/m : mode === "detail-provider-red" ? /^FAILURES= 4\s*$/m : mode === "detail-inflight-red" ? /^FAILURES= 2\s*$/m : mode === "season-order-red" ? /^FAILURES= 2\s*$/m : mode === "artwork-red" ? /^FAILURES= 4\s*$/m : /^FAILURES= 0\s*$/m);
  if (mode === "trace") {
    const lines = result.stdout.split(/\r?\n/).filter(line => line.startsWith("XPR_VOD_TRACE "));
    assert.ok(lines.every(line => !/synthetic-private|https?:|series-root|season-two|chapter-two/.test(line)),
      "A VOD trace contains payload text, a URL or an identifier");
    const events = lines.map(line => JSON.parse(line.slice("XPR_VOD_TRACE ".length)));
    assert.deepEqual(events, [
      {stage:"detail", result:"accepted", description:true, synopsis:true, chosen:"description",
        source:"detail", directory_received:4, directory_admitted:3, episodes_received:4, episodes_admitted:1},
      {stage:"season", result:"invalid_response", received:1, admitted:0},
      {stage:"season", result:"accepted", received:2, admitted:1},
      {stage:"detail", result:"accepted", description:false, synopsis:false, chosen:"synopsis",
        source:"catalog", directory_received:0, directory_admitted:0, episodes_received:0, episodes_admitted:0},
    ], "Only owned responses produce redacted diagnostics");
  }
} finally { rmSync(work, {recursive:true, force:true}); }
