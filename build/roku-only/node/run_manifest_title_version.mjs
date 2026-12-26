/** Ejecuta la función productiva; el único doble es el objeto nativo. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [interpreter, source, phase] = process.argv.slice(2);
assert.ok(["red", "green"].includes(phase));
const possible = ["app_identity.brs", "AppTitleVersionLabel.brs"].map((path) =>
  join(source, "source", path)).filter(existsSync);
assert.equal(possible.length, 1, "Expected exactly one production label source");
const program = readFileSync(possible[0], "utf8");
const name = [...program.matchAll(/^function (AppVersionLabel|ReadAppTitleVersionLabel)\(/gm)];
assert.equal(name.length, 1, "Expected a single product label entry point");
const fixtures = new URL("../../../tests/roku/", import.meta.url);
const glue = readFileSync(new URL("ManifestTitleVersionTests.brs", fixtures), "utf8")
  .replaceAll("ReadProductLabel(", name[0][1] + "(");
const sandbox = mkdtempSync(join(tmpdir(), "xpr-title-version-"));
try {
  writeFileSync(join(sandbox, "manifest"), "title=Identity test\nmajor_version=1\n");
  const entry = join(sandbox, "RunTests.brs");
  writeFileSync(entry, [program, glue, readFileSync(new URL("check_value.brs", fixtures), "utf8")].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", sandbox, entry],
    {encoding: "utf8", timeout: 15000});
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  const statuses = [...result.stdout.matchAll(/^(PASS|FAIL) /gm)].map((m) => m[1]);
  assert.deepEqual(statuses, Array(4).fill(phase === "green" ? "PASS" : "FAIL"));
  const fail = statuses.filter((status) => status === "FAIL").length;
  assert.equal([...result.stdout.matchAll(/^FAILURES=\s*(\d+)$/gm)].map((m) => +m[1]).join(), String(fail));
  console.log("SUMMARY manifest_title_version " + (4 - fail) + " PASS " + fail + " FAIL");
} finally {
  rmSync(sandbox, {recursive: true, force: true});
}
