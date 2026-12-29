/** Inyecta fallos de escritura, eliminación y flush en la rutina real de PIN. */
import assert from "node:assert/strict";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source, brs, phase="green"] = process.argv.slice(2);
assert.ok(source && brs && ["red","green"].includes(phase));
const code = readFileSync(join(source,"source/ProtocolAndParentalControls.brs"),"utf8");
function routine(name) {
  const captured = code.match(new RegExp("^(sub|function) " + name +
    "\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1","m"));
  assert.ok(captured,name);
  return captured[0].replaceAll('CreateObject("roDeviceInfo")',"FixtureDevice()");
}
const names = ["v4a11"];
if (code.includes("function PersistParentalPin(")) names.push("PersistParentalPin","RestoreParentalPinFields");
const fixture = name => readFileSync(new URL("../../../tests/roku/" + name,import.meta.url),"utf8");
const work = mkdtempSync(join(tmpdir(),"xpr-parental-persistence-"));
try {
  const program = join(work,"probe.brs");
  writeFileSync(program,[...names.map(routine),
    fixture("ParentalPinPersistenceTests.brs"),fixture("check_value.brs")].join("\n"));
  const run = runDirectedBrs(brs,["-r",work,program],{encoding:"utf8",timeout:15000});
  assert.ifError(run.error);
  assert.equal(run.status,0,run.stderr);
  assert.equal(run.stderr,"");
  process.stdout.write(run.stdout);
  const marks = [...run.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)].map(
    ([,status,data]) => [status,JSON.parse(data).label]);
  const red = [
    "Failed hash write cannot report a saved PIN",
    "Failed write restores existing PIN fields",
    "Failed flush restores previous PIN and legacy value",
    "Failed plaintext retirement cannot report migrated PIN",
    "Failed plaintext retirement preserves previous state",
    "Failed first PIN write cannot report success",
    "Failed first PIN write leaves no partial credential",
    "Repeated registry rejection stays unsuccessful",
    "Partial rollback is never flushed",
  ];
  assert.equal(marks.length,13);
  assert.deepEqual(marks.filter(([kind]) => kind === "FAIL").map(([,label]) => label),
    phase === "red" ? red : []);
} finally {
  rmSync(work,{recursive:true,force:true});
}
