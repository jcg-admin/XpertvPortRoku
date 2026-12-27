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
assert.ok(source && brs && ["red", "red-retired-terminal", "red-playing", "foreign-red", "green"].includes(phase), "Usage: node run_vod_terminal_error.mjs SOURCE BRS");
const home = readFileSync(join(source, "components/HomeScreen.brs"), "utf8");
const theme = readFileSync(join(source, "source/VisualTheme.brs"), "utf8");
const parts = [
  ...["OnPlayerState", "ShowVodPlaybackError", "HandleVodErrorKey", "IsLiveSection"]
    .map((name) => routine(home, name)),
  routine(theme, "Tern"),
  readFileSync(new URL("VodTerminalErrorFixture.brs", import.meta.url), "utf8")
    .replace(phase === "red" || phase === "red-retired-terminal" ? "    CheckPlayingOwnership()" : "\0", "")
    .replace(["foreign-red", "green"].includes(phase) ? "\0" : "    CheckForeignPlayer()", ""),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"),
];
const dir = mkdtempSync(join(tmpdir(), "xpr-vod-terminal-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const expected = [
    ...Array(8).fill("PASS"),
    ...Array(3).fill(phase === "red" ? "FAIL" : "PASS"),
    ...Array(3).fill("PASS"),
    ...Array(3).fill(["green", "foreign-red", "red-playing"].includes(phase) ? "PASS" : "FAIL"),
    ...(phase === "red-playing" ? ["FAIL", "FAIL", "PASS"] :
      ["green", "foreign-red"].includes(phase) ? ["PASS", "PASS", "PASS"] : []),
    ...(["green", "foreign-red"].includes(phase) ? [phase === "foreign-red" ? "FAIL" : "PASS"] : []),
  ];
  assert.deepEqual(outcomes, expected);
  const failed = expected.filter((status) => status === "FAIL").length;
  assert.match(result.stdout, new RegExp("FAILURES= " + failed + "\\s*$"));
  console.log(`SUMMARY ${phase} ${expected.length-failed} PASS ${failed} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
