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
assert.ok(source && brs && ["red", "green", "registration-red", "registration-green", undefined].includes(phase),
  "Usage: node run_vod_duration_revoke.mjs SOURCE BRS [phase]");
const registration = phase?.startsWith("registration-") ?? false;
const read = (path) => readFileSync(join(source, path), "utf8");
const durationProbe = read("components/VideoPlayer/vod/VodDurationProbe.brs");
const player = read("components/VideoPlayer/VideoPlayer.brs");
const parts = [
  ...["StopVodDurTask", "OnVodDurDone"].map((name) => routine(durationProbe, name)),
  ...(registration ? [routine(durationProbe, "StartVodDurTask").replace('CreateObject("roSGNode", "VodDurTask")', "CreateDurationFixtureTask()")] : []),
  `function CheckVodDurationRegistration() as Boolean\nreturn ${registration}\nend function`,
  routine(player, "CurPos"),
  readFileSync(new URL("VodDurationRevokeFixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"),
];
const dir = mkdtempSync(join(tmpdir(), "xpr-vod-duration-owner-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const expected = phase === "red" ? ["FAIL", "PASS"] : ["PASS", "PASS"];
  if (registration) expected.push("PASS", phase === "registration-red" ? "FAIL" : "PASS", "PASS");
  assert.deepEqual(outcomes, expected);
  assert.match(result.stdout, new RegExp(`FAILURES= ${expected.filter(x => x === "FAIL").length}\\s*$`));
} finally {
  rmSync(dir, {recursive: true, force: true});
}
