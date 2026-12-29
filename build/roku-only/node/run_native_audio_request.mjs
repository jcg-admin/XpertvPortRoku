/** Ejecuta la selección manual real sin decodificador ni dispositivo. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, interpreter, phase] = process.argv.slice(2);
assert.ok(source && interpreter && ["red", "green"].includes(phase));
const code = readFileSync(join(source, "components/VideoPlayer/VideoPlayer.brs"), "utf8");
const method = code.match(/^sub ApplyAudioChoice\([^\n]*\n[\s\S]*?^end sub/m)?.[0];
assert.ok(method);
const read = (name) => readFileSync(new URL(name, import.meta.url), "utf8");
const work = mkdtempSync(join(tmpdir(), "xpr-native-audio-request-"));
try {
  const entry = join(work, "Probe.brs");
  writeFileSync(entry, [method, read("NativeAudioRequestFixture.brs"),
    read("../../../tests/roku/check_value.brs")].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", work, entry],
    { encoding: "utf8", timeout: 15000 });
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const observed = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((row) => row[1]);
  assert.deepEqual(observed, phase === "red"
    ? ["FAIL", "FAIL", "PASS", "PASS", "PASS"] : Array(5).fill("PASS"));
} finally {
  rmSync(work, { recursive: true, force: true });
}
