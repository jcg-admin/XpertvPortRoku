import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

function routine(data, name) {
  const code = data.match(new RegExp(`^(sub|function) ${name}\\([^\\n]*\\n[\\s\\S]*?^end \\1\\r?$`, "mi"))?.[0];
  assert.ok(code, name);
  return code;
}
const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "characterize", "same-retry"].includes(phase));
const read = (path) => readFileSync(join(source, path), "utf8");
const here = (path) => readFileSync(new URL(path, import.meta.url), "utf8");
const player = read("components/VideoPlayer.brs");
const parts = ["OnVodSlbResp", "OnVodLicResp", "DetachVodPortalTask", "FailVodPortalSelection",
  "TryStartVod", "VodVariantScore", "GetQualityChoices", "VodQualityOptionLabel", "VodQualityShort",
  "ApplyAudioChoice", "SwitchVodVariantByIndex", "CurPos"].map((name) => routine(player, name));
let oldFixture = here("../../../.agents/workspace/product-characterization/runs/coord-hevc-route-gate/doubles.brs")
  .split("sub Main()")[0];
const taskFixture = here("VodPortalHandoffFixture.brs").split("sub Main()")[0];
const captions = read("components/CaptionTrackSelection.brs");
parts.push(routine(captions, "GetSubChoices"), routine(captions, "ApplySubChoice"));
const recovery = phase === "characterize";
const sameRetry = phase === "same-retry";
if (recovery || sameRetry) {
  oldFixture = oldFixture.replace(routine(oldFixture, "VodCollectCdns"), routine(player, "VodCollectCdns"));
  parts.push(...["OnVodContentSet", "GetCachedSlb", "HostOf"].map((name) => routine(player, name)));
  parts.push(routine(read("components/ApplicationSubtitles.brs"), "ResetSubContent"));
  parts.push(routine(read("source/ChannelUtilities.brs"), "IsValidStr"));
}
if (!recovery && !sameRetry) parts.push("sub CharacterizeNewVodTitle()\nend sub");
if (sameRetry) parts.push(routine(player, "OnControlChanged"));
else parts.push("sub CharacterizeSameVodTitle()\nend sub");
parts.push(`function CheckVodTitleRecovery() as Boolean\nreturn ${recovery}\nend function`);
parts.push(`function CheckSameVodRetry() as Boolean\nreturn ${sameRetry}\nend function`);
const dir = mkdtempSync(join(tmpdir(), "xpr-vod-menu-readiness-"));
try {
  const entry = join(dir, "Probe.brs");
  writeFileSync(entry, [...parts, oldFixture, taskFixture, here("VodMenuReadinessFixture.brs"),
    ...((recovery || sameRetry) ? [here("VodMenuTitleRecoveryFixture.brs")] : []),
    ...(sameRetry ? [here("VodSameTitleRetryFixture.brs")] : []),
    here("../../../tests/roku/check_value.brs")].join("\n"));
  const run = spawnSync(resolve(brs), ["-r", dir, entry], { encoding: "utf8", timeout: 15000 });
  assert.ifError(run.error);
  assert.equal(run.status, 0, run.stderr);
  assert.equal(run.stderr, "");
  process.stdout.write(run.stdout);
  const rows = [...run.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((row) => row[1]);
  assert.deepEqual(rows, [
    ...Array(2).fill(phase === "red" ? "FAIL" : "PASS"), "PASS",
    ...Array(4).fill(phase === "red" ? "FAIL" : "PASS"), "PASS", "PASS",
    ...(recovery ? Array(6).fill("PASS") : []),
    ...(sameRetry ? Array(10).fill("PASS") : []),
  ]);
  assert.match(run.stdout, phase === "red" ? /FAILURES= 6\s*$/ : /FAILURES= 0\s*$/);
} finally {
  rmSync(dir, { recursive: true, force: true });
}
