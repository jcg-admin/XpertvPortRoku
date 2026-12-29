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

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs, "Usage: node run_subtitle_lifecycle.mjs SOURCE BRS");
const subtitles = readFileSync(join(source, "components/VideoPlayer/subtitles/ApplicationSubtitles.brs"), "utf8");
const parts = [
  ...["OnSrtParsed", "SubOff", "LoadSub", "ResetSubContent", "SubtitlePosition", "RenderSubAt"]
    .map((name) => routine(subtitles, name)),
  readFileSync(new URL("SubtitleRevokeFixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"),
];
const dir = mkdtempSync(join(tmpdir(), "xpr-subtitle-lifecycle-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  if (phase === "red") {
    assert.match(result.stderr, /Attempting to set property on non-iterable value/);
    assert.doesNotMatch(result.stdout, /FAILURES=/);
    console.log("RED subtitle retirement: callback invalidated task before STOP");
  } else {
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  assert.deepEqual(outcomes, ["PASS","PASS"]);
  assert.match(result.stdout, /FAILURES= 0\s*$/);
  }
} finally {
  rmSync(dir, {recursive: true, force: true});
}
