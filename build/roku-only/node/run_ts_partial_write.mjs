import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs] = process.argv.slice(2);
assert.ok(source && brs, "Usage: node run_ts_partial_write.mjs SOURCE BRS");
const code = readFileSync(join(source, "components/VideoPlayer/audio/TsAudioProxy.brs"), "utf8");
const routines = ["SendBytesNonBlocking", "PendingProxyClient"].map((name) => {
  const matches = [...code.matchAll(
    new RegExp(`^function ${name}\\([^\\n]*\\n[\\s\\S]*?^end function\\r?$`, "gm"),
  )];
  assert.equal(matches.length, 1, name);
  return matches[0][0];
});
const stage = mkdtempSync(join(tmpdir(), "xpr-ts-partial-write-"));
try {
  const program = join(stage, "probe.brs");
  writeFileSync(join(stage, "manifest"), "title=TS partial write\nmajor_version=1\n");
  writeFileSync(program, [
    ...routines,
    readFileSync(new URL("../../../tests/roku/TsPartialWriteTests.brs", import.meta.url), "utf8"),
    readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"),
  ].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", stage, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  assert.equal([...result.stdout.matchAll(/^PASS \{/gm)].length, 9);
  assert.doesNotMatch(result.stdout, /^FAIL \{/m);
  assert.match(result.stdout, /^FAILURES= 0\s*$/m);
} finally {
  rmSync(stage, {recursive: true, force: true});
}
