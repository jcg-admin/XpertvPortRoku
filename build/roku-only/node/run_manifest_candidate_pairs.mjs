import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green"].includes(phase));
const product = readFileSync(source, "utf8");
let routine = product.match(/^function BuildManifestProxyCandidates\([^\n]+\n[\s\S]+?^end function/m)?.[0];
if (!routine) {
  const old = product.match(/^    m.candUrls = \[srcUrl\][\s\S]+?(?=^    m.candIdx)/m)?.[0];
  assert.ok(old);
  routine = 'function BuildManifestProxyCandidates(srcUrl, headers, urls, contexts)\n' +
    '    m.top = {fallbackUrls:urls, fallbackHeaders:contexts}\n' + old +
    '    return {urls:m.candUrls, headers:m.candHeaders}\nend function';
}
const d = mkdtempSync(join(tmpdir(), "xpr-manifest-candidate-pairs-"));
try {
  const entry = join(d, "Probe.brs");
  writeFileSync(entry, [routine, ...["ManifestCandidatePairTests.brs", "check_value.brs"].map(
    name => readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"))].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", d, entry], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]);
  assert.deepEqual(outcomes, phase === "red" ? ["FAIL","FAIL","PASS","PASS","PASS"] : Array(5).fill("PASS"));
} finally {
  rmSync(d, {recursive:true, force:true});
}
