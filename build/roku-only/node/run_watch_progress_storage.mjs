/** Comprueba propiedad y restauración del progreso con un registro controlado. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
const [source, brs, phase] = process.argv.slice(2);
assert.ok(["green","retired-red"].includes(phase));
const store = readFileSync(join(source,"source/WatchPersistence/WatchProgressStore.brs"),"utf8")
  .replaceAll('CreateObject("roRegistrySection", "jglcustoms")',"FakeWatchRegistry()");
const context = readFileSync(join(source,"source/WatchPersistence/WatchPersistenceContext.brs"),"utf8");
const scopeValidator = context.match(/^function IsWatchScope\([^\n]*[\s\S]*?^end function/m)?.[0];
assert.ok(scopeValidator);
const fixtures = ["WatchProgressStorageFixture.brs","check_value.brs"].map(name =>
  readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"));
const work = mkdtempSync(join(tmpdir(),"xpr-watch-storage-"));
try {
  const entry=join(work,"Probe.brs");
  writeFileSync(entry,[scopeValidator,store,...fixtures].join("\n"));
  const result=runDirectedBrs(brs,["-r",work,entry],{encoding:"utf8",timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status,0,result.stderr);
  assert.equal(result.stderr,"");
  process.stdout.write(result.stdout);
  const failures=[...result.stdout.matchAll(/^FAIL (\{.*\})$/gm)].map(row=>JSON.parse(row[1]).label);
  assert.deepEqual(failures,phase==="retired-red"?[
    "Snapshot discarded when registry read retires context",
    "Resume request cannot inherit successor record with identical title and position"
  ]:[]);
  assert.match(result.stdout,phase==="retired-red"?/^FAILURES= 2\s*$/m:/^FAILURES= 0\s*$/m);
} finally { rmSync(work,{recursive:true,force:true}); }
