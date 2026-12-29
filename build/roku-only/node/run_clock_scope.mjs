/** Verifica que ambas vistas enlazan el reloj en su propio ámbito. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { cpSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, bsc] = process.argv.slice(2);
assert.ok(source && bsc, "Usage: node run_clock_scope.mjs SOURCE BSC");
const workspace = mkdtempSync(join(tmpdir(), "xpr-clock-scope-"));
const stage = join(workspace, "source");
const configFile = join(workspace, "bsconfig.json");
const pkgClock = "pkg:/source/ClockDisplay.brs";
const invoke = (args) => {
  const result = spawnSync(resolve(bsc), args, {cwd: workspace, encoding: "utf8", timeout: 30000});
  assert.ifError(result.error);
  assert.equal(result.signal, null);
  return result;
};

try {
  const version = invoke(["--version"]);
  assert.equal(version.status, 0, version.stderr);
  assert.equal(version.stdout.trim(), "0.73.9");
  cpSync(resolve(source), stage, {recursive: true});
  writeFileSync(configFile, JSON.stringify({
    rootDir: stage, plugins: [], createPackage: false, copyToStaging: false, deploy: false,
  }), {flag: "wx"});

  const compile = () => invoke(["--project", configFile]);
  const baseline = compile();
  assert.equal(baseline.status, 0, baseline.stdout + baseline.stderr);
  console.log("PASS complete clock composition");

  for (const consumer of ["HomeScreen", "VideoPlayer"]) {
    const xml = join(stage, "components", consumer === "VideoPlayer" ? "VideoPlayer/VideoPlayer.xml" : "HomeScreen/HomeScreen.xml");
    const original = readFileSync(xml, "utf8");
    const lines = original.split(/(?<=\n)/);
    const imports = lines.filter((line) => line.includes(pkgClock));
    assert.equal(imports.length, 1, consumer);
    try {
      writeFileSync(xml, lines.filter((line) => line !== imports[0]).join(""));
      const result = compile();
      const diagnostics = (result.stdout + result.stderr).replace(/\x1b\[[0-9;]*m/g, "");
      assert.notEqual(result.status, 0, diagnostics);
      assert.match(diagnostics, new RegExp(`${consumer}\\.brs[^\\n]*`, "i"));
      assert.match(diagnostics, /BS1140: Cannot find function 'FormatClock12h'/i);
      console.log("PASS missing clock import rejected for " + consumer);
    } finally {
      writeFileSync(xml, original);
    }
  }
} finally {
  rmSync(workspace, {recursive: true, force: true});
}
