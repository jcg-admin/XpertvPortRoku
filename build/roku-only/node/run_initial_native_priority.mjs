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
assert.ok(source && brs && ["red", "red-capability", "red-format", "green-format", "green", "route-red", "route-green", "templates-red", "templates-green", "uhd-red", "uhd-green", "quality-red", "quality-green"].includes(phase));
const read = (name) => readFileSync(join(source, name), "utf8");
const here = (name) => readFileSync(new URL(name, import.meta.url), "utf8");
const player = read("components/VideoPlayer/VideoPlayer.brs");
let support = here("../../../.agents/workspace/product-characterization/runs/coord-hevc-route-gate/doubles.brs")
  .split("sub Main()")[0]
  .replace("m.vodLicense = {}", "m.vodLicense = { variants:variants, subs:[], duration:0 }");
support = support.replace(routine(support, "Hardware_CodecSupported"),
  routine(read("source/HardwareCapabilities.brs"), "Hardware_CodecSupported"))
  .replace("m.hardwareInfo = {hevc:hevc}", "m.hardwareInfo = {avc:true,hevc:hevc,av1:m.av1,model:m.fixtureModel,hevcMain4k:m.fixtureMain4k,hevcMain10:m.fixtureMain10}");
support = support.replace(routine(support, "StreamFormatForUrl"), routine(player, "StreamFormatForUrl"));
support = support.replace("    return template", '    if m.rejectRoute = true then return ""\n    return template');
support = support.replace('    return {vodUrl: "http://source.invalid/video_media.ts"}',
  '    if m.routeTemplate <> invalid then return {vodUrl:m.routeTemplate}\n    return {vodUrl: "http://source.invalid/video_media.ts"}');
support = support.replace('    return [{host:"source.invalid", auth:""}]',
  '    if m.distinctRouteAuth = true then return [{host:"source.invalid", auth:"first"}, {host:"source.invalid", auth:"second"}]\n    return [{host:"source.invalid", auth:""}]');
support = support.replace(routine(support, "StreamHeaders"),
  'function StreamHeaders(k as Object, auth as String, license as String) as Object\nreturn {testAuthorization: auth}\nend function');
