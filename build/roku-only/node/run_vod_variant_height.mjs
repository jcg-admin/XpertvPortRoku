import assert from "node:assert/strict";
import { runDirectedBrs } from "./directed_brs.mjs";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const [source, interpreter, phase] = process.argv.slice(2);
assert.ok(source && interpreter && ["red", "green", "avc-red", "avc-green", "gilbert-green", "other-codec-red", "other-codec-green", "other-codec-order-red"].includes(phase));
const otherCodec = phase.startsWith("other-codec-");
const gilbert = phase === "gilbert-green" || otherCodec;
const avc = phase.startsWith("avc-") || gilbert;
const read = name => readFileSync(join(source, "source", name + ".brs"), "utf8");
const capabilities = read("HardwareCapabilities");
const routines = [...capabilities.matchAll(/^function Hardware_(CodecSupported|VariantSupported)\([^\n]*\)[\s\S]*?^end function/gm)];
const fixtures = ["VodVariantHeightTests.brs", "check_value.brs"].map(name =>
  readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"));
const temp = mkdtempSync(join(tmpdir(), "xpr-variant-height-"));
try {
  const program = join(temp, "Control.brs");
  writeFileSync(program, [...routines.map(row => row[0]), readFileSync(join(source, "components/VideoPlayer/vod/VodFallbackSelection.brs"), "utf8"), ...fixtures, `function CheckAvcHeight() as Boolean\nreturn ${avc}\nend function\nfunction CheckGilbertHeight() as Boolean\nreturn ${gilbert}\nend function\nfunction CheckOtherCodecHeight() as Boolean\nreturn ${otherCodec}\nend function\nfunction CheckNativeOrder() as Boolean\nreturn ${phase === "other-codec-green" || phase === "other-codec-order-red"}\nend function`].join("\n"));
  const run = runDirectedBrs(interpreter, ["-r", temp, program], {encoding:"utf8", timeout:15000});
  assert.ifError(run.error);
  assert.equal(run.status, 0, run.stderr);
  assert.equal(run.stderr, "");
  process.stdout.write(run.stdout);
  const results = [...run.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]);
  assert.deepEqual(results, [...Array(4).fill(phase === "red" ? "FAIL" : "PASS").map((mark,index) => phase === "other-codec-order-red" && index === 0 ? "FAIL" : mark), ...Array(6).fill("PASS"), ...(avc ? [phase === "avc-red" ? "FAIL" : "PASS", "PASS", "PASS"] : []), ...(phase === "other-codec-order-red" ? ["FAIL"] : phase === "other-codec-green" ? ["PASS"] : []), ...(gilbert ? Array(4).fill("PASS") : []), ...(otherCodec ? (phase === "other-codec-red" ? ["FAIL", "FAIL", "FAIL", "PASS", "PASS", "PASS", "FAIL"] : Array(7).fill("PASS")) : []), ...(phase === "other-codec-order-red" ? ["FAIL","FAIL","PASS","PASS","PASS","PASS","FAIL","FAIL","PASS"] : phase === "other-codec-green" ? Array(9).fill("PASS") : [])]);
} finally {
  rmSync(temp, {recursive:true, force:true});
}
