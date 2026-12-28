import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green"].includes(phase));
const read = (file) => readFileSync(join(source, "components", file), "utf8");
const player = read("VideoPlayer/VideoPlayer.brs");
const callbacks = ["OnBridgeSessionResult", "StopPcBridge"].map((name) => {
  const code = player.match(new RegExp(`^sub ${name}\\([^\\n]*\\n[\\s\\S]*?^end sub\\r?$`, "m"))?.[0];
  assert.ok(code, name);
  return code;
});
const fixtures = ["VodBridgeTimeoutFixture.brs", "../../../tests/roku/check_value.brs"];
const dir = mkdtempSync(join(tmpdir(), "xpr-vod-bridge-timeout-"));
try {
  const entry = join(dir, "Probe.brs");
  writeFileSync(entry, [
    read("VodPlaybackWatchdog.brs"), ...callbacks,
    ...fixtures.map((file) => readFileSync(new URL(file, import.meta.url), "utf8")),
  ].join("\n"));
  const run = spawnSync(resolve(brs), ["-r", dir, entry], { encoding: "utf8", timeout: 15000 });
  assert.ifError(run.error);
  assert.equal(run.status, 0, run.stderr);
  assert.equal(run.stderr, "");
  process.stdout.write(run.stdout);
  const rows = [...run.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((row) => row[1]);
  assert.deepEqual(rows, [
    "PASS", ...Array(3).fill(phase === "red" ? "FAIL" : "PASS"), "PASS", "PASS", "PASS", "PASS",
  ]);
  assert.match(run.stdout, phase === "red" ? /FAILURES= 3\s*$/ : /FAILURES= 0\s*$/);
} finally {
  rmSync(dir, { recursive: true, force: true });
}
