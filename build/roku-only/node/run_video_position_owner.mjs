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
assert.ok(source && brs && ["red", "red-preinstall", "red-bridge", "green", "epoch-red", "epoch-green", "terminal-red", "terminal-green", "persist-owner"].includes(phase),
  "Usage: node run_video_position_owner.mjs SOURCE BRS red|green");
const read = (...names) => {
  const available = names.map((name) => join(source, name)).filter(existsSync);
  assert.equal(available.length, 1, "Missing or ambiguous source: " + names.join(", "));
  return readFileSync(available[0], "utf8");
};
const player = read("components/VideoPlayer/VideoPlayer.brs");
const parts = [routine(player, "OnPosition"), routine(player, "TryStartVodViaBridge"),
  `function CheckPositionEpoch() as Boolean\nreturn ${(phase.startsWith("epoch-") || phase === "persist-owner")}\nend function`,
  `function CheckTerminalPosition() as Boolean\nreturn ${phase.startsWith("terminal-")}\nend function`,
  readFileSync(new URL("VideoPositionOwnerFixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8")];
parts.push("sub ObserveVodWatchProgress(progress as Object, now as Integer)\n    m.persistCalls = m.persistCalls + 1\nend sub");
parts.push(`function CheckPersistenceNotice() as Boolean\nreturn ${phase === "persist-owner"}\nend function`);
const dir = mkdtempSync(join(tmpdir(), "xpr-video-position-owner-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const expected = [...Array(3).fill(phase === "red" ? "FAIL" : "PASS"), "PASS",
    (phase === "red" || phase === "red-preinstall") ? "FAIL" : "PASS", "PASS", "PASS",
    phase === "green" || phase === "persist-owner" || phase.startsWith("epoch-") || phase.startsWith("terminal-") ? "PASS" : "FAIL", "PASS"];
  if (phase.startsWith("epoch-") || phase === "persist-owner") expected.push(...Array(2).fill(phase === "epoch-red" ? "FAIL" : "PASS"), "PASS");
  if (phase.startsWith("terminal-")) expected.push(...Array(2).fill(phase === "terminal-red" ? "FAIL" : "PASS"), "PASS");
  if (phase === "persist-owner") expected.push("PASS");
  const fails = expected.filter((outcome) => outcome === "FAIL").length;
  assert.deepEqual(outcomes, expected);
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${expected.length-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
