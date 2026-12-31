import {addVodDetailOwnerFixture} from "./node/vod_detail_owner_fixture.mjs";
import {addLivePreviewOwnerFixture} from "./node/live_preview_owner_fixture.mjs";
/** Ejecuta callbacks productivos con eventos y foco simulados, sin Roku. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";
const [brs, source, phase = "green"] = process.argv.slice(2);
assert.ok(["green", "red", "series-shape-red", "detail-error-red", "history-episode-green", "episode-admission-green", "observer-red", "observer-green", "search-series-kind","direct-admission"].includes(phase));
const app = readFileSync(source, "utf8");
function metadataSource(name) {
  const matches = ["../source", "../../source"].map(path => join(dirname(source), path, name)).filter(existsSync);
  assert.equal(matches.length, 1, name);
  return readFileSync(matches[0], "utf8");
}
const historyEpisode = phase === "history-episode-green";
const episodeAdmission = phase === "episode-admission-green";
const observerCase = ["observer-red", "observer-green"].includes(phase);
const searchSeries = phase === "search-series-kind";
const admission = phase === "direct-admission";
const checkDetailError = ["green", "detail-error-red"].includes(phase) || historyEpisode || episodeAdmission || observerCase || searchSeries || admission;
const idValidator = app.includes("function HasPlayableEpisodeId(") ? ["HasPlayableEpisodeId"] : [];
const observerSetup = app.includes("function StartVodDetailRequest(") ? ["StartVodDetailRequest"] : [];
const trace = app.includes("sub LogVodDetailTrace(") ? ["LogVodDetailTrace"] : [];
const cacheHelpers = app.includes("sub ApplyVodDetailData(") ? ["ApplyVodDetailData","VodContentVersion"] : [];
const shelf = app.includes("function IsHomeShelf(") ? ["IsHomeShelf"] : [];
const code = [...shelf,...(admission?["OpenItem","DoOpenItem","UnlockAndOpenPending","PlayVodDetail","CloseVodDetail","HandleVodDetailKey"]:[]), ...cacheHelpers, ...trace, ...idValidator, ...observerSetup,...(historyEpisode ? ["StartVodDetailPlayback"] : []), "OnVodDetailResp", "OnVodDetailError", ...(checkDetailError ? ["OpenVodDetail", "IsSeries"] : []), ...(phase !== "red" ? ["TakeVodDetailTask", "RetireVodDetailTask"] : [])].map((name) => {
  const match = app.match(new RegExp("^(sub|function) " + name + "\\([^\\n]*\\)[\\s\\S]*?^end \\1", "im"));
  assert.ok(match, name);
  return match[0];
});
const portal = metadataSource("PortalService/PortalSessionState.brs");
code.push(portal.match(/^function CurrentPortalCatalogContext\([^\n]*\)[\s\S]*?^end function/m)[0]);
if (cacheHelpers.length) {
  code.push(readFileSync(join(dirname(source), "VodMetadataCache.brs"),"utf8"));
  const scope = metadataSource("WatchPersistence/WatchPersistenceContext.brs");
  for (const name of ["WatchContextId","IsWatchScope"]) code.push(scope.match(new RegExp("^function " + name + "\\([^\\n]*\\)[\\s\\S]*?^end function", "m"))[0]);
}
if (app.includes("AdmitVodEpisodes(")) {
  code.push(metadataSource("VodSeasonPresentation.brs"));
  if (app.includes("VodCatalogRowContextAllowed(")) {
    const context = metadataSource("VodCatalogPageData.brs");
    const validator = context.match(/^function VodCatalogRowContextAllowed\([^\n]*\)[\s\S]*?^end function/m);
    assert.ok(validator,"VodCatalogRowContextAllowed");
    code.push(validator[0]);
    const local=context.match(/^function CatalogRowLocalScopeAllowed\([^\n]*\)[\s\S]*?^end function/m);
    if (local) code.push(local[0]);
  }
  const restriction = metadataSource("ProtocolAndParentalControls.brs");
  code.push(restriction.match(/^function HasVodSeasonRestrictionShape\([^\n]*\)[\s\S]*?^end function/m)[0]);
  for (const name of ["IsAvailableVodSeasonRow", "IsLocked"]) {
    const match = app.match(new RegExp("^function " + name + "\\([^\\n]*\\)[\\s\\S]*?^end function", "m"));
    assert.ok(match, name);
    code.push(match[0]);
  }
}
if (trace.length > 0) {
  const metadata = metadataSource("VodMetadataPresentation.brs");
  for (const name of ["ChooseVodSynopsis", "VodSynopsisText"]) {
    const match = metadata.match(new RegExp("^function " + name + "\\([^\\n]*\\)[\\s\\S]*?^end function", "m"));
    assert.ok(match, name);
    code.push(match[0]);
  }
}
if (admission) code.push('sub StartVodDetailPlayback(choice as String)\nm.playRequests++\nend sub');
const base = new URL("../../tests/roku/", import.meta.url);
const work = mkdtempSync(join(tmpdir(), "xpr-vod-detail-owner-"));
try {
  writeFileSync(join(work, "manifest"), "title=VOD detail owner probe\nmajor_version=1\n");
  const script = join(work, "probe.brs");
  writeFileSync(script, [...code, `function IncludeDetailErrorCase() as Boolean\nreturn ${checkDetailError}\nend function\nfunction IncludeObserverCase() as Boolean\nreturn ${observerCase}\nend function\nfunction IncludeAdmissionCase() as Boolean\nreturn ${admission}\nend function`, ...["VodDetailOwnerFixture.brs", "check_value.brs"].map(
    (name) => {
      let fixture = readFileSync(new URL(name, base), "utf8");
      if (admission) fixture = fixture.replace(/^sub CloseVodDetail\([^\n]*\)[\s\S]*?^end sub/m,"");
      if (!searchSeries) fixture = fixture.replace("    CheckSearchSeriesDetailKind()\n", "");
      if (!historyEpisode) fixture = fixture.replace("    CheckHistoryEpisodeContext()\n", "");
      if (!episodeAdmission) fixture = fixture.replace("    CheckEpisodeAdmission()\n", "");
      return phase === "red" ? fixture.replace("    CheckSeriesResponseShape()", "") : fixture;
    })].join("\n"));addLivePreviewOwnerFixture(script);addVodDetailOwnerFixture(script);
  const result = spawnSync(resolve(brs), ["-r", work, script], {encoding:"utf8", timeout:15000});
  assert.equal(result.status, 0, result.stderr);
  if (phase !== "series-shape-red") assert.equal(result.stderr, "");
  const observed = [...result.stdout.matchAll(/^(PASS|FAIL) /gm)].map((row) => row[1]);
  console.log(result.stdout.trim());
  if (phase === "series-shape-red") {
    process.stdout.write(result.stderr);
    assert.match(result.stderr, /Attempting to set property on non-iterable value\s+left: Integer/i);
    assert.deepEqual(observed, Array(8).fill("PASS"));
    assert.doesNotMatch(result.stdout, /^FAILURES=/m);
    console.log("SUMMARY series-shape-red 8 PASS; callback aborted during shape controls");
  } else {
    assert.equal(observed.length, phase === "red" ? 8 : admission ? 33 : observerCase ? 32 : searchSeries ? 18 : historyEpisode || episodeAdmission ? 16 : 14);
    const fails = observed.filter((row) => row === "FAIL").length;
    assert.equal(fails, phase === "red" ? 6 : phase === "observer-red" ? 18 : phase === "detail-error-red" ? 1 : 0);
    console.log(`SUMMARY ${phase} ${observed.length-fails} PASS ${fails} FAIL`);
  }
} finally {
  rmSync(work, {recursive:true,force:true});
}
