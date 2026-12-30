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
assert.ok(source && brs && ["red", "red-resume", "red-manual", "red-nohelper", "audio-red", "switch-format-red", "switch-format-green", "seek-owner-red", "seek-owner-green", "deferred-red", "deferred-green", "deferred-rejected-red", "deferred-rejected-green", "green"].includes(phase));
const read = (name) => readFileSync(join(source, name), "utf8");
const here = (name) => readFileSync(new URL(name, import.meta.url), "utf8");
const player = read("components/VideoPlayer/VideoPlayer.brs");
let support = here("../../../.agents/workspace/product-characterization/runs/coord-hevc-route-gate/doubles.brs")
  .split("sub Main()")[0]
  .replace("m.vodLicense = {}", "m.vodLicense = { variants:variants, subs:[], duration:0 }");
support = support.replace(routine(support, "Hardware_CodecSupported"),
  routine(read("source/HardwareCapabilities.brs"), "Hardware_CodecSupported"))
  .replace("m.hardwareInfo = {hevc:hevc}", "m.hardwareInfo = {avc:true,hevc:hevc,av1:m.av1}");
const parts = ["TryStartVod", "VodVariantScore", "SwitchVodVariantByIndex", "ApplyAudioChoice", "CurPos"].map((name) => routine(player, name));
const preference = read("components/VideoPlayer/audio/NativeAudioPreference.brs");
if (player.includes("RememberNativeAudioRequest(requested)")) {
  parts.push(...["RememberNativeAudioRequest", "NativeAudioLanguageIdentity",
    "ConfirmNativeAudioPreference", "OwnsNativeAudioPreference"].map(name => routine(preference, name)));
}
parts.push(read("source/NativeAudioTracks.brs"));

