import {addLivePreviewOwnerFixture} from "./live_preview_owner_fixture.mjs";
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
assert.ok(source && brs && ["red", "epoch-red", "startup-red", "watchdog", "green"].includes(phase));
const read = (path) => readFileSync(join(source, path), "utf8");
const here = (path) => readFileSync(new URL(path, import.meta.url), "utf8");
const player = read("components/VideoPlayer/VideoPlayer.brs");
const launch = routine(player, "PlayUrl");
const write = 'm.video.control = "play"';
assert.equal(launch.split(write).length, 2);
const parts = [
  launch.replace(write, "RecordLiveLaunch(url, headers)\n    " + write),
  ...["OnVideoState", "OnControlChanged", "ObserveVideoRenderer", "RenewTerminalVodRenderer", "StreamFormatForUrl"]
    .map((name) => routine(player, name)),
  routine(read("source/ChannelUtilities.brs"), "SafeStr"),
  here("TerminalVideoRenewalFixture.brs").split("sub Main()")[0],
  (() => {
    const fixture = here("LiveWarmOriginRetryFixture.brs");
    if (!player.includes("LiveProxyPlaybackUrl(")) return fixture;
    return fixture.replace(routine(fixture, "RetireProxyForVod"), "");
  })(),
  here("../../../tests/roku/check_value.brs"),
];
if (player.includes("LiveProxyPlaybackUrl(")) {
  const transport = read("components/VideoPlayer/hls/LiveManifestTransport.brs");
  parts.push(routine(transport, "LiveProxyPlaybackUrl"), routine(transport, "RetireProxyForVod"));
}
if (phase === "watchdog") {
  for (const name of ["OnPlayerState", "IsLiveSection"])
    parts.push(routine(read("components/HomeScreen/HomeScreen.brs"), name));
  parts.push(routine(read("components/HomeScreen/LivePlaybackRecovery.brs"), "OnRecoveryWatch"));
  parts.push(here("LiveOriginWatchdogFixture.brs"));
} else parts.push("sub CheckLiveOriginWatchdog()\nend sub");
const dir = mkdtempSync(join(tmpdir(), "xpr-live-warm-origin-"));
try {
  const entry = join(dir, "Probe.brs");
  writeFileSync(entry, parts.join("\n"));addLivePreviewOwnerFixture(entry);
  const result = spawnSync(resolve(brs), ["-r", dir, entry], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const warm = phase === "red" ? "FAIL" : "PASS";
  assert.deepEqual(outcomes, ["PASS", "PASS", warm, warm, "PASS", "PASS", "PASS", "PASS", "PASS", "PASS", phase === "epoch-red" ? "FAIL" : warm, "PASS", ...Array(2).fill(phase === "startup-red" ? "FAIL" : "PASS"), "PASS", "PASS", "PASS", "PASS", ...(phase === "watchdog" ? Array(5).fill("PASS") : [])]);
  assert.match(result.stdout, phase === "red" ? /FAILURES= 3\s*$/ : phase === "epoch-red" ? /FAILURES= 1\s*$/ : phase === "startup-red" ? /FAILURES= 2\s*$/ : /FAILURES= 0\s*$/);
} finally {
  rmSync(dir, {recursive:true, force:true});
}
