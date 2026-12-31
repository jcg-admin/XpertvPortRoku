import {addLivePreviewOwnerFixture} from "./live_preview_owner_fixture.mjs";
import {restrictionShape} from "./vod_restriction_fixture.mjs";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

function routine(data, symbol) {
  const pattern = new RegExp(`^(sub|function) ${symbol}\\([^\\n]*\\n[\\s\\S]*?^end \\1\\r?$`, "gmi");
  const matches = [...data.matchAll(pattern)];
  assert.equal(matches.length, 1, symbol);
  return matches[0][0];
}

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs, "Usage: node run_live_remote_navigation.mjs SOURCE BRS");
const navigation = readFileSync(join(source, "components/HomeScreen/LiveRemoteNavigation.brs"), "utf8");
const home = readFileSync(join(source, "components/HomeScreen/HomeScreen.brs"), "utf8");
const recovery = readFileSync(join(source,"components/HomeScreen/LivePlaybackRecovery.brs"),"utf8");
const utilities = readFileSync(join(source,"source/ChannelUtilities.brs"),"utf8");
const parts = [
  routine(home, "OpenFullLivePanel"),
  routine(home, "LiveStableId"),
  routine(home, "UnlockAndOpenPending"),
  routine(home, "PinCancel"),
  routine(home, "OpenItem"),
  ...["LivePinCategoryIdentity","LivePinContextMatches","LivePinRowMatches","ResolveLivePinOwner","CaptureLivePinOwner","LiveChannelPinGrantMatches","CaptureFullLiveCategoryPin","ResolveFullLiveCategoryPin"].map(name=>routine(navigation,name)),
  ...["IsLivePreviewCategoryProtected","CanExpandLivePreview"].map(name=>routine(home,name)),
  ...["WatchContextId","IsWatchScope"].map(name=>routine(readFileSync(join(source,"source/WatchPersistence/WatchPersistenceContext.brs"),"utf8"),name)),
  routine(utilities, "IsValidStr"),
  routine(recovery, "RecoveryOwnerRow"),
  routine(navigation, "RequestFullLiveChannel"),
  routine(readFileSync(join(source, "components/HomeScreen/LivePlaybackRecovery.brs"), "utf8"), "StopRecoveryTimers"),
  `function IncludeClosedGuideCases() as Boolean\nreturn ${!["red", "guide-red"].includes(phase)}\nend function`,
  `function IncludeGuideFocusCases() as Boolean\nreturn ${phase.startsWith("guide-focus-")}\nend function`,
  `function IncludeOpenGuideCases() as Boolean\nreturn ${phase !== "red"}\nend function`,
  ...["HandleFullLiveKey", "ShowFullLiveCategories", "ExitLiveFullscreen", "SelectFullLiveCategory"]
    .map((name) => routine(navigation, name)),
  readFileSync(new URL("LiveRemoteNavigationFixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"),
];
if(navigation.includes("LiveFavoriteRestrictionAllowed(")) parts.push(routine(readFileSync(join(source,"components/HomeScreen/LiveFavorites.brs"),"utf8"),"LiveFavoriteRestrictionAllowed"),restrictionShape(readFileSync(join(source,"source/ProtocolAndParentalControls.brs"),"utf8"),home));
const dir = mkdtempSync(join(tmpdir(), "xpr-live-remote-navigation-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));addLivePreviewOwnerFixture(program);
  const result = spawnSync(resolve(brs), ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const expected = [...Array(8).fill("PASS"), phase === "red" ? "FAIL" : "PASS", "PASS"];
  if (phase !== "red") expected.push(phase === "guide-red" ? "FAIL" : "PASS", "PASS");
  if (!["red", "guide-red"].includes(phase)) expected.push(phase === "channel-red" ? "FAIL" : "PASS", "PASS");
  if (phase.startsWith("guide-focus-")) expected.push(...(phase === "guide-focus-red" ? ["FAIL","PASS","FAIL","FAIL"] : Array(43).fill("PASS")));
  assert.deepEqual(outcomes, expected);
  const failures = outcomes.filter((mark) => mark === "FAIL").length;
  assert.match(result.stdout, new RegExp(`FAILURES= ${failures}\\s*$`));
  console.log(`SUMMARY ${outcomes.length - failures} PASS ${failures} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
