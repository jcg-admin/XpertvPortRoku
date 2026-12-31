import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(["red", "green"].includes(phase));
assert.ok(source && brs, "Usage: node run_hardware_support_text.mjs SOURCE BRS");

function routine(contents, name) {
  const [match, ...others] = contents.matchAll(
    new RegExp(`^function ${name}\\([^\\n]*\\n[\\s\\S]*?^end function\\r?$`, "gm"),
  );
  assert.ok(match && others.length === 0, name);
  return match[0];
}

const hardware = readFileSync(join(source, "source/HardwareCapabilities.brs"), "utf8");
const utilities = readFileSync(join(source, "source/ChannelUtilities.brs"), "utf8");
const detail = routine(hardware, "Hardware_DetailText");
const [formatName] = [...detail.matchAll(/(\w+)\(info\.avc720\)/g)].map((match) => match[1]);
assert.ok(formatName, "Missing support text formatter");
const fixture = readFileSync(new URL("hardware_support_text_fixture.brs", import.meta.url), "utf8");
const checks = readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8");
const stage = mkdtempSync(join(tmpdir(), "xpr-hardware-support-"));
try {
  writeFileSync(join(stage, "manifest"), "title=Hardware Support Text\nmajor_version=1\n");
  const program = join(stage, "hardware_support.brs");
  writeFileSync(program, [detail, routine(hardware, formatName), routine(utilities, "SafeStr"), fixture, checks].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", stage, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]), phase === "red" ? ["FAIL", "FAIL", "PASS", "PASS", "FAIL", "FAIL", "FAIL"] : Array(7).fill("PASS"));
  assert.match(result.stdout, phase === "red" ? /FAILURES= 5\s*$/ : /FAILURES= 0\s*$/);
  console.log(phase === "red" ? "SUMMARY 2 PASS 5 FAIL" : "SUMMARY 7 PASS 0 FAIL");
} finally {
  rmSync(stage, {recursive: true, force: true});
}
