import {addVodPageOwnerFixture} from "./vod_page_owner_fixture.mjs";
import {addLivePreviewOwnerFixture} from "./live_preview_owner_fixture.mjs";
import {liveCatalogCacheFunctions} from "./live_catalog_cache_fixture.mjs";
/** Ejercita la paginación real con tareas y renderizado sintéticos. */
import {restrictionShape} from "./vod_restriction_fixture.mjs";
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";

const [brs, source, requestedPhase] = process.argv.slice(2);
const navRetry = ["nav-retry-red","nav-retry-green"].includes(requestedPhase);
const lifecycle = ["lifecycle-red", "lifecycle-green"].includes(requestedPhase);
const observerCase = ["observer-red", "observer-green"].includes(requestedPhase);
const categorySwitch = requestedPhase === "category-switch-green";
const categoryRetirement = requestedPhase === "category-retirement";
const retryFilter = requestedPhase === "retry-filter-green";
const partialBack = requestedPhase === "partial-back-green";
const emptyRetry = requestedPhase === "empty-retry-green";
const completedOwner = requestedPhase === "completed-owner-green";
const firstEmpty = requestedPhase === "inconsistent-first-page";
const mixedRecovery = ["mixed-recovery-red", "mixed-recovery-green"].includes(requestedPhase);
const totalContract = requestedPhase === "total-contract-green";
const identityRows = ["identity-red", "identity-green"].includes(requestedPhase);
const envelope = requestedPhase === "page-envelope";
const recommend = requestedPhase.startsWith("recommend-");
const phase = navRetry || lifecycle || recommend || envelope || totalContract || mixedRecovery || observerCase || firstEmpty || completedOwner || emptyRetry || categorySwitch || partialBack || retryFilter || categoryRetirement || identityRows || ["continue-red", "hint-red", "malformed-later-red", "malformed-later-green"].includes(requestedPhase) ? "green" : requestedPhase;
assert.ok(brs && source && ["red", "retry-chain-red", "settings-red", "filtered-red", "filtered-page-red", "first-page-red", "filter-pending-red", "filter-error-red", "green"].includes(phase));
const app = readFileSync(source, "utf8");
const symbols = ["LoadVodPage", "OnVodPageResp", "OnVodPageError", "MaybeLoadMoreVod",
  "ApplyVodFilter", "EnsureRowVisible", "EnterContent", "RetireCatalogItemTask", "Select_", "IsVodSection"];
const optional = {
  RetryFailedVodPage: "function RetryFailedVodPage() as Boolean\nreturn false\nend function",
  VodPartialPageNotice: 'function VodPartialPageNotice() as String\nreturn ""\nend function',
  FinishVodPageFailure: "",
  SuspendCatalogForSettings: "",
};
function extract(name, fallback) {
  const matches = [...app.matchAll(new RegExp(
    "^(sub|function) " + name + "\\([^\\n]*\\)[\\s\\S]*?^end \\1\\b", "gmi"))];
  if (matches.length === 0 && fallback !== undefined &&
      (phase === "red" || (name === "SuspendCatalogForSettings" && !app.includes("SuspendCatalogForSettings(")))) return fallback;
  assert.equal(matches.length, 1, name);
  return matches[0][0];
}
if (["filter-pending-red", "filter-error-red", "green"].includes(phase)) symbols.push("CycleVodFilter");
if (categoryRetirement || categorySwitch) symbols.push("ChooseCat");
if (categorySwitch) symbols.push("LoadItemsForCurrentCategory");
if (partialBack) symbols.push("MoveBack", "HasRetainedLiveCategoryStatus", "CanRetainLivePreview", "HasActiveLivePreview", "IsLocked", "IsLivePreviewCategoryProtected");
if (partialBack || totalContract) symbols.push("Move");
if (app.includes("ResolveHomeSignalOwner(")) symbols.push("ResolveHomeSignalOwner");
if (app.includes("function IsHomeShelf(")) symbols.push("IsHomeShelf");
const blocks = symbols.map(name => categorySwitch && name === "Select_" ? extract(name).replaceAll("LoadItemsForCurrentCategory(", "FixtureLoadItemsForCurrentCategory(") : extract(name)).concat(Object.entries(optional)
  .map(([name, fallback]) => extract(name, fallback)));
