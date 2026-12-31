import {restrictionShape} from "./vod_restriction_fixture.mjs";
import {rokuHarnessURL} from "./roku_harness_source.mjs";
/** Discrimina un indicio histórico de una advertencia antes de reproducir. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
const [interpreter, phase = "green"] = process.argv.slice(2);
assert.ok(["red", "green"].includes(phase));
const root = new URL("../../../", import.meta.url);
const from = (p) => readFileSync(rokuHarnessURL(p, root), "utf8");
const home = from("roku:/components/HomeScreen/HomeScreen.brs");
const hardware = from("roku:/source/HardwareCapabilities.brs");
const names = ["VodContentVersion", "VodCodecKey", "VodCodecScopePrefix", "EnsureVodCodecCache", "VodCodecForItem", "PlayVodDetail",
  "StartVodDetailPlayback", "OnVodDetailWarning", "RetireVodDetailWarning", "OpenItem", "IsVodSection"];
if (home.includes("function VodCodecForPreflight(")) names.push("VodCodecForPreflight");
function extract(source, name) {
  const routine = source.match(new RegExp("^(function|sub) " + name + "\\([^\\n]*\\n[\\s\\S]*?^end \\1", "m"))?.[0];
  assert.ok(routine, name);
  return routine.replace('CreateObject("roSGNode", "StandardMessageDialog")', "FakeDialog()");
}
if (home.includes("function OfferVodResumeChoice(")) names.push("OfferVodResumeChoice");
if (home.includes("function IsHomeShelf(")) names.push("IsHomeShelf");
const bodies = [restrictionShape(from("roku:/source/ProtocolAndParentalControls.brs"),home),"function CurrentWatchScope() as Dynamic\nreturn \"v1:\" + String(64,\"a\")\nend function", "function CodecCache_Load(scoped = false as Boolean) as Object\nreturn {}\nend function", extract(from("roku:/source/WatchPersistence/WatchPersistenceContext.brs"), "IsWatchScope"), readFileSync(new URL("codec_scope_fixture.brs",import.meta.url),"utf8"), "function ReadVodWatchPosition(contentId as Dynamic, seriesId as Dynamic) as Dynamic\nreturn invalid\nend function", ...names.map((name) => extract(home, name)),
  ...["Hardware_CodecLabel", "Hardware_CodecFromMetadata", "Hardware_CodecSupported"].map((name) => extract(hardware, name))];
const dir = mkdtempSync(join(tmpdir(), "xpr-vod-hint-"));
try {
  writeFileSync(join(dir, "manifest"), "title=Local VOD preflight\nmajor_version=1\n");
  const entry = join(dir, "Probe.brs");
  writeFileSync(entry, [...bodies, from("tests/roku/VodHintPreflightTests.brs"), from("tests/roku/check_value.brs")].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", dir, entry], { encoding: "utf8", timeout: 15000 });
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  const rows = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((r) => r[1]);
  assert.deepEqual(rows, phase === "red"
    ? ["PASS", "FAIL", "FAIL", "PASS", "PASS", "PASS", "PASS", "PASS", "FAIL", "PASS"]
    : Array(10).fill("PASS"));
} finally {
  rmSync(dir, { recursive: true, force: true });
}
