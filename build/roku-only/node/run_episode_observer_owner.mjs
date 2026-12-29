import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green"].includes(phase));
const home = readFileSync(join(source, "components/HomeScreen/HomeScreen.brs"), "utf8");
const parts = ["OpenSeries", "OnEpisodesResp"].map((name) => {
  const matches = [...home.matchAll(new RegExp(`^sub ${name}\\([^\\n]*\\n[\\s\\S]*?^end sub\\r?$`, "gm"))];
  assert.equal(matches.length, 1, name);
  return matches[0][0];
});
for (const relative of ["./EpisodeObserverOwnerFixture.brs", "../../../tests/roku/check_value.brs"]) {
  parts.push(readFileSync(new URL(relative, import.meta.url), "utf8"));
}
const dir = mkdtempSync(join(tmpdir(), "xpr-episode-observers-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.stderr, "");
  assert.equal(result.status, 0);
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const expected = phase === "red" ? ["FAIL", "FAIL", "PASS", "FAIL", "FAIL", "PASS", "PASS", "PASS", "PASS"] : Array(9).fill("PASS");
  assert.deepEqual(outcomes, expected);
  console.log(`SUMMARY ${outcomes.filter((x) => x === "PASS").length} PASS ${outcomes.filter((x) => x === "FAIL").length} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
