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
assert.ok(source && brs && ["red", "legacy-red", "legacy-green", "current-red", "green"].includes(phase),
  "Usage: node run_caption_dedup.mjs SOURCE BRS green|current-red|legacy-red|legacy-green");
const read = (...names) => {
  const available = names.map((name) => join(source, name)).filter(existsSync);
  assert.equal(available.length, 1, "Missing or ambiguous source: " + names.join(", "));
  return readFileSync(available[0], "utf8");
};
const player = read("components/VideoPlayer/VideoPlayer.brs");
const owner = join(source, "components/VideoPlayer/subtitles/CaptionTrackSelection.brs");
const captions = existsSync(owner) ? readFileSync(owner, "utf8") : read("components/VideoPlayer/VideoPlayer.brs");
const parts = [routine(captions, "GetSubChoices"), routine(captions, "ApplySubChoice"), routine(player, "QuickCycleRow"),
  ...(captions.includes("function CaptionFieldText(") ? [routine(captions, "CaptionFieldText")] : []),
  readFileSync(new URL("caption_dedup_fixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8")];
for (const name of ["CaptionTrackId", "CaptionIdentityCounts", "CaptionRendererRetired",
  "NativeCaptionLanguageIdentity", "RememberNativeCaptionRequest", "OwnsNativeCaptionPreference", "ConfirmNativeCaptionPreference"]) {
  if (captions.includes("function " + name + "(") || captions.includes("sub " + name + "(")) parts.push(routine(captions, name));
}
const historical = phase === "red" || phase.startsWith("legacy-");
parts.push(`function CheckHistoricalDedup() as Boolean\nreturn ${historical}\nend function`);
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
  const fails = phase === "red" || phase === "legacy-red" ? 2 : phase === "current-red" ? 5 : 0;
  const count = historical ? 5 : 12;
  assert.equal(outcomes.length, count);
  if (phase === "current-red") {
    assert.deepEqual([...result.stdout.matchAll(/^FAIL (\{.*\})$/gm)].map(row=>JSON.parse(row[1]).label), [
      "Ambiguous and missing identities cannot become selectable rows", "Direct ambiguous ID cannot discard independent SRT",
      "Secondary identity of ambiguous track cannot be selected", "Unknown native ID cannot discard independent SRT",
      "Quick cycle skips ambiguous English and requests valid Spanish"
    ]);
  } else assert.deepEqual(outcomes, [...Array(fails).fill("FAIL"), ...Array(count-fails).fill("PASS")]);
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${count-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
