/** Ejecuta el reloj productivo con horas y minutos controlados. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [sourceFile, brs] = process.argv.slice(2);
assert.ok(sourceFile && brs, "Usage: node run_clock_display.mjs SOURCE_FILE BRS");
const source = readFileSync(sourceFile, "utf8");
const routine = source.match(/^function FormatClock12h\([^\n]*\n[\s\S]*?^end function\r?$/m)?.[0];
assert.ok(routine, "Missing production clock formatter");
const temp = mkdtempSync(join(tmpdir(), "xpr-clock-display-"));
try {
  writeFileSync(join(temp, "manifest"), "title=Clock display test\nmajor_version=1\n");
  const program = join(temp, "Clock.brs");
  writeFileSync(program, [
    routine,
    readFileSync(new URL("../../../tests/roku/ClockDisplayTests.brs", import.meta.url), "utf8"),
    readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"),
  ].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", temp, program], { encoding: "utf8", timeout: 20000 });
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  assert.equal(result.stdout.match(/^PASS /gm)?.length, 5);
  assert.match(result.stdout, /FAILURES= 0\s*$/);
} finally {
  rmSync(temp, { recursive: true, force: true });
}
