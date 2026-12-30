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
assert.ok(source && brs && ["red", "green"].includes(phase),
  "Usage: node run_display_mode_owner.mjs SOURCE BRS red|green");
const read = (...names) => {
  const available = names.map((name) => join(source, name)).filter(existsSync);
  assert.equal(available.length, 1, "Missing or ambiguous source: " + names.join(", "));
  return readFileSync(available[0], "utf8");
};
const path = join(source, "components/VideoPlayer/VideoViewportLayout.brs");
const layout = existsSync(path) ? readFileSync(path, "utf8") : read("components/VideoPlayer/VideoPlayer.brs");
const foreground = join(source, "components/VideoPlayer/PlaybackStatusProjection.brs");
const projection = existsSync(foreground) ? readFileSync(foreground, "utf8") : "";
const parts = [routine(layout, "OnDisplayMode"), routine(layout, "ApplyScreenFormat"), routine(read("source/ScreenModePreference.brs"), "ScreenFormats"), "function ScreenModePreference() as Integer\nreturn m.screenModeIdx\nend function",
  ...(projection.includes("sub RefreshPlaybackForeground(") ? [routine(projection, "RefreshPlaybackForeground")] : []),
  readFileSync(new URL("DisplayModeOwnerFixture.brs", import.meta.url), "utf8"),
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
  const fails = phase === "red" ? 2 : 0;
  assert.deepEqual(outcomes, [...Array(fails).fill("FAIL"), ...Array(8-fails).fill("PASS")]);
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${8-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