if (app.includes("CurrentVodPageCacheKey(")) {
  blocks.push("function CurrentVodPageCacheKey(identity = invalid as Dynamic) as Dynamic\nreturn invalid\nend function", "function RestoreVodPageCache(now as Integer) as Boolean\nreturn false\nend function");
}
if (app.includes("MergeVodPageRows(") || app.includes("ResolveVodPageAdmission(")) {
  blocks.push(restrictionShape(readFileSync(join(dirname(source),"../../source/ProtocolAndParentalControls.brs"),"utf8"),app));
  blocks.push(readFileSync(join(dirname(source), "../../source/VodCatalogPageData.brs"), "utf8"));
}
if (partialBack || totalContract) {
  const viewport = readFileSync(join(dirname(source), "../../source/CatalogViewport.brs"), "utf8");
  const backRegion = viewport.match(/^function (?:CatalogGridBackRegion)\([^\n]*\)[\s\S]*?^end function/m);
  assert.ok(backRegion);
  blocks.push(backRegion[0]);
  if (totalContract) {
    const direction = viewport.match(/^function NextCatalogGridIndex\([^\n]*\)[\s\S]*?^end function/m);
    assert.ok(direction);
    blocks.push(direction[0]);
  }
}
const fixture = readFileSync(new URL("../../../tests/roku/VodPartialPageFixture.brs", import.meta.url), "utf8");
const check = readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8");
const dir = mkdtempSync(join(tmpdir(), "xpr-vod-partial-"));
try {
  const program = join(dir, "Probe.brs");
  const settingsCases = ["settings-red", "filtered-red", "filtered-page-red", "first-page-red", "filter-pending-red", "filter-error-red", "green"].includes(phase);
  const executableFixture = settingsCases ? fixture : fixture.replace("    CheckSettingsPagination()", "");
  const filtered = ["filtered-page-red", "first-page-red", "filter-pending-red", "filter-error-red", "green"].includes(phase)
    ? executableFixture : executableFixture.replace("    CheckFilteredPageFailure()", "");
  const remoteRetry = ["first-page-red", "filter-pending-red", "filter-error-red", "green"].includes(phase)
    ? filtered : filtered.replace("    CheckFirstPageRetryFromRemote()", "");
  const filterPending = ["filter-pending-red", "filter-error-red", "green"].includes(phase)
    ? remoteRetry : remoteRetry.replace("    CheckFilterDuringFirstPage()", "");
  const filterError = ["filter-error-red", "green"].includes(phase)
    ? filterPending : filterPending.replace("    CheckFilterAfterFirstPageError()", "");
  const continuation = phase === "green" ? filterError : filterError.replace("    CheckContinueFilteredCatalog()", "");
  const notices = phase === "green" && requestedPhase !== "continue-red" ? continuation
    : continuation.replace("    CheckFilteredContinuationNotice()", "");
  const later = ["malformed-later-red", "malformed-later-green"].includes(requestedPhase);
  let fixtureCode = later ? notices : notices.replace("    CheckMalformedLaterPage()\n", "");
  if (!recommend) fixtureCode = fixtureCode.replace("    CheckRecommendedPageEnvelope()\n", "");
  if (!envelope) fixtureCode = fixtureCode.replace("    CheckPageEnvelope()\n", "");
  if (!categoryRetirement) fixtureCode = fixtureCode.replace("    CheckLockedCategoryRetiresVodPage()\n", "");
  if (!retryFilter) fixtureCode = fixtureCode.replace("    CheckFilterDuringPartialRetry()\n", "");
  if (!partialBack) fixtureCode = fixtureCode.replace("    CheckPartialBackFocus()\n", "");
  if (categorySwitch) fixtureCode = fixtureCode.replace(/^sub LoadItemsForCurrentCategory/m, "sub FixtureLoadItemsForCurrentCategory");
  if (!categorySwitch) fixtureCode = fixtureCode.replace("    CheckActualVodCategorySwitch()\n", "");
  if (!emptyRetry) fixtureCode = fixtureCode.replace("    CheckEmptyCatalogRetry()\n", "");
  if (!completedOwner) fixtureCode = fixtureCode.replace("    CheckCompletedPageOwner()\n", "");
  if (!lifecycle) fixtureCode = fixtureCode.replace("    CheckPageLifecycle()\n", "");
  if (!observerCase) fixtureCode = fixtureCode.replace("    CheckPageObserverFailures()\n", "");
  if (!firstEmpty) fixtureCode = fixtureCode.replace("    CheckInconsistentFirstPage()\n", "");
  if (!totalContract) fixtureCode = fixtureCode.replace("    CheckPageTotalContract()\n", "");
  if (identityRows) {
    const utilities = readFileSync(join(dirname(source), "../../source/ChannelUtilities.brs"), "utf8");
    const safeStr = utilities.match(/^function SafeStr\([^\n]*\)[\s\S]*?^end function/m)?.[0];
    assert.ok(safeStr);
    fixtureCode = fixtureCode.replace(/^function SafeStr\([^\n]*\)[\s\S]*?^end function/m, safeStr)
      .replace("m.failures = 0", "m.failures = 0\n    m.identityRowsCase = true");
  }
  if (app.includes("ResolveCatalogSelection(")) blocks.push(readFileSync(join(dirname(source), "../../source/CatalogSelection.brs"), "utf8"));
  if (navRetry) fixtureCode = fixtureCode.replace("    CheckSettingsPagination()", "    CheckSelectedNavFirstPageRetry()\n    CheckSettingsPagination()");
  if (mixedRecovery) fixtureCode = fixtureCode.replace("    CheckSettingsPagination()", "    CheckSettingsPagination()\n    CheckMixedPageRecovery()\n    CheckMixedFirstPageRecovery()");
  const allBlocks = [...blocks, fixtureCode, check];
  writeFileSync(program, [...allBlocks,...liveCatalogCacheFunctions(join(dirname(source),"../.."),allBlocks)].join("\n"));addLivePreviewOwnerFixture(program);
  addVodPageOwnerFixture(program,app,join(dirname(source),"../.."));
  const result = runDirectedBrs(brs, ["-r", dir, program], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  if (requestedPhase === "identity-red") {
    process.stdout.write(result.stdout);
    process.stderr.write(result.stderr);
    assert.match(result.stderr + result.stdout, /ToStr.*not a function/i);
    assert.doesNotMatch(result.stdout, /^PASS |^FAILURES=/m);
  } else {
  if (envelope && result.stderr) process.stdout.write(result.stdout);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) /gm)].map(row => row[1]);
  if (navRetry) {
    assert.equal(outcomes.length,55);
    assert.equal(outcomes.filter(result=>result==="FAIL").length, requestedPhase==="nav-retry-red"?1:0);
  } else if (mixedRecovery) {
    const expected = requestedPhase === "mixed-recovery-green"
      ? Array(62).fill("PASS")
      : [...Array(53).fill("PASS"), ...Array(6).fill("FAIL")];
    assert.deepEqual(outcomes, expected);
  } else assert.deepEqual(outcomes, lifecycle ? [...Array(52).fill("PASS"), ...Array(5).fill(requestedPhase === "lifecycle-red" ? "FAIL" : "PASS")] : recommend ? [...Array(52).fill("PASS"), ...(requestedPhase === "recommend-red" ? ["FAIL","FAIL","FAIL","FAIL","FAIL","PASS"] : Array(6).fill("PASS"))] : envelope ? Array(56).fill("PASS") : totalContract ? Array(63).fill("PASS") : observerCase ? [...Array(52).fill("PASS"), ...Array(12).fill(requestedPhase === "observer-red" ? "FAIL" : "PASS")] : firstEmpty ? Array(54).fill("PASS") : completedOwner ? Array(54).fill("PASS") : emptyRetry ? Array(54).fill("PASS") : partialBack ? Array(55).fill("PASS") : retryFilter ? Array(54).fill("PASS") : categorySwitch ? Array(59).fill("PASS") : categoryRetirement ? Array(54).fill("PASS") : identityRows ? Array(3).fill("PASS") : phase === "red" ?
    ["PASS","FAIL","FAIL","FAIL","PASS","PASS","PASS","FAIL","PASS","PASS","FAIL","FAIL"] :
    phase === "retry-chain-red" ? [...Array(10).fill("PASS"), "FAIL", "FAIL"] : phase === "settings-red" ? [...Array(12).fill("PASS"), "PASS", "FAIL", "PASS", "FAIL", "PASS", "FAIL", "FAIL", "FAIL", "FAIL", "FAIL", "FAIL"] :
    phase === "filtered-red" ? [...Array(21).fill("PASS"), "FAIL", "PASS"] :
    phase === "filtered-page-red" ? [...Array(25).fill("PASS"), "FAIL", "PASS", "PASS", "FAIL"] :
    phase === "first-page-red" ? [...Array(30).fill("PASS"), "FAIL", "PASS", "PASS"] :
    phase === "filter-pending-red" ? [...Array(34).fill("PASS"), "FAIL", ...Array(3).fill("PASS")] :
    phase === "filter-error-red" ? [...Array(38).fill("PASS"), "FAIL", "PASS", "FAIL"] : requestedPhase === "continue-red" ? [...Array(42).fill("PASS"), "FAIL", "FAIL"] : requestedPhase === "hint-red" ? [...Array(46).fill("PASS"), "FAIL", ...Array(5).fill("PASS")] : later ? [...Array(52).fill("PASS"), ...Array(3).fill(requestedPhase === "malformed-later-red" ? "FAIL" : "PASS")] : Array(52).fill("PASS"));
  const fails = outcomes.filter(result => result === "FAIL").length;
  assert.match(result.stdout, new RegExp("FAILURES= " + fails + "\\s*$"));
  console.log(`SUMMARY ${observerCase ? requestedPhase : phase} ${outcomes.length-fails} PASS ${fails} FAIL`);
  }
} finally {
  rmSync(dir,{ recursive:true, force:true });
}
