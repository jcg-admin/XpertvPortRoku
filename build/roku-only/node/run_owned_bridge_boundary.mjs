import {videoBridgeFactory} from "./roku_harness_source.mjs";
/** Verifica la composición Roku-only sobre fuentes ya preparadas. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs] = process.argv.slice(2);
assert.ok(source && brs, "Usage: node run_owned_bridge_boundary.mjs STAGED_SOURCE BRS");
const read = (name) => readFileSync(join(source, name), "utf8");
for (const name of ["BridgeTask", "OtaKitTask"]) {
  for (const folder of ["components/Tasks", "components/bridge", "components/VideoPlayer/bridge"]) {
    for (const ext of ["brs", "xml"]) assert.ok(!existsSync(join(source, folder, name + "." + ext)));
  }
}
const factorySource = videoBridgeFactory({source});
const factory = readFileSync(factorySource.path, "utf8");
assert.ok(read("components/VideoPlayer/VideoPlayer.xml").includes(`uri="pkg:/${factorySource.member}"`));
const player = read("components/VideoPlayer/VideoPlayer.brs");
const callbacks = ["TryStartVodViaBridge", "StopPcBridge"].map((name) => {
  const code = player.match(new RegExp(`^sub ${name}\\([^\\n]*\\n[\\s\\S]*?^end sub`, "m"))?.[0];
  assert.ok(code, name);
  return code;
});
const dir = mkdtempSync(join(tmpdir(), "xpr-owned-bridge-"));
try {
  const entry = join(dir, "OwnedBridgeBoundaryTests.brs");
  const companion = (path) => readFileSync(new URL(path, import.meta.url), "utf8");
  writeFileSync(entry, [factory, ...callbacks, companion("../../../tests/roku/OwnedBridgeBoundaryTests.brs"),
    companion("../../../tests/roku/check_value.brs")].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, entry], { encoding: "utf8", timeout: 15000 });
  assert.ifError(result.error);
  process.stdout.write(result.stdout);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((row) => row[1]), Array(6).fill("PASS"));
  assert.match(result.stdout, /^FAILURES=\s*0\s*$/m);
} finally {
  rmSync(dir, { recursive: true, force: true });
}
