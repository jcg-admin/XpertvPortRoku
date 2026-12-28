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
assert.ok(source && brs && ["red", "green", "path-red", "path-green", "mov-red"].includes(phase),
  "Usage: node run_media_path_format.mjs SOURCE BRS red|green|path-red|path-green");
const read = (...names) => {
  const available = names.map((name) => join(source, name)).filter(existsSync);
  assert.equal(available.length, 1, "Missing or ambiguous source: " + names.join(", "));
  return readFileSync(available[0], "utf8");
};
const player = read("components/VideoPlayer/VideoPlayer.brs");
const pathMode = phase.startsWith("path-");
const parts = [routine(player, "OnVodUrlSet"), routine(player, "StreamFormatForUrl"),
  readFileSync(new URL(pathMode ? "MediaRelativePathFixture.brs" : "MediaPathFormatFixture.brs",
    import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8")];
const dir = mkdtempSync(join(tmpdir(), "xpr-media-path-format-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const fails = phase === "red" ? 4 : phase === "path-red" ? 1 : phase === "mov-red" ? 2 : 0;
  const expected = pathMode
    ? [phase === "path-red" ? "FAIL" : "PASS", "PASS", "PASS"]
    : [
      ...Array(2).fill(phase === "red" ? "FAIL" : "PASS"),
      ...Array(3).fill("PASS"),
      phase === "green" ? "PASS" : "FAIL", "PASS",
      phase === "green" ? "PASS" : "FAIL", "PASS",
    ];
  assert.deepEqual(outcomes, expected);
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${expected.length-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
