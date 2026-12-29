import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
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
assert.ok(source && brs && ["red", "green", "order-red", "order-green", "fraction-red", "fraction-green", "clock-red", "clock-green", "boundary-red", "boundary-green", "blank-red", "blank-green", "line-end-red", "line-end-green", "bom-red", "bom-green", "handoff-red", "handoff-green"].includes(phase),
  "Usage: node run_srt_separator.mjs SOURCE BRS red|green|order-red|order-green|fraction-red|fraction-green|clock-red|clock-green|boundary-red|boundary-green|blank-red|blank-green|line-end-red|line-end-green|bom-red|bom-green|handoff-red|handoff-green");
const read = (...names) => {
  const available = names.map((name) => join(source, name)).filter(existsSync);
  assert.equal(available.length, 1, "Missing or ambiguous source: " + names.join(", "));
  return readFileSync(available[0], "utf8");
};
const player = read("components/VideoPlayer/subtitles/SubtitleTask.brs");
const ordering = phase.startsWith("order-");
const fraction = phase.startsWith("fraction-");
const handoff = phase.startsWith("handoff-");
const parts = [routine(player, "ParseSrt"), routine(player, "ParseBlock"), routine(player, "HmsToSec"),
  `function CheckCueOrdering() as Boolean\nreturn ${ordering}\nend function`,
  `function CheckCueFraction() as Boolean\nreturn ${fraction}\nend function`,
  ...(ordering || fraction || handoff ? [routine(read("components/VideoPlayer/subtitles/ApplicationSubtitles.brs"), "RenderSubAt")] : []),
  `function CheckCueClockRange() as Boolean\nreturn ${phase.startsWith("clock-")}\nend function`,
  `function CheckTimingBoundary() as Boolean\nreturn ${phase.startsWith("boundary-")}\nend function`,
  `function CheckBlankCue() as Boolean\nreturn ${phase.startsWith("blank-")}\nend function`,
  `function CheckLegacyLineEndings() as Boolean\nreturn ${phase.startsWith("line-end-")}\nend function`,
  `function CheckSubtitleBom() as Boolean\nreturn ${phase.startsWith("bom-")}\nend function`,
  `function CheckCaptionHandoff() as Boolean\nreturn ${handoff}\nend function`,
  readFileSync(new URL("SrtSeparatorFixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8")];
const dir = mkdtempSync(join(tmpdir(), "xpr-seek-context-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const phaseExpected = {
    red: ["FAIL", "FAIL", "PASS", "PASS"],
    green: Array(4).fill("PASS"),
    "order-red": [...Array(4).fill("PASS"), "FAIL", "PASS", "FAIL", "PASS", "FAIL"],
    "order-green": Array(9).fill("PASS"),
    "fraction-red": [...Array(4).fill("PASS"), ...Array(4).fill("FAIL"), "PASS"],
    "fraction-green": Array(9).fill("PASS"),
    "clock-red": [...Array(4).fill("PASS"), "FAIL", "FAIL", "PASS"],
    "clock-green": Array(7).fill("PASS"),
    "boundary-red": [...Array(4).fill("PASS"), "FAIL", "FAIL", "PASS"],
    "boundary-green": Array(7).fill("PASS"),
    "blank-red": [...Array(4).fill("PASS"), "FAIL", "PASS"],
    "blank-green": Array(6).fill("PASS"),
    "line-end-red": [...Array(4).fill("PASS"), "FAIL", "PASS"],
    "line-end-green": Array(6).fill("PASS"),
    "bom-red": [...Array(4).fill("PASS"), "FAIL", "PASS"],
    "bom-green": Array(6).fill("PASS"),
    "handoff-red": [...Array(5).fill("PASS"), "FAIL", "FAIL", "PASS"],
    "handoff-green": Array(8).fill("PASS"),
  };
  assert.deepEqual(outcomes, phaseExpected[phase]);
  const fails = outcomes.filter(mark => mark === "FAIL").length;
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${outcomes.length-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
