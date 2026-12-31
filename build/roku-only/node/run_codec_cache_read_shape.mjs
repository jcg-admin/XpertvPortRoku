import {rokuHarnessURL} from "./roku_harness_source.mjs";
/** Ejecuta la carga real con semilla y registro sintéticos. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
const [interpreter, phase] = process.argv.slice(2);
assert.ok(["red", "green"].includes(phase));
const root = new URL("../../../", import.meta.url);
const read = (path) => readFileSync(rokuHarnessURL(path, root), "utf8");
const source = read("roku:/source/HardwareCapabilities.brs");
const blocks = ["CodecCache_Load", "CodecCache_CodeToLabel", "Hardware_CodecLabel"].map((name) => {
  const found = source.match(new RegExp("^function " + name + "\\([^\\n]*\\n[\\s\\S]*?^end function", "m"))?.[0];
  assert.ok(found, name);
  return found.replace('ReadAsciiFile(', 'FixtureSeed(')
    .replace('CreateObject("roRegistrySection", "xuper_vod_codecs")', "FixtureRegistry()");
});
const util = read("roku:/source/ChannelUtilities.brs");
const uri = util.match(/^function PackagedResourceUri\([^\n]*\n[\s\S]*?^end function/m)?.[0];
const lab = mkdtempSync(join(tmpdir(), "xpr-codec-cache-read-shape-"));
try {
  writeFileSync(join(lab, "manifest"), "title=Codec cache read shape\nmajor_version=1\n");
  const script = join(lab, "Probe.brs");
  writeFileSync(script, [...blocks, ...(uri ? [uri] : []), `function CheckScopedRead() as Boolean\nreturn ${phase === "green"}\nend function`, read("tests/roku/CodecCacheReadShapeTests.brs"), read("tests/roku/check_value.brs")].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", lab, script], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  console.log(result.stdout.trim());
  const rows = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((m) => m[1]);
  if (phase === "red") {
    assert.deepEqual(rows, ["PASS", "PASS"]);
    assert.match(result.stderr, /index|array/i);
    assert.doesNotMatch(result.stdout, /^FAILURES=/m);
    console.log(result.stderr.trim().replaceAll(script, "Probe.brs"));
  } else {
    assert.equal(result.status, 0, result.stderr);
    assert.equal(result.stderr, "");
    assert.deepEqual(rows, Array(7).fill("PASS"));
    assert.match(result.stdout, /^FAILURES=\s*0\s*$/m);
  }
} finally {
  rmSync(lab, {recursive:true, force:true});
}
