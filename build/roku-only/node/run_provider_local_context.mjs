/** Verifica el contexto local sin atribuir cuentas al proveedor. */
import assert from "node:assert/strict";
import {createHash} from "node:crypto";
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";
const [source,brs,phase="green"] = process.argv.slice(2);
assert.ok(["red","rollback-red","guard-red","marker-save-red","readback-red","readback-green","snapshot-red","snapshot-green","green"].includes(phase));
const actual=readFileSync(join(source,"source/WatchPersistence/WatchPersistenceContext.brs"),"utf8");
const pairs=["watch-v1:8:provider13:technical-one","watch-v1:8:provider13:technical-two",
  "watch-local-v1:8:provider","watch-local-v1:5:other","watch-local-v1:6:masnew"];
const hash=pair=>"v1:"+createHash("sha256").update(pair).digest("hex");
const previous=hash(pairs[0]);
const successor=hash(pairs[2]);
const foreign=hash(pairs[3]);
pairs.push("watch-migration-v1:"+successor+":"+previous,
  "watch-migration-v1:"+successor+":"+foreign);
const branches=pairs.map(pair=>`if pair = "${pair}" then return "v1:${createHash("sha256").update(pair).digest("hex")}"`);
const context=actual.replaceAll('CreateObject("roRegistrySection", "jglcustoms")',"MigrationRegistry()").replace(/^function WatchScopeDigest\([^\n]*\n[\s\S]*?^end function/m,`function WatchScopeDigest(pair as String) as Dynamic
${branches.join("\n")}
return invalid
end function`);
const work=mkdtempSync(join(tmpdir(),"xpr-provider-local-"));
try {
  const script=join(work,"Probe.brs");
  const checkMarker=["marker-save-red","readback-red","readback-green","snapshot-red","snapshot-green","green"].includes(phase);
  writeFileSync(script,[context,"function CheckMarkerSaveRejection() as Boolean\nreturn "+checkMarker+"\nend function","function CheckHistoryMigrationBoundary() as Boolean\nreturn "+(phase==="green")+"\nend function", "function CheckMigrationReadback() as Boolean\nreturn "+phase.startsWith("readback-")+"\nend function", "function CheckMigrationSnapshot() as Boolean\nreturn "+phase.startsWith("snapshot-")+"\nend function",...["ProviderLocalContextTests.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));
  const result=runDirectedBrs(brs,["-r",work,script],{encoding:"utf8",timeout:15000});
  assert.equal(result.status,0,result.stderr);
  assert.equal(result.stderr,"");
  console.log(result.stdout);
  const marks=[...result.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)];
  assert.equal(marks.length,phase.startsWith("snapshot-")?83:phase.startsWith("readback-")?73:phase==="green"?71:checkMarker?66:60);
  const failed=marks.filter(x=>x[1]==="FAIL").map(x=>JSON.parse(x[2]).label);
  if(phase==="green") assert.deepEqual(failed,[]);
  if(phase==="snapshot-green") assert.deepEqual(failed,[]);
  if(phase==="snapshot-red") assert.deepEqual(failed,[
    "Flush insertion retains predecessor unchanged",
    "Flush insertion denies access unchanged",
    "Flush insertion restores own values unchanged",
    "Flush insertion retains predecessor absent",
    "Flush insertion denies access absent",
    "Flush insertion restores own values absent",
    "No-op reservation change retains predecessor",
    "Between-write mutation retains predecessor",
    "Between-write mutation restores only own values",
    "Between-write mutation cannot touch later collections",
    "Between-write mutation remains guarded",
  ]);
  if(phase==="readback-green") assert.deepEqual(failed,[]);
  if(phase==="readback-red") assert.deepEqual(failed,[
    "Unobserved migration write retains predecessor",
    "Unobserved migration write restores all original bytes",
    "Post-flush replacement retains predecessor",
    "Post-flush conflict prevents scope access",
  ]);
  else if(phase==="red") assert.ok(failed.includes("Technical identifier rotation does not change local scope") && failed.includes("Explicit provider scope needs no user identity"));
  const guardFailures = [
    "Rejected global allocation retains migration marker",
    "Rejected global allocation prevents registry mutation",
    "Rejected guard reservation retains migration marker",
    "Rejected guard reservation prevents registry mutation",
    "Failed guard release does not publish access",
    "Failed guard release still denies another component",
    "Confirmed rollback with stuck guard denies access",
    "Missing global guard retains previous binding without writes",
    "Unobserved allocation cannot start migration",
    "Unobserved reservation cannot start migration",
    "Unknown global guard type cannot start migration",
    "Unknown shared guard type denies watch access",
  ];
  if(phase==="rollback-red") assert.deepEqual(failed,[
    "Partial migration rollback is never flushed",
    "Partial rollback does not consolidate staged data",
    "Uncertain storage does not authorize watch data",
    "Uncertain storage prevents another migration in same runtime",
    "Uncertain storage preserves pending marker",
    "Uncertain storage retires shared global watch access",
    "Another component cannot read uncertain storage",
    "Failed rollback flush denies uncertain watch storage",
    "Existing global field is retired on uncertain flush",
    ...guardFailures,
  ]);
  else if(phase==="guard-red") assert.deepEqual(failed,guardFailures);
  else if(phase==="marker-save-red") assert.deepEqual(failed,[
    "Unsettled marker cannot expose obsolete watch scope",
    "Unsettled marker denies access across components",
    "Unsettled marker waits for fresh runtime",
  ]);
} finally {rmSync(work,{recursive:true,force:true});}
