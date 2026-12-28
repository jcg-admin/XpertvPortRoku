/** Verifica el relevo de la sonda de detalle con nodos sintéticos, sin red. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [brs, path, phase = "green"] = process.argv.slice(2);
assert.ok(["green", "trace-red", "trace-green"].includes(phase));
assert.ok(brs && path, "Usage: run_detail_probe_skip.mjs <brs> <HomeScreen.brs>");
const source = readFileSync(path, "utf8");
const names = ["ProbeDetailItemCodec", "OnDetailCodecProbeResult"];
if (source.includes("sub RetireVodDetailProbe(")) names.push("RetireVodDetailProbe");
const routines = names.map(name => {
  const match = source.match(new RegExp(
    "^sub " + name + "\\([^\\r\\n]*\\)[\\s\\S]*?^end sub", "m"));
  assert.ok(match, name);
  return match[0].replace('CreateObject("roSGNode", "CodecProbeTask")', "FakeDetailTask()");
});
const fixtures = ["DetailProbeSkipFixture.brs", "check_value.brs"].map(name =>
  readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"));
const work = mkdtempSync(join(tmpdir(), "xpr-detail-probe-skip-"));
try {
  const program = join(work, "Probe.brs");
  const flags = `function TestDetailTrace() as Boolean\nreturn ${phase.startsWith("trace-")}\nend function`;
  writeFileSync(program, [...routines, ...fixtures, flags].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", work, program],
    {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]),
    phase === "trace-red" ? ["PASS", "PASS", "FAIL"]
      : phase === "trace-green" ? ["PASS", "PASS", "PASS"] : ["PASS", "PASS"]);
  assert.match(result.stdout, new RegExp("^FAILURES= " + (phase === "trace-red" ? 1 : 0) + "\\s*$", "m"));
} finally {
  rmSync(work, {recursive: true, force: true});
}
