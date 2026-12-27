import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "terminal-red", "terminal", "finished-red", "finished"].includes(phase));
const read = (file) => readFileSync(join(source, "components", file), "utf8");
const fixtures = ["VodTimeoutResourcesFixture.brs", "../../../tests/roku/check_value.brs"];
const finished = phase.startsWith("finished");
const terminal = phase.startsWith("terminal") || finished;
const player = read("VideoPlayer.brs");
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
      `function TestNaturalFinish() as Boolean\nreturn ${finished}\nend function`] : []),
  ].join("\n"));
  const run = spawnSync(resolve(brs), ["-r", dir, entry], { encoding: "utf8", timeout: 15000 });
  assert.ifError(run.error);
  assert.equal(run.status, 0, run.stderr);
  assert.equal(run.stderr, "");
  process.stdout.write(run.stdout);
  const rows = [...run.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((row) => row[1]);
  assert.deepEqual(rows, terminal ? ["PASS", ...Array(3).fill(phase.endsWith("-red") ? "FAIL" : "PASS"), "PASS"] : [
    "PASS", "PASS", "PASS", ...(phase === "red" ? Array(4).fill("FAIL") : Array(4).fill("PASS")), "PASS",
  ]);
  assert.match(run.stdout, phase === "red" ? /FAILURES= 4\s*$/ : phase.endsWith("-red") ? /FAILURES= 3\s*$/ : /FAILURES= 0\s*$/);
} finally {
  rmSync(dir, { recursive: true, force: true });
}
