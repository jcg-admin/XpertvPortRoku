import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "red-osd", "green", "proxy-red", "proxy-green"].includes(phase));
const player = readFileSync(join(source, "components/VideoPlayer.brs"), "utf8");
const routines = ["OnControlChanged", "RetireOsdTimer", "HideOSD", ...(phase !== "red" ? ["ClearAvFeedback"] : [])];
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
    ...Array(3).fill(phase === "green" || proxyCase ? "PASS" : "FAIL")];
  if (proxyCase) expected.push(...Array(2).fill(phase === "proxy-green" ? "PASS" : "FAIL"));
  assert.deepEqual(marks, expected);
  const fails = expected.filter((mark) => mark === "FAIL").length;
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${expected.length-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(temp, { recursive: true, force: true });
}
