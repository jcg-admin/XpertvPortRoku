import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "terminal-red", "terminal", "finished-red", "finished", "terminal-lock-red", "terminal-lock", "zero-red", "zero-green", "recovery-red", "recovery-green"].includes(phase));
const read = (file) => readFileSync(join(source, "components", file), "utf8");
const fixtures = ["VodTimeoutResourcesFixture.brs", "../../../tests/roku/check_value.brs"];
const finished = phase.startsWith("finished");
const terminalLock = phase.startsWith("terminal-lock");
const zeroStartup = phase.startsWith("zero-");
const watchRecovery = phase.startsWith("recovery-");
const terminal = watchRecovery || zeroStartup || phase.startsWith("terminal") || finished;
const player = read("VideoPlayer/VideoPlayer.brs");
const callback = player.match(/^sub OnVideoState\([^\n]*\n[\s\S]*?^end sub\r?$/m)?.[0];
if (terminal) assert.ok(callback);
const dir = mkdtempSync(join(tmpdir(), "xpr-vod-timeout-resources-"));
try {
  const entry = join(dir, "Probe.brs");
  writeFileSync(entry, [
    ...["VodPlaybackWatchdog.brs", "TsAudioPlayback.brs", "VodDurationProbe.brs"].map(read),
    ...fixtures.map((file, index) => {
      const data = readFileSync(new URL(file, import.meta.url), "utf8");
      return terminal && index === 0 ? data.split("sub Main()")[0] : data;
    }),
    ...(terminal ? [callback, readFileSync(new URL("VodTerminalResourcesFixture.brs", import.meta.url), "utf8"),
      `function TestNaturalFinish() as Boolean\nreturn ${finished}\nend function`,
      `function TestWatchRecovery() as Boolean\nreturn ${watchRecovery}\nend function`,
      `function TestZeroStartup() as Boolean\nreturn ${zeroStartup}\nend function`,
      `function TestTerminalLock() as Boolean\nreturn ${terminalLock}\nend function`] : []),
  ].join("\n"));
  const run = spawnSync(resolve(brs), ["-r", dir, entry], { encoding: "utf8", timeout: 15000 });
  assert.ifError(run.error);
  assert.equal(run.status, 0, run.stderr);
  assert.equal(run.stderr, "");
  process.stdout.write(run.stdout);
  const rows = [...run.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((row) => row[1]);
  const failures = watchRecovery ? (phase === "recovery-red" ? 3 : 0) : zeroStartup ? (phase === "zero-red" ? 2 : 0) : terminalLock ? (phase.endsWith("-red") ? 3 : 0) :
    phase === "red" ? 4 : phase.endsWith("-red") ? 3 : 0;
  const expected = watchRecovery ? (failures ? ["FAIL", "FAIL", "PASS", "PASS", "FAIL", "PASS"] : Array(6).fill("PASS")) : zeroStartup ? [...Array(2).fill(failures ? "FAIL" : "PASS"), "PASS"] : terminalLock ? [...Array(5).fill("PASS"),
    ...Array(3).fill(failures > 0 ? "FAIL" : "PASS"), "PASS"] :
    terminal ? ["PASS", ...Array(3).fill(failures ? "FAIL" : "PASS"), "PASS"] :
      ["PASS", "PASS", "PASS", ...Array(4).fill(failures ? "FAIL" : "PASS"), "PASS"];
  assert.deepEqual(rows, expected);
  assert.match(run.stdout, new RegExp(`FAILURES= ${failures}\\s*$`));
} finally {
  rmSync(dir, { recursive: true, force: true });
}
