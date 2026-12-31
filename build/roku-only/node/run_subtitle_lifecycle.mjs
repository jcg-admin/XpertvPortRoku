import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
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
assert.ok(source && brs && ["red", "green", "startup-red", "startup-green", "url-red", "url-green", "ownership-green", "cycle-red", "cycle-green", "native-reset-red", "native-reset-green", "cycle-owner-red", "cycle-owner-green", "caption-roster-red", "caption-roster-green", "cache-red", "cache-green", "encoding-green", "pending-clock-red", "pending-clock-green", "seek-clock-red", "seek-clock-green", "bounded-cache-red", "bounded-cache-green"].includes(phase), "Usage: node run_subtitle_lifecycle.mjs SOURCE BRS");
const subtitles = readFileSync(join(source, "components/VideoPlayer/subtitles/ApplicationSubtitles.brs"), "utf8");
const captionSelection = readFileSync(join(source, "components/VideoPlayer/subtitles/CaptionTrackSelection.brs"), "utf8");
const roster = phase.startsWith("caption-roster-");
const cycle = phase.startsWith("cycle-") || roster;
const nativeReset = phase.startsWith("native-reset-");
const cycleOwner = phase.startsWith("cycle-owner-");
const transport = readFileSync(join(source, "components/VideoPlayer/PlaybackTransportControls.brs"), "utf8");
const guard = transport.includes("function PlaybackTransportAdmitted(") ? [routine(transport, "PlaybackTransportAdmitted"), ...(transport.includes("function TogglePlaybackPause(") ? [routine(transport, "TogglePlaybackPause")] : [])] : [];
const parts = [
  `function CheckBoundedSubtitleCache() as Boolean\nreturn ${phase.startsWith("bounded-cache-")}\nend function`,
  `function CheckSeekCaptionClock() as Boolean\nreturn ${phase.startsWith("seek-clock-")}\nend function`,
  `function CheckPendingCaptionClock() as Boolean\nreturn ${phase.startsWith("pending-clock-")}\nend function`,
  `function CheckInvalidSubtitleEncoding() as Boolean\nreturn ${phase === "encoding-green"}\nend function`,
  `function CheckCachedSubtitleProjection() as Boolean\nreturn ${phase.startsWith("cache-")}\nend function`,
  `function CheckCaptionRoster() as Boolean\nreturn ${roster}\nend function`,
  `function CheckCycleOwner() as Boolean\nreturn ${cycleOwner}\nend function`,
  ...(cycleOwner ? [routine(transport, "OnTransport"), ...guard] : []),
  `function CheckNativeCaptionReset() as Boolean\nreturn ${nativeReset}\nend function`,
  ...(nativeReset || cycle ? [routine(captionSelection, "ApplySubChoice"), ...(captionSelection.includes("function CaptionRendererRetired(") ? [routine(captionSelection, "CaptionRendererRetired")] : [])] : []),
  ...(nativeReset ? [
    routine(readFileSync(join(source, "components/VideoPlayer/subtitles/CaptionTrackSelection.brs"), "utf8"), "CaptionFieldText"),
    routine(readFileSync(join(source, "components/VideoPlayer/subtitles/CaptionTrackSelection.brs"), "utf8"), "CaptionTrackId"),
    routine(readFileSync(join(source, "components/VideoPlayer/subtitles/CaptionTrackSelection.brs"), "utf8"), "CaptionIdentityCounts"),
    'function SafeStr(value as Dynamic) as String\nif value = invalid then return ""\nreturn value.ToStr()\nend function'] : []),
  ...(cycle ? [routine(subtitles, "CycleSub"),
    routine(readFileSync(join(source, "components/VideoPlayer/subtitles/CaptionTrackSelection.brs"), "utf8"), "GetSubChoices"),
    routine(readFileSync(join(source, "components/VideoPlayer/subtitles/CaptionTrackSelection.brs"), "utf8"), "CaptionFieldText"),
    routine(readFileSync(join(source, "components/VideoPlayer/subtitles/CaptionTrackSelection.brs"), "utf8"), "CaptionTrackId"),
    routine(readFileSync(join(source, "components/VideoPlayer/subtitles/CaptionTrackSelection.brs"), "utf8"), "CaptionIdentityCounts"),
    'function LangName(lang as String) as String\nreturn lang\nend function',
    'function SafeStr(value as Dynamic) as String\nreturn CaptionFieldText(value)\nend function'] : []),
  `function CheckSubtitleCycle() as Boolean\nreturn ${cycle}\nend function`,
  ...(subtitles.includes("function CreateSubtitleCache(") ? [routine(subtitles, "CreateSubtitleCache")] : []),
  ...(subtitles.includes("function SubtitleCacheNow(") ? [
    'function SubtitleCacheNow() as Dynamic\nreturn m.fixtureSubtitleNow\nend function',
    ...["RemoveSubtitleCacheEntry", "PruneSubtitleCache", "ReadSubtitleCache", "RememberSubtitleCache"].map(name => routine(subtitles, name)),
  ] : []),
  ...["OnSrtParsed", "SubOff", "LoadSub", "ResetSubContent", "SubtitlePosition", "RenderSubAt"]
    .map((name) => routine(subtitles, name).replace('CreateObject("roSGNode", "SubtitleTask")', "CreateFixtureSubtitleTask()")),
  `function CheckSubtitleStartup() as Boolean\nreturn ${phase.startsWith("startup-")}\nend function`,
  `function CheckSubtitleUrlIdentity() as Boolean\nreturn ${phase.startsWith("url-")}\nend function`,
  `function CheckSubtitleTaskOwnership() as Boolean\nreturn ${phase === "ownership-green"}\nend function`,
  readFileSync(new URL("SubtitleLifecycleFixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"),
];
const dir = mkdtempSync(join(tmpdir(), "xpr-subtitle-lifecycle-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = runDirectedBrs(brs, ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const tail = phase === "red" ? ["FAIL", "FAIL"] : ["PASS", "PASS"];
  if (phase.startsWith("startup-")) tail.push(phase === "startup-red" ? "FAIL" : "PASS", "PASS");
  if (phase.startsWith("startup-")) tail.push("PASS");
  if (phase.startsWith("url-")) tail.push("PASS", ...Array(3).fill(phase === "url-red" ? "FAIL" : "PASS"));
  if (phase === "ownership-green") tail.push("PASS", "PASS");
  if (cycle) tail.push(phase === "cycle-red" ? "FAIL" : "PASS", "PASS");
  if (roster) tail.push(...(phase.endsWith("-red") ? ["FAIL", "PASS", "FAIL", "FAIL", "FAIL"] : Array(5).fill("PASS")));
  if (nativeReset) tail.push(...(phase === "native-reset-red" ? ["PASS", "FAIL", "PASS", "PASS"] : Array(4).fill("PASS")));
  if (cycleOwner) tail.push(...(phase === "cycle-owner-red" ? ["FAIL", "FAIL", "PASS"] : Array(3).fill("PASS")));
  if (phase.startsWith("cache-")) tail.push(...(phase === "cache-red" ? ["FAIL", "PASS", "FAIL", "FAIL"] : Array(4).fill("PASS")));
  if (phase === "encoding-green") tail.push("PASS");
  if (phase.startsWith("pending-clock-")) tail.push(...(phase.endsWith("-red") ? ["FAIL","PASS","FAIL"] : Array(3).fill("PASS")));
  if (phase.startsWith("seek-clock-")) tail.push(...(phase.endsWith("-red") ? ["FAIL","FAIL","PASS","FAIL","FAIL","PASS","FAIL","PASS"] : Array(8).fill("PASS")));
  if (phase.startsWith("bounded-cache-")) tail.push(...(phase.endsWith("-red") ? ["FAIL","PASS","FAIL","PASS","FAIL","FAIL","FAIL","FAIL","FAIL","FAIL","PASS"] : Array(11).fill("PASS")));
  assert.deepEqual(outcomes, [...Array(8).fill("PASS"), ...tail]);
  const fails = tail.filter((mark) => mark === "FAIL").length;
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${outcomes.length-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
