import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

function routine(data, symbol) {
  const pattern = new RegExp(`^(sub|function) ${symbol}\\([^\\n]*\\n[\\s\\S]*?^end \\1\\r?$`, "gmi");
  const matches = [...data.matchAll(pattern)];
  assert.equal(matches.length, 1, symbol);
  return matches[0][0];
}

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "red-preinstall", "green", "terminal-red", "terminal-green", "renderer-state-red", "renderer-state-green"].includes(phase),
  "Usage: node run_transport_guard.mjs SOURCE BRS red|green");
const read = (...names) => {
  const available = names.map((name) => join(source, name)).filter(existsSync);
  assert.equal(available.length, 1, "Missing or ambiguous source: " + names.join(", "));
  return readFileSync(available[0], "utf8");
};
const transport = read("components/VideoPlayer/PlaybackTransportControls.brs");
const guard = transport.includes("function PlaybackTransportAdmitted(") ? [routine(transport, "PlaybackTransportAdmitted"), ...(transport.includes("function TogglePlaybackPause(") ? [routine(transport, "TogglePlaybackPause")] : [])] : [];
const preference = transport.includes("SeekIntervalPreference()")
  ? [read("source/SeekIntervalPreference.brs").replaceAll('CreateObject("roRegistrySection", "xuper_prefs")', "invalid")] : [];
const parts = [routine(transport, "OnTransport"), ...guard, ...preference,
  `function CheckTerminalSeek() as Boolean\nreturn ${phase.startsWith("terminal-") || phase.startsWith("renderer-state-")}\nend function`,
  `function CheckRendererState() as Boolean\nreturn ${phase.startsWith("renderer-state-")}\nend function`,
  readFileSync(new URL("TransportGuardFixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8")];
const dir = mkdtempSync(join(tmpdir(), "xpr-transport-guard-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const expected = [...Array(2).fill(phase === "red" ? "FAIL" : "PASS"), "PASS", "PASS",
    ...Array(2).fill(phase === "red" || phase === "red-preinstall" ? "FAIL" : "PASS"), "PASS", "PASS", "PASS"];
  if (phase.startsWith("terminal-") || phase.startsWith("renderer-state-")) expected.push(...Array(3).fill(phase === "terminal-red" ? "FAIL" : "PASS"), "PASS");
  if (phase.startsWith("renderer-state-")) expected.push(...Array(8).fill(phase === "renderer-state-red" ? "FAIL" : "PASS"), ...Array(6).fill("PASS"));
  const fails = expected.filter((outcome) => outcome === "FAIL").length;
  assert.deepEqual(outcomes, expected);
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${expected.length-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
