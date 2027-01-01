/** Comprueba la señal visible de carga de detalles sin ejecutar SceneGraph. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";

const [brs, path] = process.argv.slice(2);
assert.ok(brs && path, "Usage: run_vod_detail_loading.mjs <brs> <HomeScreen.brs>");
const source = readFileSync(path, "utf8");
const render = source.match(/^sub RenderVodDetail\(\)[\s\S]*?^end sub/m);
assert.ok(render);
const spinnerSource = readFileSync(join(dirname(path), "../LoadingIndicator/LoadingIndicator.brs"), "utf8");
const center = spinnerSource.match(/^sub OnSpinnerSizeChanged\(\)[\s\S]*?^end sub/m);
assert.ok(center);
const work = mkdtempSync(join(tmpdir(), "xpr-detail-loading-"));
try {
  const program = join(work, "Probe.brs");
  const fixtures = ["VodDetailLoadingFixture.brs", "check_value.brs"].map(name =>
    readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"));
  function execute(renderSource, centerSource, expectedFailures) {
    writeFileSync(program, [renderSource, centerSource, ...fixtures].join("\n"));
    const result = spawnSync(resolve(brs), ["-r", work, program], {encoding:"utf8", timeout:15000});
    assert.ifError(result.error);
    assert.equal(result.status, 0, result.stderr);
    assert.equal(result.stderr, "");
    const rows = [...result.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)]
      .map(row => ({status:row[1], ...JSON.parse(row[2])}));
    assert.equal(rows.length, 19, result.stdout);
    assert.deepEqual(rows.filter(row => row.status==="FAIL").map(row=>row.label),
      expectedFailures, result.stdout);
    assert.match(result.stdout, new RegExp("^FAILURES= "+expectedFailures.length+"\\s*$","m"));
    return result.stdout;
  }
  process.stdout.write(execute(render[0], center[0], []));
  // Controles negativos del mismo renderizador y geometría de producción.
  // No se toca el archivo fuente; cada mutación altera una sola expresión.
  const labels = prefixes => ["movie", "series"]
    .flatMap(mode => prefixes.map(prefix => prefix+": "+mode));
  const shifted = render[0].replace("indicator.translation = [160, 710]",
    "indicator.translation = [184, 710]");
  assert.notEqual(shifted, render[0]);
  execute(shifted, center[0], labels(["Centered loading band",
    "Actual BusySpinner layout centers the 48-pixel artwork"]));
  console.log("PASS Oracle rejects a horizontally displaced band");
  const overlapping = render[0].replace("loading.translation = [160, 762]",
    "loading.translation = [160, 742]");
  assert.notEqual(overlapping, render[0]);
  execute(overlapping, center[0], labels(["Centered loading text below band",
    "Loading band and label do not overlap or enter movie actions"]));
  console.log("PASS Oracle rejects overlap between band and label");
  const brokenCenter = center[0].replace("(width - size) / 2", "0");
  assert.notEqual(brokenCenter, center[0]);
  execute(render[0], brokenCenter, labels([
    "Actual BusySpinner layout centers the 48-pixel artwork"]));
  console.log("PASS Oracle rejects failed internal spinner centering");
} finally {
  rmSync(work, {recursive:true, force:true});
}
