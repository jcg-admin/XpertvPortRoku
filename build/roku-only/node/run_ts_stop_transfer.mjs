import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green"].includes(phase),
  "Usage: node run_ts_stop_transfer.mjs SOURCE BRS red|green");
const code = readFileSync(join(source, "components/VideoPlayer/audio/TsAudioProxy.brs"), "utf8");
function routine(name) {
  const matches = [...code.matchAll(
    new RegExp(`^function ${name}\\([^\\n]*\\n[\\s\\S]*?^end function\\r?$`, "gm"),
  )];
  assert.equal(matches.length, 1, name);
  return matches[0][0];
}

const buffer = 'workBuf = CreateObject("roByteArray")';
const stream = routine("StreamAndPatch");
assert.equal(stream.split(buffer).length, 2);
const stage = mkdtempSync(join(tmpdir(), "xpr-ts-stop-transfer-"));
try {
  const program = join(stage, "probe.brs");
  writeFileSync(join(stage, "manifest"), "title=TS stop transfer\nmajor_version=1\n");
  writeFileSync(program, [
    routine("ValidProxyRequest"), routine("PendingProxyClient"),
    stream.replace(buffer, "workBuf = []"), routine("SendBytesNonBlocking"),
    readFileSync(new URL("TsStopTransferFixture.brs", import.meta.url), "utf8"),
    readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"),
  ].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", stage, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const red = ["FAIL", "PASS", "FAIL", "PASS", "PASS"];
  assert.deepEqual(outcomes, phase === "red" ? red : Array(5).fill("PASS"));
  const failures = phase === "red" ? 2 : 0;
  assert.match(result.stdout, new RegExp(`FAILURES= ${failures}\\s*$`));
  console.log(`SUMMARY ${phase} ${5-failures} PASS ${failures} FAIL`);
} finally {
  rmSync(stage, {recursive: true, force: true});
}
