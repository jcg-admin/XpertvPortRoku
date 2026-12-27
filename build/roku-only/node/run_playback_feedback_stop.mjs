import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "red-osd", "green", "proxy-red", "proxy-green", "fallback-red", "fallback-green"].includes(phase));
const player = readFileSync(join(source, "components/VideoPlayer.brs"), "utf8");
const fallbackCase = phase.startsWith("fallback-");
const routines = ["OnControlChanged", "RetireOsdTimer", "HideOSD", ...(fallbackCase ? ["RetireVodSelection"] : []), ...(phase !== "red" ? ["ClearAvFeedback"] : [])];
const parts = routines.map((name) => {
  const found = [...player.matchAll(new RegExp("^sub " + name + "\\([^\\n]*\\n[\\s\\S]*?^end sub\\r?$", "gm"))];
  assert.equal(found.length, 1, name);
  return found[0][0];
});
const proxyCase = phase.startsWith("proxy-");
if (player.includes("RetireProxyForVod()")) {
  const transport = readFileSync(join(source, "components/LiveManifestTransport.brs"), "utf8");
  const retire = transport.match(/^sub RetireProxyForVod\([^\n]*\n[\s\S]*?^end sub\r?$/m);
  assert.ok(retire, "RetireProxyForVod");
  parts.push(retire[0]);
}
if (fallbackCase || player.includes("RetireVodFallbackTimer()")) {
  const recovery = readFileSync(join(source, "components/VodVariantRecovery.brs"), "utf8");
  const retire = recovery.match(/^sub RetireVodFallbackTimer\([^\n]*\n[\s\S]*?^end sub\r?$/m);
  if (player.includes("RetireVodFallbackTimer()")) {
    assert.ok(retire);
    parts.push(retire[0]);
  }
  if (!fallbackCase) parts.push("sub OnVodFallbackTimer(event as Object)\nend sub");
  else {
    const callback = recovery.match(/^sub OnVodFallbackTimer\([^\n]*\n[\s\S]*?^end sub\r?$/m);
    assert.ok(callback);
    parts.push(callback[0]);
    const utilities = readFileSync(join(source, "source/ChannelUtilities.brs"), "utf8");
    const safeString = utilities.match(/^function SafeStr.*(\n[^\n]*)*?\nend function/m);
    assert.ok(safeString);
    parts.push(safeString[0]);
  }
} else parts.push("sub OnVodFallbackTimer(event as Object)\nend sub");
parts.push(`function CheckFallbackStop() as Boolean\nreturn ${fallbackCase}\nend function`);
parts.push(`function CheckProxyStop() as Boolean\nreturn ${proxyCase}\nend function`);
parts.push(...["PlaybackFeedbackStopFixture.brs", "check_value.brs"].map((name) =>
  readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8")));
const temp = mkdtempSync(join(tmpdir(), "xpr-playback-feedback-stop-"));
try {
  const script = join(temp, "Probe.brs");
  writeFileSync(script, parts.join("\n"));
  assert.ok(existsSync(resolve(brs)));
  const result = spawnSync(resolve(brs), ["-r", temp, script], { encoding: "utf8", timeout: 15000 });
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const marks = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const expected = ["PASS", "PASS", ...Array(2).fill(phase === "red" ? "FAIL" : "PASS"),
    ...Array(3).fill(phase === "green" || proxyCase || fallbackCase ? "PASS" : "FAIL")];
  if (proxyCase) expected.push(...Array(2).fill(phase === "proxy-green" ? "PASS" : "FAIL"));
  if (fallbackCase) expected.push(...Array(2).fill(phase === "fallback-green" ? "PASS" : "FAIL"), "PASS");
  assert.deepEqual(marks, expected);
  const fails = expected.filter((mark) => mark === "FAIL").length;
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${expected.length-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(temp, { recursive: true, force: true });
}
