import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green"].includes(phase));
const product = readFileSync(source, "utf8");
const routines = ["ServeOne", "SendManifest"].map(name => {
  const match = product.match(new RegExp("^(sub|function) " + name + "\\([^\\n]+\\n[\\s\\S]+?^end \\1", "m"));
  assert.ok(match, name);
  return match[0].replace('CreateObject("roByteArray")', "FixtureByteBuffer()");
});
const d = mkdtempSync(join(tmpdir(), "xpr-manifest-write-"));
try {
  const path = join(d, "Probe.brs");
  writeFileSync(path, [...routines, ...["ManifestWriteCompletionTests.brs", "check_value.brs"].map(
    file => readFileSync(new URL("../../../tests/roku/" + file, import.meta.url), "utf8"))].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", d, path], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const rows = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]);
  assert.deepEqual(rows, phase === "red" ? ["FAIL","PASS","PASS","PASS"] : Array(4).fill("PASS"));
} finally {
  rmSync(d, {recursive:true, force:true});
}
