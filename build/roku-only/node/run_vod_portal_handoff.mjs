import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green"].includes(phase));
const player = readFileSync(join(source, "components/VideoPlayer/VideoPlayer.brs"), "utf8");
const symbols = ["OnVodSlbResp", "OnVodLicResp", "OnVodStreamError", "TryStartVod", "VodVariantScore"];
const routines = [];
for (const name of [...symbols, "DetachVodPortalTask", "FailVodPortalSelection"]) {
  const code = player.match(new RegExp(`^(sub|function) ${name}\\([^\\n]*\\n[\\s\\S]*?^end \\1\\r?$`, "mi"))?.[0];
  if (symbols.includes(name)) assert.ok(code, name);
  if (code) routines.push(code);
}
if (player.includes("Hardware_VariantSupported(")) {
  const hardware = readFileSync(join(source, "source/HardwareCapabilities.brs"), "utf8");
  const variantRule = hardware.match(/^function Hardware_VariantSupported\([^\r\n]*\)[\s\S]*?^end function\b/m);
  assert.ok(variantRule, "Hardware_VariantSupported");
  routines.push(variantRule[0]);
}
const watchdog = readFileSync(join(source, "components/VideoPlayer/vod/VodPlaybackWatchdog.brs"), "utf8");
const retire = watchdog.match(/^sub RetireVodWatchdog\([^\n]*\n[\s\S]*?^end sub/m)?.[0];
assert.ok(retire);
routines.push(retire);
const fixtures = ["../../../.agents/workspace/product-characterization/runs/coord-hevc-route-gate/doubles.brs",
  "VodPortalHandoffFixture.brs", "../../../tests/roku/check_value.brs"].map((file) =>
  readFileSync(new URL(file, import.meta.url), "utf8"));
fixtures[0] = fixtures[0].split("sub Main()")[0];
if (player.includes("VodQualityPreference()")) routines.push(readFileSync(join(source, "source/VodQualityPreference.brs"), "utf8"));
const dir = mkdtempSync(join(tmpdir(), "xpr-vod-portal-handoff-"));
try {
  const entry = join(dir, "Probe.brs");
  writeFileSync(entry, [...routines, ...fixtures].join("\n"));
  const run = spawnSync(resolve(brs), ["-r", dir, entry], { encoding: "utf8", timeout: 15000 });
  assert.ifError(run.error);
  assert.equal(run.status, 0, run.stderr);
  assert.equal(run.stderr, "");
  process.stdout.write(run.stdout);
  const rows = [...run.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((row) => row[1]);
  assert.deepEqual(rows, ["PASS", "PASS", ...Array(4).fill(phase === "red" ? "FAIL" : "PASS"), "PASS", "PASS",
    ...Array(2).fill(phase === "red" ? "FAIL" : "PASS")]);
  assert.match(run.stdout, phase === "red" ? /FAILURES= 6\s*$/ : /FAILURES= 0\s*$/);
} finally {
  rmSync(dir, { recursive: true, force: true });
}
