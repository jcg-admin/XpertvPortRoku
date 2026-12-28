import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";

const [source, interpreter, phase] = process.argv.slice(2);
assert.ok(source && interpreter && ["red", "green", "size-red", "size-green"].includes(phase));
const product = readFileSync(source, "utf8");
const names = ["ProbeSupportsRange", "FetchByteRange", "ValidateCodecContentRange", "ParseCodecRangeInteger"];
const routines = names.flatMap(name => {
  const match = product.match(new RegExp("^function " + name + "\\([^\\n]*\\)[\\s\\S]*?^end function", "m"));
  return match ? [match[0]] : [];
});
assert.ok(routines.length >= 2);
const sourceUnderTest = routines.join("\n")
  .replaceAll('CreateObject("roMessagePort")', "{}")
  .replaceAll('CreateObject("roByteArray")', "FixtureBytes()")
  .replaceAll('CreateObject("roFileSystem")', "FixtureFilesystem()")
  .replaceAll("type(msg) <> \"roUrlEvent\"", "msg.synthetic <> true")
  .replaceAll(/wait\(([^,]+), port\)/g, "FixtureWait($1)")
  .replaceAll("DeleteFile(tmp)", "FixtureDelete(tmp)");
const d = mkdtempSync(join(tmpdir(), "xpr-codec-range-"));
try {
  const entry = join(d, "Test.brs");
  const flags = `function TestFileSize() as Boolean\nreturn ${phase.startsWith("size-")}\nend function`;
  writeFileSync(entry, [sourceUnderTest, flags, ...["CodecRangeValidationTests.brs", "check_value.brs"]
    .map(name => readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"))].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", d, entry], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(match => match[1]);
  const expected = ["PASS","PASS","PASS","FAIL","FAIL","FAIL","FAIL","FAIL","FAIL","FAIL","PASS","PASS","FAIL","FAIL"];
  assert.deepEqual(outcomes, phase === "red" ? expected : [
    ...Array(expected.length + 3).fill("PASS"),
    ...(phase.startsWith("size-") ? [phase === "size-red" ? "FAIL" : "PASS"] : []),
  ]);
} finally {
  rmSync(d, {recursive:true, force:true});
}
