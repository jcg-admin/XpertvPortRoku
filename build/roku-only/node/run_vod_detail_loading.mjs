/** Comprueba la señal visible de carga de detalles sin ejecutar SceneGraph. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [brs, path] = process.argv.slice(2);
assert.ok(brs && path, "Usage: run_vod_detail_loading.mjs <brs> <HomeScreen.brs>");
const source = readFileSync(path, "utf8");
const render = source.match(/^sub RenderVodDetail\(\)[\s\S]*?^end sub/m);
assert.ok(render);
const work = mkdtempSync(join(tmpdir(), "xpr-detail-loading-"));
try {
  const program = join(work, "Probe.brs");
  const fixtures = ["VodDetailLoadingFixture.brs", "check_value.brs"].map(name =>
    readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"));
  writeFileSync(program, [render[0], ...fixtures].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", work, program], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]),
    ["PASS", "PASS", "PASS", "PASS"]);
  assert.match(result.stdout, /^FAILURES= 0\s*$/m);
} finally {
  rmSync(work, {recursive:true, force:true});
}
