import {readPortalSource} from "./portal_source_locator.mjs";
/** Ejecuta el propietario productivo de sesión con un registro y global dobles. */
import assert from "node:assert/strict";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";
const [source,brs,phase="green"]=process.argv.slice(2);
assert.ok(["red","green","reset-red","reset-green","read-red"].includes(phase));
const original=readPortalSource(source, "PortalSessionState.brs");
const routine=(name,required=true)=>{
  const match=original.match(new RegExp("^(function|sub) "+name+"\\([^\\n]*[\\s\\S]*?^end \\1","m"));
  if(required) assert.ok(match,name);
  return match?.[0]??"";
};
const names=["q9","v4a23","v4a25"];
const checkReset=phase.startsWith("reset-");
const checkReadRevocation=["green","reset-green","read-red"].includes(phase);
if(checkReset) names.push("v4a24");
const helpers=["IsPortalSessionStorageFlag","PortalSessionStorageUnavailable","ReservePortalSessionGuard","ReleasePortalSessionGuard","PersistPortalSession","RestorePortalSessionRecord","ResetPortalSessionRecords","RestorePortalResetRecords","ReadPortalSessionResetRecords"];
const code=[...names.map(name=>routine(name)),...helpers.map(name=>routine(name,false))].join("\n")
  .replace(/^    reg = CreateObject\(.+\)$/gm,"    reg = FixturePortalSessionRegistry()");
const fixture=name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8");
const work=mkdtempSync(join(tmpdir(),"xpr-portal-session-storage-"));
try {
  const script=join(work,"Probe.brs");
  const checked=/^function v4a23\(/m.test(original);
  writeFileSync(script,[code,
    "function FixtureCheckedSessionWrite() as Boolean\nreturn "+checked+"\nend function",
    "function CheckReadRevocation() as Boolean\nreturn "+checkReadRevocation+"\nend function",
    "function CheckTechnicalResetCases() as Boolean\nreturn "+checkReset+"\nend function",
    "function FixtureCheckedTechnicalReset() as Boolean\nreturn "+(/^function v4a24\(/m.test(original))+"\nend function",
    fixture("PortalSessionStorageTests.brs"),fixture("check_value.brs")].join("\n"));
  const result=runDirectedBrs(brs,["-r",work,script],{encoding:"utf8",timeout:15000});
  assert.equal(result.status,0,result.stderr);
  assert.equal(result.stderr,"");
  console.log(result.stdout);
  const marks=[...result.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)];
  assert.equal(marks.length,(checked?18:15)+(checkReadRevocation?3:0)+(checkReset?(/^function v4a24\(/m.test(original)?11:8):0));
  const failed=marks.filter(([,state])=>state==="FAIL").map(([, ,row])=>JSON.parse(row).label);
  const resetFailures=[
    "Rejected second delete restores both technical records",
    "Rejected delete preserves prior durable bytes",
    "Rejected flush restores exact original readback",
    "Uncertain reset rollback never intentionally flushes",
    "Uncertain reset rollback retires shared technical access",
    "Rejected technical reset reservation cannot mutate records",
    "Already absent technical record reset is idempotent",
  ];
  assert.deepEqual(failed,phase==="read-red"?["Read revoked during registry access cannot expose old technical identity"]:phase==="reset-red"?resetFailures:phase==="red"?[
    "Rejected write retains original durable record",
    "Rejected initial flush restores exact prior readback",
    "Confirmed restoration leaves previous technical session readable",
    "Rejected rollback must not flush uncertain storage",
    "Uncertain rollback cannot supply a technical session",
    "Uncertain rollback retires shared technical access",
    "Rejected shared reservation prevents registry mutation",
    "Rejected reservation preserves readable previous session",
    "Unobserved reservation prevents registry mutation",
    "Missing global prevents registry mutation",
    "Wrong global type cannot admit technical access",
  ]:[]);
} finally {rmSync(work,{recursive:true,force:true});}
