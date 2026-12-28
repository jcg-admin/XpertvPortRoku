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
assert.ok(source && brs && ["red", "route-red", "green"].includes(phase));
const read = (path) => readFileSync(join(source, path), "utf8");
const player = read("components/VideoPlayer/VideoPlayer.brs");
const parts = [
  ...["OnSlbResp", "OnLicResp"].map((name) => routine(player, name)),
  ...["SafeStr", "IsValidStr"].map((name) => routine(read("source/ChannelUtilities.brs"), name)),
  readFileSync(new URL("LiveResponseOwnerFixture.brs", import.meta.url), "utf8")
    .replace(phase === "red" ? "    CheckUsableLicenseRoutes()" : "\0", "")
    .replace(phase === "green" ? "\0" : "    CheckLicenseRouteShapes(usable)", ""),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"),
];
const dir = mkdtempSync(join(tmpdir(), "xpr-live-response-owner-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  assert.deepEqual(outcomes, [...Array(4).fill(phase === "red" ? "FAIL" : "PASS"),
    ...Array(4).fill("PASS"), ...Array(phase === "red" ? 0 : 3).fill(phase === "route-red" ? "FAIL" : "PASS"),
    ...Array(phase === "green" ? 3 : 0).fill("PASS")]);
  const failures = outcomes.filter((status) => status === "FAIL").length;
  assert.match(result.stdout, new RegExp(`FAILURES= ${failures}\\s*$`));
  console.log(`SUMMARY ${outcomes.length - failures} PASS ${failures} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
