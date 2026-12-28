import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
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
assert.ok(source && brs && ["red", "green"].includes(phase),
  "Usage: node run_active_watch.mjs SOURCE BRS red|green");
const read = (...names) => {
  const available = names.map((name) => join(source, name)).filter(existsSync);
  assert.equal(available.length, 1, "Missing or ambiguous source: " + names.join(", "));
  return readFileSync(available[0], "utf8");
};
const recovery = read("components/HomeScreen/LivePlaybackRecovery.brs");
const parts = [routine(recovery, "RecoveryWatch"), routine(recovery, "OnRecoveryWatch"),
  readFileSync(new URL("active_watch_fixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8")];
const dir = mkdtempSync(join(tmpdir(), "xpr-active-watch-"));
try {
  mkdirSync(join(dir, "components"));
  const program = join(dir, "components", "probe.brs");
  writeFileSync(join(dir, "manifest"), "title=Timer controls\nmajor_version=1\n");
  writeFileSync(join(dir, "components", "WatchFixture.xml"), '<component name="WatchFixture" extends="Group"><script type="text/brightscript" uri="pkg:/components/probe.brs" /></component>');
  const host = join(dir, "host.brs");
  writeFileSync(host, 'sub Main()\nCreateObject("roSGNode", "WatchFixture")\nend sub\n');
  writeFileSync(program, parts.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, host], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const fails = phase === "red" ? 4 : 0;
  assert.deepEqual(outcomes, phase === "red" ? ["FAIL","FAIL","FAIL","PASS","PASS","PASS","PASS","FAIL"] : Array(8).fill("PASS"));
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${8-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
