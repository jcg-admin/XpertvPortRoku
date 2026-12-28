/** Ejecuta la clasificación productiva con respuestas HLS sintéticas. */
import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "trace-green", "attributes-red", "attributes-green", "identifier-red", "identifier-green", "mixed-red", "mixed-green", "resolution-red", "resolution-green"].includes(phase));
const original = readFileSync(join(source, "components/HomeScreen/CodecProbeTask/CodecProbeTask.brs"), "utf8");
const probe = original.match(/^function ProbeHlsManifest\([^\n]*\)[\s\S]*?^end function/m)?.[0];
assert.ok(probe);
const filtered = probe.replace(/    req = NewHttpReq\(url, headers\)[\s\S]*?(?=    body =|    return ClassifyHlsMasterCodec)/, "    msg = {GetString:FixtureBody, body:m.body}\n");
assert.notEqual(filtered, probe);
const format = original.match(/^function ClassifyHlsMasterCodec\([^\n]*\)[\s\S]*?^end function/m)?.[0] ?? "";
const declaration = original.match(/^function ReadHlsDeclaredCodecs\([^\n]*\)[\s\S]*?^end function/m)?.[0] ?? "";
const tests = readFileSync(new URL("../../../tests/roku/HlsMasterCodecTests.brs", import.meta.url), "utf8");
const work = mkdtempSync(join(tmpdir(), "xpr-hls-master-codec-"));
try {
  const program = join(work, "probe.brs");
  const flag = `function TestManifestTrace() as Boolean\nreturn ${phase === "trace-green"}\nend function
function TestManifestAttributes() as Boolean
return ${phase.startsWith("attributes-")}
end function
function TestAvcIdentifiers() as Boolean
return ${phase.startsWith("identifier-")}
end function
function TestMixedPlaylists() as Boolean
return ${phase.startsWith("mixed-")}
end function
function TestDeclaredResolution() as Boolean
return ${phase.startsWith("resolution-")}
end function`;
  writeFileSync(program, [filtered, format, declaration, tests, flag].join("\n"));
  const run = spawnSync(resolve(brs), ["-r", work, program], {encoding:"utf8", timeout:15000});
  assert.ifError(run.error);
  assert.equal(run.status, 0, run.stderr);
  assert.equal(run.stderr, "");
  process.stdout.write(run.stdout);
  const outcomes = [...run.stdout.matchAll(/^(PASS|FAIL) /gm)].map(m => m[1]);
  assert.deepEqual(outcomes, phase === "red" ? ["PASS","PASS",...Array(7).fill("FAIL")] : [...Array(phase === "trace-green" ? 13 : 9).fill("PASS"), ...(phase.startsWith("attributes-") ? [phase === "attributes-red" ? "FAIL" : "PASS", phase === "attributes-red" ? "FAIL" : "PASS", "PASS"] : []), ...(phase.startsWith("identifier-") ? [...Array(3).fill(phase === "identifier-red" ? "FAIL" : "PASS"), "PASS", "PASS"] : []), ...(phase.startsWith("mixed-") ? [...Array(3).fill(phase === "mixed-red" ? "FAIL" : "PASS"), "PASS"] : []), ...(phase.startsWith("resolution-") ? [...Array(3).fill(phase === "resolution-red" ? "FAIL" : "PASS"), "PASS", "PASS"] : [])]);
  if (phase === "trace-green") {
    const observed = run.stdout.split(/\r?\n/).filter(line => line.startsWith("XPR_VOD_TRACE "))
      .map(line => JSON.parse(line.slice("XPR_VOD_TRACE ".length)));
    assert.deepEqual(observed, ["present", "absent"].map(map =>
      ({stage: "probe", sample: "hls", protocol: "hls", map})));
    assert.ok(!run.stdout.includes("fixture-private"));
  }
} finally {
  rmSync(work, {recursive:true, force:true});
}
