/** Verifica preferencias de pistas sin conservar identificadores de transporte. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
const [source,brs,phase] = process.argv.slice(2);
assert.ok(["red","green"].includes(phase));
const store = readFileSync(join(source,"source/WatchPersistence/WatchProgressStore.brs"),"utf8")
  .replaceAll('CreateObject("roRegistrySection", "jglcustoms")',"FakeWatchRegistry()");
const context = readFileSync(join(source,"source/WatchPersistence/WatchPersistenceContext.brs"),"utf8");
const scope = context.match(/^function IsWatchScope\([^\n]*[\s\S]*?^end function/m)?.[0];
assert.ok(scope);
const readFixture = name => readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8");
const registry = readFixture("WatchProgressStorageFixture.brs").split("sub Main()")[0];
const work=mkdtempSync(join(tmpdir(),"xpr-watch-track-"));
try {
  const entry=join(work,"Probe.brs");
  writeFileSync(entry,[scope,store,registry,readFixture("WatchTrackPersistenceFixture.brs"),readFixture("check_value.brs")].join("\n"));
  const result=runDirectedBrs(brs,["-r",work,entry],{encoding:"utf8",timeout:15000});
  assert.ifError(result.error); assert.equal(result.status,0,result.stderr); assert.equal(result.stderr,"");
  console.log(result.stdout);
  assert.equal([...result.stdout.matchAll(/^(PASS|FAIL) /gm)].length,16);
  const failures=Number(result.stdout.match(/^FAILURES=\s*(\d+)/m)?.[1] ?? -1);
  if (phase === "red") assert.ok(failures > 0);
  else assert.equal(failures,0);
} finally {rmSync(work,{recursive:true,force:true});}
