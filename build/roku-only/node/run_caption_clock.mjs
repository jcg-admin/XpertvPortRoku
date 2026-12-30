import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

function routine(data, symbol) {
  const pattern = new RegExp(`^(sub|function) ${symbol}\\([^\\n]*\\n[\\s\\S]*?^end \\1\\r?$`, "gmi");
  const matches = [...data.matchAll(pattern)];
  assert.equal(matches.length, 1, symbol);
  return matches[0][0];
}

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "unknown-red", "unknown-green"].includes(phase),
  "Usage: node run_caption_clock.mjs SOURCE BRS red|green");
const read = (...names) => {
  const available = names.map((name) => join(source, name)).filter(existsSync);
  assert.equal(available.length, 1, "Missing or ambiguous source: " + names.join(", "));
  return readFileSync(available[0], "utf8");
};
const player = read("components/VideoPlayer/VideoPlayer.brs");
const subtitles = read("components/VideoPlayer/subtitles/ApplicationSubtitles.brs");
const transport = read("components/VideoPlayer/PlaybackTransportControls.brs");
const parts = [`function CheckUnknownClock() as Boolean\nreturn ${phase !== "red"}\nend function`, routine(transport, "NudgeSub"), routine(player, "CurPos"), routine(subtitles, "RenderSubAt"),
  readFileSync(new URL("caption_clock_fixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8")];
parts.push(routine(subtitles, "SubtitlePosition"));
if (subtitles.includes("sub SetLocalSubtitleOffset(")) {
  parts.push(routine(subtitles, "SetLocalSubtitleOffset"));
  parts.push('function SaveSubtitleOffsetPreference(offset as Float) as Boolean\nreturn true\nend function');
}
const dir = mkdtempSync(join(tmpdir(), "xpr-caption-clock-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = runDirectedBrs(brs, ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  if (phase !== "red") assert.equal(result.stderr, "");
  else {
    const issues = result.stderr.trim().split(/\r?\n/);
    assert.equal(issues.length, 2);
    for (const issue of issues) assert.match(issue, /CurPos declares return value of type Integer$/);
    console.log("RED: CurPos rejected the two fractional playhead samples");
  }
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const fails = phase === "red" ? 2 : 0;
  assert.deepEqual(outcomes, [...Array(fails).fill("FAIL"), ...Array(4-fails).fill("PASS"), ...(phase === "red" ? [] : phase === "unknown-red" ? ["FAIL","FAIL","PASS","PASS"] : Array(4).fill("PASS"))]);
  assert.match(result.stdout, new RegExp(`FAILURES= ${phase === "unknown-red" ? 2 : fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${outcomes.filter(x => x === "PASS").length} PASS ${outcomes.filter(x => x === "FAIL").length} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
