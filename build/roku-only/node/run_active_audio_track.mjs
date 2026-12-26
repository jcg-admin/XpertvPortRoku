/** Ejecuta el selector productivo con reportes sintéticos del nodo Video. */
import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {dirname, join, resolve} from "node:path";

const [interpreter, file, phase] = process.argv.slice(2);
assert.ok(["red", "green"].includes(phase));
const code = readFileSync(file, "utf8");
const bodies = [code.match(/^function GetActiveAudioTrackId\(\)[\s\S]*?^end function/m)?.[0]];
assert.ok(bodies.every(Boolean));
if (code.includes("ResolveEffectiveNativeAudioTrack(")) {
  const source = join(dirname(resolve(file)), "../source/NativeAudioTracks.brs");
  bodies.push(readFileSync(source, "utf8"));
}
const root = mkdtempSync(join(tmpdir(), "xpr-active-audio-track-"));
try {
  writeFileSync(join(root, "manifest"), "title=Local settings model\nmajor_version=1\n");
  const script = join(root, "Test.brs");
  writeFileSync(script, [
    ...bodies,
    ...["ActiveAudioTrackTests.brs", "check_value.brs"].map((path) =>
      readFileSync(new URL("../../../tests/roku/" + path, import.meta.url), "utf8")),
  ].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", root, script], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((m) => m[1]);
  assert.deepEqual(outcomes, phase === "red" ? ["FAIL", "FAIL", "FAIL", "FAIL", "FAIL", "PASS", "PASS"] : Array(7).fill("PASS"));
} finally {
  rmSync(root, {recursive: true, force: true});
}
