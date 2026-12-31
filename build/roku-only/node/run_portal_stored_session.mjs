import {readPortalSource} from "./portal_source_locator.mjs";
/** Valida lectura productiva de contexto técnico con registro sintético. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";

const [source, brs, phase="shape"] = process.argv.slice(2);
assert.ok(source && brs && ["shape","allocation"].includes(phase));
const session = readPortalSource(source, "PortalSessionState.brs");
const utilities = readFileSync(join(source,"source/ChannelUtilities.brs"),"utf8");
function routine(body, name) {
  const match = body.match(new RegExp("^function " + name + "\\([^\\r\\n]*\\)[\\s\\S]*?^end function","m"));
  assert.ok(match, name);
  return match[0];
}
const stored = routine(session,"v4a25");
const storageGuards=session.includes("function PortalSessionStorageUnavailable(")
  ? ["IsPortalSessionStorageFlag","PortalSessionStorageUnavailable"].map(name=>routine(session,name))
  : [];
assert.equal((stored.match(/^    reg = CreateObject\(.*$/gm) ?? []).length,1);
const fixture = name => readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8");
const work = mkdtempSync(join(tmpdir(),"xpr-stored-session-"));
try {
  const entry = join(work,"Probe.brs");
  writeFileSync(entry,[
    "function AllocationFailure() as Boolean\nreturn " + (phase === "allocation") + "\nend function",
    ...storageGuards, stored.replace(/^    reg = CreateObject\(.*$/m,"    reg = FixtureRegistry()"),
    routine(session,"v4a26"), routine(utilities,"IsValidStr"),
    routine(utilities,"SafeStr"), fixture("PortalStoredSessionFixture.brs"),
    fixture("check_value.brs")].join("\n"));
  const result = runDirectedBrs(brs,["-r",work,entry],{encoding:"utf8",timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status,0,result.stderr);
  assert.equal(result.stderr,"");
  process.stdout.write(result.stdout);
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]),Array(phase === "allocation" ? 1 : 6).fill("PASS"));
  assert.match(result.stdout,/FAILURES= 0\s*$/);
} finally {
  rmSync(work,{recursive:true,force:true});
}
