import {videoBridgeFactory} from "./roku_harness_source.mjs";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

function routine(data, name) {
  const matches = [...data.matchAll(new RegExp(`^(sub|function) ${name}\\([^\\n]*\\n[\\s\\S]*?^end \\1\\r?$`, "gmi"))];
  assert.equal(matches.length, 1, name);
  return matches[0][0];
}

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "red-conflict", "green-conflict"].includes(phase));
const read = (name) => readFileSync(join(source, name), "utf8");
const here = (name) => readFileSync(new URL(name, import.meta.url), "utf8");
const player = read("components/VideoPlayer/VideoPlayer.brs");
const hardware = read("source/HardwareCapabilities.brs");
let support = here("../../../.agents/workspace/product-characterization/runs/coord-hevc-route-gate/doubles.brs")
  .split("sub Main()")[0]
  .replace("m.vodLicense = {}", "m.vodLicense = { variants:variants, subs:[], duration:0 }");
support = support.replace(routine(support, "Hardware_CodecSupported"),
  routine(hardware, "Hardware_CodecSupported"))
  .replace("m.hardwareInfo = {hevc:hevc}", "m.hardwareInfo = {avc:true,hevc:hevc}");
const parts = ["TryStartVod", "VodVariantScore", "ExtractVodLicense", "VodFirstStr",
  "VodTrackNumber", "VodTrackBitrate", "VodTrackHeight", "VodDurationOf"].map((name) => routine(player, name));
parts.push(routine(hardware, "Hardware_CodecLabel"), routine(hardware, "Hardware_CodecFromMetadata"));
if (player.includes("Hardware_VariantSupported(")) {
  parts.push(routine(read("source/HardwareCapabilities.brs"), "Hardware_VariantSupported"));
}
if (player.includes("ReadVideoBridgeHost(")) {
  parts.push(routine(readFileSync(videoBridgeFactory({source}).path, "utf8"), "ReadVideoBridgeHost"));
}
if (player.includes("VodQualityPreference()")) parts.push(readFileSync(join(source, "source/VodQualityPreference.brs"), "utf8"));
const dir = mkdtempSync(join(tmpdir(), "xpr-vod-unknown-"));
try {
  const file = join(dir, "probe.brs");
  const conflict = phase.endsWith("-conflict");
  const fixtureSwitch = `function CheckConflictingVariantMetadata() as Boolean\nreturn ${conflict}\nend function`;
  writeFileSync(file, [fixtureSwitch, ...parts, support, here("vod_license_codec_fixture.brs"),
    here("../../../tests/roku/check_value.brs")].join("\n"));
  const r = spawnSync(resolve(brs), ["-r", dir, file], {encoding:"utf8",timeout:15000});
  assert.ifError(r.error);
  assert.equal(r.status, 0, r.stderr);
  assert.equal(r.stderr, "");
  process.stdout.write(r.stdout);
  const checks = [...r.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((entry) => entry[1]);
  const expected = Array(10).fill("PASS");
  if (phase === "red") expected[0] = expected[1] = expected[9] = "FAIL";
  if (conflict) expected.push(...(phase === "red-conflict" ? ["FAIL", "PASS", "FAIL"] : Array(3).fill("PASS")));
  assert.deepEqual(checks, expected);
  console.log(`SUMMARY ${phase} ${checks.filter((status) => status === "PASS").length}/${expected.length}`);
} finally {
  rmSync(dir, {recursive:true,force:true});
}
