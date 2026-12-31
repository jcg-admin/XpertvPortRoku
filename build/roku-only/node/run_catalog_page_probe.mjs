/** Verifica el diagnóstico acotado de página sin acceder al proveedor. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";

const [source, brs, mode = "green"] = process.argv.slice(2);
assert.ok(source && brs && mode === "green");
const code = [
  readFileSync(join(source, "source/VodCatalogPageProbe.brs"), "utf8"),
  ...["CatalogPageProbeFixture.brs", "check_value.brs"].map(name =>
    readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8")),
];
const work = mkdtempSync(join(tmpdir(), "xpr-catalog-probe-"));
try {
  const program = join(work, "Probe.brs");
  writeFileSync(program, code.join("\n"));
  const result = runDirectedBrs(brs, ["-r", work, program], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  assert.doesNotMatch(result.stdout, /PRIVATE_PROBE_SENTINEL/, "Diagnostic output must not copy arbitrary data");
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) /gm)].map(row => row[1]);
  assert.deepEqual(outcomes, Array(36).fill("PASS"));
  assert.match(result.stdout, /^FAILURES= 0\s*$/m);
} finally {
  rmSync(work, {recursive:true, force:true});
}
