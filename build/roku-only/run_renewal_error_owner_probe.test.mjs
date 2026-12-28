import {rokuHarnessURL} from "./node/roku_harness_source.mjs";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const brs = process.env.XPR_BRS_ENTRY;

test("renewal probe runs a non-executable brs JavaScript entry",
  { skip: !brs && "Set XPR_BRS_ENTRY to the locked brs cli.js" }, () => {
    const runner = fileURLToPath(new URL("run_renewal_error_owner_probe.mjs", import.meta.url));
    const source = fileURLToPath(rokuHarnessURL("roku:/components/MainScene.brs", new URL("../../", import.meta.url)));
    const dir = mkdtempSync(join(tmpdir(), "xpr-renewal-cli-"));
    try {
      const entry = join(dir, "brs entry.cjs");
      writeFileSync(entry, `require(${JSON.stringify(resolve(brs))});\n`, { mode: 0o644 });
      const result = spawnSync(process.execPath, [runner, entry, source], {
        encoding: "utf8", timeout: 25000,
      });
      assert.ifError(result.error);
      assert.equal(result.status, 0, result.stderr);
      assert.equal(result.stderr, "");
      assert.equal([...result.stdout.matchAll(/^PASS /gm)].length, 8);
      assert.match(result.stdout, /FAILURES= 0\s*$/);
    } finally {
      rmSync(dir, { recursive: true, force: true });
    }
  });
