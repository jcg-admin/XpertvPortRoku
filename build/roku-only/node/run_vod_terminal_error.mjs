import {addLivePreviewOwnerFixture} from "./live_preview_owner_fixture.mjs";
import {catalogRowContextSupport} from "./catalog_row_context_fixture.mjs";
import {restrictionShape} from "./vod_restriction_fixture.mjs";
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

function routine(data, symbol) {
  const pattern = new RegExp(`^(sub|function) ${symbol}\\([^\\n]*\\n[\\s\\S]*?^end \\1\\r?$`, "gmi");
  const matches = [...data.matchAll(pattern)];
  assert.equal(matches.length, 1, symbol);
  return matches[0][0];
}

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "red-retired-terminal", "red-playing", "foreign-red", "green", "home-retry", "four-k-terminal", "history-art-red", "history-art-green", "retry-context-red", "retry-context-green"].includes(phase), "Usage: node run_vod_terminal_error.mjs SOURCE BRS");
const home = readFileSync(join(source, "components/HomeScreen/HomeScreen.brs"), "utf8");
const theme = readFileSync(join(source, "source/VisualTheme.brs"), "utf8");
const fourK = phase === "four-k-terminal";
const historyArt = phase.startsWith("history-art-");
const retryContext=phase.startsWith("retry-context-");
const retry = phase === "home-retry" || historyArt || retryContext;
const fixture = readFileSync(new URL("VodTerminalErrorFixture.brs", import.meta.url), "utf8");
const startVod = retry ? routine(home, "StartVodPlayback") : "";
if (retry) {
  const xml = readFileSync(join(source, "components/VideoPlayer/VideoPlayer.xml"), "utf8");
  const homeXml = readFileSync(join(source, "components/HomeScreen/HomeScreen.xml"), "utf8");
  assert.match(homeXml, /pkg:\/source\/WatchPersistence\/WatchPersistenceContext\.brs/);
  assert.match(xml, /<field id="vodContentId"[^>]*alwaysNotify="true"/);
  const trigger = startVod.indexOf("m.player.vodContentId =");
  for (const field of ["columnId", "vodSeriesContentId"]) {
    const context = startVod.indexOf("m.player." + field + " =");
    assert.ok(context >= 0 && context < trigger, field);
  }
}
const parts = [
  `function IncludeRetryContext() as Boolean\nreturn ${retryContext}\nend function`,
  ...(!retry ? ["function CurrentWatchScope() as Dynamic\nreturn m.scope\nend function"] : []),
  `function IncludePlaybackHistoryArt() as Boolean\nreturn ${historyArt}\nend function`,
  `function IncludeFourKTerminal() as Boolean\nreturn ${fourK}\nend function`,
  ...["OnPlayerState", "ShowVodPlaybackError", "HandleVodErrorKey", "IsLiveSection"]
    .map((name) => routine(home, name)),
  routine(theme, "Tern"),
  ...(home.includes("AppendVodDiagnostic(")
    ? [routine(readFileSync(join(source, "source/DebugStatusPresentation.brs"), "utf8"), "AppendVodDiagnostic")]
    : []),
  ...(retry ? [startVod, routine(home, "GetRecentVodDiagnostic"), restrictionShape(readFileSync(join(source,"source/ProtocolAndParentalControls.brs"),"utf8"),home),
    ...["BuildVodEpisodeNavigation","HasPlayableEpisodeId","IsAvailableVodSeasonRow","IsLocked","IsCatAdult"].map(name=>routine(home,name)),
    readFileSync(join(source,"source/VodSeasonPresentation.brs"),"utf8"),
    fixture.replace(routine(fixture, "Main"), "").replace(routine(fixture, "StartVodPlayback"), ""),
    readFileSync(new URL("VodHomeRetryFixture.brs", import.meta.url), "utf8")] : [fixture
    .replace(phase === "red" || phase === "red-retired-terminal" ? "    CheckPlayingOwnership()" : "\0", "")
    .replace(["foreign-red", "green", "four-k-terminal"].includes(phase) ? "\0" : "    CheckForeignPlayer()", "")]),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"),
];
const dir = mkdtempSync(join(tmpdir(), "xpr-vod-terminal-"));
try {
  const program = join(dir, "probe.brs");
  if (retry) parts.push(...catalogRowContextSupport(source,parts));
  writeFileSync(program, parts.join("\n"));addLivePreviewOwnerFixture(program);
  const result = runDirectedBrs(brs, ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const expected = retry ? [...Array(14).fill("PASS"), ...(historyArt ? [phase.endsWith("-red") ? "FAIL" : "PASS", "PASS", phase.endsWith("-red") ? "FAIL" : "PASS", "PASS", "PASS", "PASS"] : []), ...(retryContext ? [...Array(4).fill(phase.endsWith("-red")?"FAIL":"PASS"),"PASS","PASS"] : [])] : [
    ...Array(8).fill("PASS"),
    ...Array(3).fill(phase === "red" ? "FAIL" : "PASS"),
    ...Array(3).fill("PASS"),
    ...Array(3).fill(["green", "foreign-red", "red-playing", "four-k-terminal"].includes(phase) ? "PASS" : "FAIL"),
    ...(phase === "red-playing" ? ["FAIL", "FAIL", "PASS"] :
      ["green", "foreign-red", "four-k-terminal"].includes(phase) ? ["PASS", "PASS", "PASS"] : []),
    ...(["green", "foreign-red", "four-k-terminal"].includes(phase) ? [phase === "foreign-red" ? "FAIL" : "PASS"] : []),
    ...(fourK ? Array(3).fill("PASS") : []),
  ];
  assert.deepEqual(outcomes, expected);
  const failed = expected.filter((status) => status === "FAIL").length;
  assert.match(result.stdout, new RegExp("FAILURES= " + failed + "\\s*$"));
  console.log(`SUMMARY ${phase} ${expected.length-failed} PASS ${failed} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