const parts = ["TryStartVod", "VodVariantScore"].map((name) => routine(player, name));
const cases = [
 ["unknown native before unsupported Bridge", 'v = Variant("AV1")\nv.height = 2160\nv.frameRate = 60\nv.bitrateKbps = 10000\nRouteCase("unknown native before unsupported Bridge", false, "bridge.invalid", [Variant("H.265/HEVC"),v],"AV1",1,0)', 3],
 ["known native over Bridge", 'v = Variant("H.264/AVC")\nv.height = 2160\nv.frameRate = 60\nv.bitrateKbps = 10000\nRouteCase("known native over Bridge", false, "bridge.invalid", [Variant("H.265/HEVC"),v],"H.264/AVC",1,0)', 3],
 ["incompatible Bridge fallback", 'RouteCase("incompatible Bridge fallback", false, "bridge.invalid", [Variant("H.265/HEVC")],"H.265/HEVC",0,1)', 3],
 ["unsupported AV1 without Bridge", 'm.av1 = false\nRouteCase("unsupported AV1 without Bridge", false, "", [Variant("AV1")],"",0,0)', 5],
 ["unknown AV1 without Bridge", 'm.av1 = invalid\nRouteCase("unknown AV1 without Bridge", false, "", [Variant("AV1")],"AV1",1,0)', 3],
 ["AV1-only Bridge with HEVC-capable hardware", 'm.av1 = false\nRouteCase("AV1-only Bridge with HEVC-capable hardware", true, "bridge.invalid", [Variant("AV1")],"AV1",0,1)', 3],
];
if (phase.startsWith("quality-")) {
  cases.push(["initial quality preference", `m.qualityPreference = "720"
lo = Variant("H.264/AVC")
lo.height = 720
lo.mediaCode = "lo"
hi = Variant("H.264/AVC")
hi.height = 1080
hi.mediaCode = "hi"
RouteCase("Native quality preference", false, "", [hi,lo], "H.264/AVC", 1, 0)
check_value("Preferred 720p is selected",720,m.vodVariants[0].height)
check_value("Unselected 1080p remains available",true,m.vodVariants.Count() = 4)
m.qualityPreference = "2160"
v = Variant("H.265/HEVC")
v.height = 2160
RouteCase("Compatibility precedes preferred UHD", false, "bridge.invalid", [v,hi], "H.264/AVC", 1, 0)
check_value("Known native retains priority",1080,m.vodVariants[0].height)`,9]);
}
if (phase.startsWith("uhd-")) {
  cases.push(["Express prefers the available 1080p variant", `m.fixtureModel = "3930X"
m.fixtureMain4k = false
m.fixtureMain10 = false
v = Variant("H.265/HEVC")
v.height = 2160
RouteCase("The Express uses the available AVC source", true, "", [v, Variant("H.264/AVC")], "H.264/AVC", 1, 0)
check_value("The known incompatible UHD source is not retried", 2, m.vodVariants.Count())`, 4]);
  cases.push(["Express reports only incompatible UHD", `m.fixtureModel = "3930X"
m.fixtureMain4k = false
m.fixtureMain10 = false
v = Variant("H.265/HEVC")
v.height = 2160
RouteCase("UHD-only title cannot start on the Express", true, "", [v], "", 0, 0)
check_value("Incompatible UHD has a specific diagnosis", "vod_4k_not_supported", m.top.lastErrorDetail)`, 6]);
  cases.push(["Confirmed UHD support keeps the route", `m.fixtureModel = "fixture-other"
m.fixtureMain4k = true
m.fixtureMain10 = true
v = Variant("H.265/HEVC")
v.height = 2160
RouteCase("Capable device retains the UHD source", true, "", [v], "H.265/HEVC", 1, 0)`, 3]);
}
if (phase.endsWith("-format")) {
  cases.push(["padded native format", `v = Variant("H.264/AVC")
v.videoFormat = " mp4 "
RouteCase("padded native format", false, "", [v],"H.264/AVC",1,0)
check_value("Padded MP4 metadata preserves the direct MP4 route", "mp4", m.vodVariants[0].format)
check_value("TS remains an alternate and not the only candidate", true, m.vodVariants.Count() = 2 and m.vodVariants[1].format = "ts")`, 5]);
}
if (phase.startsWith("route-")) {
  cases.push(["eligible codec with unavailable direct route", `m.rejectRoute = true
m.vodLicense = {variants:[Variant("H.265/HEVC"), Variant("H.264/AVC")], subs:[], duration:90}
m.slbDataVod = {}
m.top = {}
m.hardwareInfo = {hevc:false, avc:true}
m.host = ""
m.directCalls = 0
m.bridgeCalls = 0
TryStartVod()
check_value("A candidate with no resolved URL is an access failure, not incompatible", "error", m.top.state)
check_value("Missing routes never issue native or Bridge playback", true, m.directCalls = 0 and m.bridgeCalls = 0)`, 2]);
}
if (phase.startsWith("templates-")) {
  cases.push(["unmodified template must not repeat", `m.routeTemplate = "https://source.invalid/master.m3u8"
v = Variant("H.264/AVC")
RouteCase("existing secure HLS stays direct", false, "", [v], "H.264/AVC", 1, 0)
check_value("Untouched HLS path is not repeated as a second container", 1, m.vodVariants.Count())
check_value("Already secure route is probed once per authorized entry", 1, m.vodVariants[0].urls.Count())`, 5]);
  if (phase === "templates-green") {
    cases.push(["same URL keeps authorized entries distinct", `m.routeTemplate = "https://source.invalid/stream"
m.distinctRouteAuth = true
v = Variant("H.264/AVC")
RouteCase("two authorized contexts stay direct", false, "", [v], "H.264/AVC", 1, 0)
check_value("Same URL can have two distinct transport contexts", true, m.vodVariants[0].urls.Count() = 2 and m.vodVariants[0].urls[0] = m.vodVariants[0].urls[1])
check_value("Each index retains its own authorization context", true, m.vodVariants[0].urlHeaders[0].testAuthorization = "first" and m.vodVariants[0].urlHeaders[1].testAuthorization = "second")`, 5]);
  }
  cases.push(["only mutate primary path and scheme", `m.routeTemplate = "http://source.invalid/resource_media.ts?ref=http://fixture.invalid/sample_media.ts"
v = Variant("H.264/AVC")
RouteCase("Declared MP4 can use a path variant", false, "", [v], "H.264/AVC", 1, 0)
check_value("Container alternative leaves the query unchanged", true, m.vodVariants[0].urls[0] = "http://source.invalid/resource_media.mp4?ref=http://fixture.invalid/sample_media.ts")
check_value("Secure alternative leaves the query unchanged", true, m.vodVariants[0].urls[1] = "https://source.invalid/resource_media.mp4?ref=http://fixture.invalid/sample_media.ts")`, 5]);
}
if (player.includes("Hardware_VariantSupported(")) {
  parts.push(routine(read("source/HardwareCapabilities.brs"), "Hardware_VariantSupported"));
}
if (player.includes("ReadVideoBridgeHost(")) {
  parts.push(routine(readFileSync(videoBridgeFactory({source}).path, "utf8"), "ReadVideoBridgeHost"));
}
if (phase === "uhd-green") {
  cases.push(["non-UHD definite rejection", `m.av1 = false
RouteCase("Known rejected AV1 cannot start without optional Bridge", false, "", [Variant("AV1")], "", 0, 0)
check_value("Known rejected AV1 identifies exhausted compatible variants", "vod_no_compatible_variant", m.top.lastErrorDetail)`, 6]);
}
if (player.includes("VodQualityPreference()")) {
  const preference = read("source/VodQualityPreference.brs");
  parts.push(preference.replace('CreateObject("roRegistrySection", "xuper_prefs")', "QualityRegistry()"));
  parts.push(`function QualityRegistry() as Object
return {Exists:QualityExists, Read:QualityRead, qualityPreference:m.qualityPreference}
end function
function QualityExists(key as String) as Boolean
return m.qualityPreference <> invalid
end function
function QualityRead(key as String) as Dynamic
return m.qualityPreference
end function`);
}
const dir = mkdtempSync(join(tmpdir(), "xpr-vod-unknown-"));
try {
  for (const [name, body, count] of cases) {
    const file = join(dir, "probe.brs");
    writeFileSync(file, [...parts, support, "sub SetPlaybackUiState(value as String)\nend sub",
      "sub FailVodPortalSelection()\nm.top.state = \"error\"\nend sub",
      here("../../../tests/roku/check_value.brs"),
      `sub Main()\nm.failures = 0\n${body}\nprint "FAILURES=";m.failures.ToStr()\nend sub`].join("\n"));
    const r = spawnSync(resolve(brs), ["-r", dir, file], {encoding:"utf8",timeout:15000});
    assert.ifError(r.error);
    assert.equal(r.status, 0, r.stderr);
    assert.equal(r.stderr, "");
    process.stdout.write(r.stdout);
    const checks = [...r.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]);
    const oldCapability = phase === "red-capability" || phase === "red";
    if (phase === "quality-red" && name === "initial quality preference") {
      assert.equal(checks.length,9);
      assert.equal(checks.filter(mark => mark === "FAIL").length,1);
    } else if (phase === "uhd-red" && name === "Express prefers the available 1080p variant") {
      assert.deepEqual(checks, ["PASS", "PASS", "PASS", "FAIL"]);
    } else if (phase === "uhd-red" && name === "Express reports only incompatible UHD") {
      assert.deepEqual(checks, ["FAIL", "FAIL", "FAIL", "FAIL", "PASS", "FAIL"]);
    } else if (phase === "templates-red" && ["unmodified template must not repeat", "only mutate primary path and scheme"].includes(name)) {
      assert.deepEqual(checks, ["PASS", "PASS", "PASS", "FAIL", "FAIL"]);
    } else if (phase === "route-red" && name === "eligible codec with unavailable direct route") {
      assert.deepEqual(checks, ["FAIL", "PASS"]);
    } else if (phase === "red-format" && name === "padded native format") {
      assert.deepEqual(checks, ["PASS", "PASS", "PASS", "FAIL", "FAIL"]);
    } else if (oldCapability && name === "unsupported AV1 without Bridge") {
      assert.deepEqual(checks, ["FAIL", "FAIL", "FAIL", "FAIL", "PASS"]);
    } else {
      assert.equal(checks.length, count);
      const expectedFailures = phase === "red" && name === "unknown native before unsupported Bridge" ? 3
        : oldCapability && name === "AV1-only Bridge with HEVC-capable hardware" ? 2 : 0;
      assert.equal(checks.filter((outcome) => outcome === "FAIL").length, expectedFailures);
    }
  }
} finally {
  rmSync(dir, {recursive:true, force:true});
}