parts.push(`function IsHistoricalAudioVariantCase() as Boolean\nreturn ${phase === "audio-red"}\nend function`);
const cases = [
  ["start unknown", 'm.av1 = invalid\nRouteCase("start unknown", false, "bridge.invalid",[Variant("AV1")],"AV1",1,0)', 3, true],
  ["switch unknown", 'SwitchCase("switch unknown", invalid, 1, 0)', 3, true],
  ["start explicit", 'm.av1 = false\nRouteCase("start explicit", false, "bridge.invalid",[Variant("AV1")],"AV1",0,1)', 3, false],
  ["switch explicit", 'SwitchCase("switch explicit", false, 0, 1)', 3, false],
  ["switch supported", 'SwitchCase("switch supported", true, 1, 0)', 3, false],
  ["fractional resume", 'SwitchCase("fractional resume", true, 1, 0, 5.75, 5)', 3, false],
  ["early resume", 'SwitchCase("early resume", true, 1, 0, 2.75, 0)', 3, false],
  ["missing resume", 'SwitchCase("missing resume", true, 1, 0, invalid, 0)', 3, false],
  ["mixed hardware unsupported", 'SwitchCase("mixed hardware unsupported", false, 0, 1, 5, 5, true)', 3, false],
  ["mixed hardware compatible", 'SwitchCase("mixed hardware compatible", true, 1, 0, 5, 5, true)', 3, false],
  ["mixed hardware unknown", 'SwitchCase("mixed hardware unknown", invalid, 1, 0, 5, 5, true)', 3, false],
  ["compatible without helper", 'SwitchCase("compatible without helper", true, 1, 0, 5, 5, true, "")', 3, false],
  ["rejected manual audio", 'CheckRejectedAudioChoice()', 3, false],
  ["unsupported without helper", 'RejectUnsupportedWithoutHelper()', 3, false],
];
if (phase.startsWith("deferred-")) {
  cases.push(["paused source replacement", "CheckDeferredSourceSwitch()", 9, false]);
  if (phase.startsWith("deferred-rejected-")) cases.push(["rejected deferred replacement", "CheckRejectedDeferredChoice()", 5, false]);
  parts.push(...["ApplySubItemChoice", "GetVodRetrySnapshot"].map(name => routine(player, name)));
  const transport = read("components/VideoPlayer/PlaybackTransportControls.brs");
  parts.push(...["TogglePlaybackPause", "PlaybackTransportAdmitted"].map(name => routine(transport, name)));
  for (const name of ["QueueVodPausedSourceChoice","ResumeDeferredVodSourceChoice","VodSourceSwitchPosition"]) {
    if (player.includes(`function ${name}(`)) parts.push(routine(player, name));
  }
}
if (phase.startsWith("seek-owner-")) cases.push(["quality seek ownership", "CheckQualitySeekOwnership()", 2, false]);
if (phase.startsWith("switch-format-")) cases.push(["quality format ownership", "CheckSwitchFormatOwnership()", 2, false]);
if (player.includes("function VodMenuSourcePending(")) parts.push(routine(player, "VodMenuSourcePending"));
if (player.includes("Hardware_VariantSupported(")) {
  parts.push(routine(read("source/HardwareCapabilities.brs"), "Hardware_VariantSupported"));
}
if (player.includes("ReadVideoBridgeHost(")) {
  parts.push(routine(readFileSync(videoBridgeFactory({source}).path, "utf8"), "ReadVideoBridgeHost"));
}
if (player.includes("VodQualityPreference()")) parts.push(readFileSync(join(source, "source/VodQualityPreference.brs"), "utf8"));
const dir = mkdtempSync(join(tmpdir(), "xpr-vod-unknown-"));
try {
  for (const [name, body, count, oldError] of cases) {
    const file = join(dir, "probe.brs");
    writeFileSync(file, [...parts, support, here("VodUnknownFixture.brs"),
      here("../../../tests/roku/check_value.brs"),
      `sub Main()\nm.failures = 0\n${body}\nprint "FAILURES=";m.failures.ToStr()\nend sub`].join("\n"));
    const r = spawnSync(resolve(brs), ["-r", dir, file], {encoding:"utf8",timeout:15000});
    assert.ifError(r.error);
    assert.equal(r.status, 0, r.stderr);
    if (phase === "red" && oldError) {
      assert.match(r.stderr, /Attempting to NOT non-boolean value\.\s+value type: Invalid/);
      assert.doesNotMatch(r.stdout, /FAILURES=/);
      console.log(`RED ${name}: Invalid cannot be negated (interpreter exit 0)`);
    } else if ((phase === "red-resume" || phase === "red") && ["fractional resume", "early resume"].includes(name)) {
      assert.match(r.stderr, /CurPos declares return value of type Integer/);
      console.log(`RED ${name}: CurPos rejects the fractional Video position`);
    } else if (phase === "red-manual" && name === "mixed hardware unsupported") {
      assert.equal(r.stderr, "");
      assert.match(r.stdout, /FAILURES= 2\s*$/);
      assert.equal([...r.stdout.matchAll(/^FAIL \{/gm)].length, 2);
      assert.equal([...r.stdout.matchAll(/^PASS \{/gm)].length, 1);
      console.log("RED mixed hardware unsupported: 1 PASS 2 FAIL");
    } else if (phase === "red-nohelper" && name === "unsupported without helper") {
      assert.equal(r.stderr, "");
      assert.match(r.stdout, /FAILURES= 3\s*$/);
      assert.equal([...r.stdout.matchAll(/^FAIL \{/gm)].length, 3);
      console.log("RED unsupported without helper: 0 PASS 3 FAIL");
    } else if (phase === "audio-red" && name === "rejected manual audio") {
      assert.equal(r.stderr, "");
      assert.match(r.stdout, /FAILURES= 2\s*$/);
      assert.equal([...r.stdout.matchAll(/^FAIL \{/gm)].length, 2);
      process.stdout.write(r.stdout);
    } else if (phase === "deferred-rejected-red" && name === "rejected deferred replacement") {
      assert.equal(r.stderr, "");
      assert.match(r.stdout, /FAILURES= 3\s*$/);
      process.stdout.write(r.stdout);
    } else if (phase === "deferred-red" && name === "paused source replacement") {
      assert.equal(r.stderr, "");
      assert.match(r.stdout, /FAILURES= 9\s*$/);
      process.stdout.write(r.stdout);
    } else if ((phase === "switch-format-red" && name === "quality format ownership") || (phase === "seek-owner-red" && name === "quality seek ownership")) {
      assert.equal(r.stderr, "");
      assert.match(r.stdout, /FAILURES= 1\s*$/);
      process.stdout.write(r.stdout);
    } else {
      assert.equal(r.stderr, "");
      assert.equal([...r.stdout.matchAll(/^PASS \{/gm)].length, count, r.stdout);
      assert.match(r.stdout, /FAILURES= 0\s*$/);
      console.log(`PASS ${name}: ${count}/${count}`);
    }
  }
} finally {
  rmSync(dir, {recursive:true,force:true});
}
