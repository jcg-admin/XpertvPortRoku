import {rokuHarnessLibraryPath} from "./roku_harness_source.mjs";
/** Verifica el lanzamiento del arnés sin depender de permisos POSIX. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const runner = fileURLToPath(new URL("run_direct_vod_retry.mjs", import.meta.url));
const source = rokuHarnessLibraryPath(new URL("../../../", import.meta.url));

test("launches the JavaScript CLI from a path with spaces and Unicode", () => {
  const lab = mkdtempSync(join(tmpdir(), "xpr vídeo prueba "));
  try {
    const cli = join(lab, "intérprete local.mjs");
    writeFileSync(cli, `
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
const [flag, root, source] = process.argv.slice(2);
assert.equal(flag, "-r");
assert.equal(source, join(root, "probe.brs"));
assert.match(readFileSync(source, "utf8"), /sub OnVideoState\\(/i);
for (let i = 0; i < 10; i++) console.log("PASS {}");
console.log("FAILURES= 0");
`, {mode: 0o644});
    const result = spawnSync(process.execPath, [runner, source, cli], {
      encoding: "utf8", timeout: 20000,
    });
    assert.ifError(result.error);
    assert.equal(result.status, 0, result.stderr);
    assert.match(result.stdout, /SUMMARY 10 PASS 0 FAIL/);
  } finally {
    rmSync(lab, {recursive: true, force: true});
  }
});
