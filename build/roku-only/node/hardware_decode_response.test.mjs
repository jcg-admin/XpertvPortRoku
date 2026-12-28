import {rokuHarnessLibraryPath} from "./roku_harness_source.mjs";
/** Comprueba el arranque portable del ejecutor de capacidad de Video. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const runner = fileURLToPath(new URL("run_hardware_decode_response.mjs", import.meta.url));
const source = rokuHarnessLibraryPath(new URL("../../../", import.meta.url));

test("launches an interpreter JavaScript entry without a shell or executable bit", () => {
  const lab = mkdtempSync(join(tmpdir(), "xpr hardware launch "));
  try {
    const cli = join(lab, "fixture cli.mjs");
    writeFileSync(cli, `
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
const [flag, root, program] = process.argv.slice(2);
assert.equal(flag, "-r");
assert.equal(program, join(root, "Probe.brs"));
assert.match(readFileSync(program, "utf8"), /function Hardware_Decode\\(/i);
for (let i = 0; i < 10; i++) console.log("PASS {}");
`, {mode: 0o644});
    const run = spawnSync(process.execPath, [runner, source, cli], {
      encoding: "utf8", timeout: 20000,
    });
    assert.ifError(run.error);
    assert.equal(run.status, 0, run.stderr);
    assert.equal(run.stderr, "");
  } finally {
    rmSync(lab, {recursive: true, force: true});
  }
});
