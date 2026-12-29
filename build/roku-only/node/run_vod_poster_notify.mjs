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
assert.ok(source && brs && ["red", "green", "privacy-red", "privacy-green", "osd-red", "osd-green"].includes(phase),
  "Usage: node run_vod_poster_notify.mjs SOURCE BRS red|green|privacy-red|privacy-green|osd-red|osd-green");
const read = (...names) => {
  const available = names.map((name) => join(source, name)).filter(existsSync);
  assert.equal(available.length, 1, "Missing or ambiguous source: " + names.join(", "));
  return readFileSync(available[0], "utf8");
};
const player = read("components/VideoPlayer/VideoPlayer.brs");
const parts = [routine(player, "OnVodPosterUrlsChanged"), routine(player, "ApplyVodCoverUrls"),
  readFileSync(new URL("VodPosterNotifyFixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8")];
const osdPhase = phase.startsWith("osd-");
if (osdPhase) {
  const oldMain = parts[2];
  parts[2] = oldMain.replace("sub Main()", "sub CheckCoverUpdates()");
  if (player.includes("sub ArmOsdTimer(")) parts.push(routine(player, "ArmOsdTimer"));
  parts.push(routine(player, "ShowOSD"), routine(player, "CurPos"),
    routine(player, "RetireOsdTimer"),
    readFileSync(new URL("VodCoverOsdFixture.brs", import.meta.url), "utf8"));
}
const dir = mkdtempSync(join(tmpdir(), "xpr-seek-context-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  if (!phase.startsWith("privacy-") && !osdPhase) process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const fails = phase === "red" ? 2 : 0;
  assert.deepEqual(outcomes, [...Array(fails).fill("FAIL"), ...Array((osdPhase ? 5 : 4)-fails).fill("PASS")]);
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  if (phase.startsWith("privacy-")) {
    const coverLines = result.stdout.split(/\r?\n/).filter((line) => line.startsWith("[XuperCover]"));
    assert.equal(coverLines.length, 2);
    const rawPayloadCount = coverLines.filter((line) =>
      /fixture-valid-update|fixture-current-logo/.test(line)).length;
    const expectedRawCount = phase === "privacy-red" ? 2 : 0;
    assert.equal(rawPayloadCount, expectedRawCount, "Unexpected number of raw cover payloads");
    console.log(`COVER_DIAGNOSTICS ${coverLines.length} RAW_PAYLOADS ${rawPayloadCount}`);
  }
  if (osdPhase) {
    const rows = result.stdout.split(/\r?\n/).filter((line) => line.startsWith("[XuperOSD]"));
    assert.equal(rows.length, 1);
    assert.match(rows[0], /pos=.+vodDur=.+videoDur=/);
    const raw = Number(rows[0].includes("fixture-current-logo"));
    assert.equal(raw, phase === "osd-red" ? 1 : 0);
    console.log(`OSD_DIAGNOSTICS 1 RAW_PAYLOADS ${raw}`);
  }
  console.log(`SUMMARY ${phase} ${(osdPhase ? 5 : 4)-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
