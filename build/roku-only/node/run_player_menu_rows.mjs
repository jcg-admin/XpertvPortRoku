import assert from "node:assert/strict";
import { runDirectedBrs } from "./directed_brs.mjs";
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
assert.ok(source && brs && ["red","green","audio-summary-red","audio-summary-green","caption-summary-red","caption-summary-green", "episode-navigation", "episode-visible-red", "effective-summary-red", "effective-summary-green","live-effective-red","direct-live-red","direct-live-green","quality-single-red"].includes(phase));
const read = (path) => readFileSync(join(source, path), "utf8");
const owner = read("components/VideoPlayer/PlaybackMenuRows.brs");
const osd = phase.startsWith("audio-summary-");
const captions = phase.startsWith("caption-summary-");
const single = phase === "quality-single-red" || phase === "caption-summary-green";
const parts = [
  ...(osd ? [routine(read("components/VideoPlayer/vod/VodProgressPresentation.brs"), "UpdateVodOsdMeta")] : []),
  ...["BuildPlayerMenuRows", "ActiveLabelOf"].map((name) => routine(owner, name)),
  readFileSync(new URL("PlayerMenuRowsFixture.brs", import.meta.url), "utf8").replace("m.failures = 0", "m.failures = 0\n    m.checkQualitySingle = " + single + "\n    m.checkDirectLiveMenu = " + phase.startsWith("direct-live-") + "\n    m.checkEffectiveSummary = " + (phase.startsWith("effective-summary-") || phase === "live-effective-red") + "\n    m.checkSummary = " + osd + "\n    m.checkCaptionSummary = " + captions + "\n    m.checkEpisodeNavigation = " + (phase === "episode-navigation" || phase === "episode-visible-red")),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"),
];
const dir = mkdtempSync(join(tmpdir(), "xpr-player-menu-rows-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = runDirectedBrs(brs, ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const expected = phase === "red"
    ? ["PASS", "PASS", "FAIL", "FAIL", "PASS", "PASS", "FAIL"]
    : Array(7).fill("PASS");
  if (osd) expected.push(...(phase === "audio-summary-red" ? ["FAIL","FAIL","PASS"] : Array(3).fill("PASS")));
  if (captions) expected.push(...(phase === "caption-summary-red" ? Array(3).fill("FAIL") : Array(3).fill("PASS")));
  if (phase === "episode-navigation" || phase === "episode-visible-red") expected.push(...(phase.endsWith("-red") ? ["FAIL","PASS","FAIL","FAIL","FAIL","PASS"] : Array(6).fill("PASS")));
  if (phase.startsWith("effective-summary-")) expected.push(...(phase.endsWith("-red") ? ["FAIL","FAIL","PASS","PASS","FAIL"] : Array(5).fill("PASS")));
  if (phase === "live-effective-red") expected.push("PASS","PASS","PASS","PASS","FAIL");
  if (phase.startsWith("direct-live-")) expected.push(...Array(2).fill(phase.endsWith("-red")?"FAIL":"PASS"));
  if (single) expected.push(...(phase === "quality-single-red" ? ["FAIL","FAIL","PASS"] : Array(3).fill("PASS")));
  assert.deepEqual(outcomes, expected);
  assert.match(result.stdout, phase === "episode-visible-red" ? /FAILURES= 4\s*$/ : (phase === "red" || phase === "caption-summary-red" || phase === "effective-summary-red") ? /FAILURES= 3\s*$/ : (phase === "audio-summary-red" || phase === "effective-summary-red" || phase === "direct-live-red" || phase === "quality-single-red") ? /FAILURES= 2\s*$/ : phase === "live-effective-red" ? /FAILURES= 1\s*$/ : /FAILURES= 0\s*$/);
  const renderer = routine(read("components/VideoPlayer/VideoPlayer.brs"), "RenderPlayerMenu");
  const fontDependent = /[▲▼◀▶▸✓⏸]/;
  assert.equal(fontDependent.test(renderer), phase === "red");
  if (phase === "green") {
    assert.match(renderer, /Arriba\/Abajo/);
    assert.match(renderer, /Izquierda\/Derecha/);
    assert.match(renderer, /Activa: /);
  }
  console.log("SUMMARY " + outcomes.filter(v => v === "PASS").length + " PASS " + outcomes.filter(v => v === "FAIL").length + " FAIL");
} finally {
  rmSync(dir, {recursive: true, force: true});
}
