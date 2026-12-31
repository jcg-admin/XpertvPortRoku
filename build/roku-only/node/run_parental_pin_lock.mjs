/** Verifica el contrato de bloqueo en la rutina de PIN productiva. */
import assert from "node:assert/strict";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source, brs, phase="green"] = process.argv.slice(2);
assert.ok(source && brs && ["red","green","credential-route-red"].includes(phase));
const code = readFileSync(join(source,"source/ProtocolAndParentalControls.brs"),"utf8");
function routine(name) {
  const match = code.match(new RegExp("^(sub|function) " + name +
    "\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1","m"));
  assert.ok(match,name);
  return match[0].replaceAll('CreateObject("roDateTime")',"FixtureClock()");
}
const names = ["v4a10","v4a12","v4a13","v4a14"];
if (code.includes("function ValidParentalCounter(")) names.push("ValidParentalCounter");
if (code.includes("function ParentalStorageUnavailable(")) names.push("ParentalStorageUnavailable","MarkParentalStorageUnavailable");
const fixture = name => readFileSync(new URL("../../../tests/roku/" + name,import.meta.url),"utf8");
const work = mkdtempSync(join(tmpdir(),"xpr-parental-lock-"));
try {
  const program = join(work,"probe.brs");
  writeFileSync(program,[...names.map(routine),
    fixture("ParentalPinLockTests.brs"),fixture("check_value.brs")].join("\n"));
  const run = runDirectedBrs(brs,["-r",work,program],{encoding:"utf8",timeout:15000});
  assert.ifError(run.error);
  assert.equal(run.status,0,run.stderr);
  assert.equal(run.stderr,"");
  process.stdout.write(run.stdout);
  const marks = [...run.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)].map(
    ([,status,data]) => [status,JSON.parse(data).label]);
  assert.equal(marks.length,29);
  const missed = marks.filter(([kind]) => kind === "FAIL").map(([,label])=>label);
  if (phase === "green") assert.deepEqual(missed,[]);
  else if (phase === "credential-route-red") assert.deepEqual(missed,[
    "Failed legacy migration preserves the configured PIN route",
    "Malformed legacy marker does not authorize first PIN setup",
    "Partial hash is an existing credential, not an empty registry",
    "Empty salt does not authorize a PIN",
    "Unrecognized declared PIN format does not authorize a PIN",
    "Unreadable parental registry cannot authorize first PIN setup",
    "Orphaned version marker cannot authorize first PIN setup"
  ]);
  else assert.ok(missed.includes("Active lock remains enforced inside verification") &&
    missed.includes("Failed persistence cannot authorize subsequent PIN"));
} finally {
  rmSync(work,{recursive:true,force:true});
}
