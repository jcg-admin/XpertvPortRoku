import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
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
assert.ok(["green", "owner-red"].includes(phase));
assert.ok(source && brs, "Usage: node run_vod_progress_projection.mjs SOURCE BRS");
const read = (path) => readFileSync(join(source, path), "utf8");
const player = read("components/VideoPlayer/VideoPlayer.brs");
const progress = read("components/VideoPlayer/vod/VodProgressPresentation.brs");
const parts = [
  ...["UpdateVodProgress", "SyncVodDurationFromVideo"].map((name) => routine(progress, name)),
  routine(player, "FmtTime"),
  routine(read("source/ChannelUtilities.brs"), "SafeStr"),
  readFileSync(new URL("VodProgressProjectionFixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"),
];
const dir = mkdtempSync(join(tmpdir(), "xpr-vod-progress-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = runDirectedBrs(brs, ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const expected = phase === "owner-red" ? [...Array(11).fill("PASS"), ...Array(5).fill("FAIL"), "PASS", "PASS"] : Array(18).fill("PASS");
  assert.deepEqual(outcomes, expected);
  assert.match(result.stdout, new RegExp("FAILURES= " + (phase === "owner-red" ? 5 : 0) + "\\s*$"));
  console.log("SUMMARY " + outcomes.filter(x=>x==="PASS").length + " PASS " + outcomes.filter(x=>x==="FAIL").length + " FAIL");
} finally {
  rmSync(dir, {recursive: true, force: true});
}
