import {settingsMember} from "./settings_source_locator.mjs";
/** Verifica el contrato de bloqueo en la rutina de PIN productiva. */
import assert from "node:assert/strict";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source, brs, phase="green"] = process.argv.slice(2);
assert.ok(source && brs && ["red","green","credential-route-red","attempt-reset-red","attempt-write-red","attempt-owner-red","attempt-owner-green"].includes(phase));
const code = readFileSync(join(source,"source/ProtocolAndParentalControls.brs"),"utf8");
function routine(name) {
  const match = code.match(new RegExp("^(sub|function) " + name +
    "\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1","m"));
  assert.ok(match,name);
  return match[0].replaceAll('CreateObject("roDateTime")',"FixtureClock()");
}
const resetCases = ["green","attempt-reset-red","attempt-write-red","attempt-owner-red","attempt-owner-green"].includes(phase);
const writeCases = ["green","attempt-write-red","attempt-owner-red","attempt-owner-green"].includes(phase);
const ownerCases = ["attempt-owner-red","attempt-owner-green"].includes(phase);
const names = ["v4a10","v4a12","v4a13","v4a14"];
if (resetCases) names.push("v4a15","ParentalPinFieldsMatch","RestoreParentalPinFields");
if (resetCases && code.includes("function CommitParentalAttemptFields(")) names.push("CommitParentalAttemptFields","RestoreParentalAttemptFields");
if (code.includes("function ValidParentalCounter(")) names.push("ValidParentalCounter");
if (code.includes("function ParentalStorageUnavailable(")) names.push("ParentalStorageUnavailable","MarkParentalStorageUnavailable");
const fixture = name => readFileSync(new URL("../../../tests/roku/" + name,import.meta.url),"utf8");
const work = mkdtempSync(join(tmpdir(),"xpr-parental-lock-"));
try {
  const program = join(work,"probe.brs");
  const callbacks = [];
  if (resetCases) {
    for (const [file, symbols] of [
      ["components/HomeScreen/HomeScreen.brs",["OnPinVerifyButton","OnPinCreateButton"]],
      ["components/SettingsScreen.brs",["OnSettingsPinButton"]]
    ]) {
      const body=readFileSync(file==="components/SettingsScreen.brs" ? settingsMember(source,"SettingsScreen.brs") : join(source,file),"utf8");
      for (const symbol of symbols) {
        const match=body.match(new RegExp("^sub "+symbol+"\\([^\\n]*\\)[\\s\\S]*?^end sub","m"));
        assert.ok(match,symbol);
        callbacks.push(match[0]);
      }
    }
  }
  writeFileSync(program,[...names.map(routine),...callbacks,
    `function IncludeAttemptResetCases() as Boolean\nreturn ${resetCases}\nend function`,
    `function IncludeAttemptWriteCases() as Boolean\nreturn ${writeCases}\nend function`,
    `function IncludeAttemptOwnershipCases() as Boolean\nreturn ${ownerCases}\nend function`,
    fixture("ParentalPinLockTests.brs"),fixture("check_value.brs")].join("\n"));
  const run = runDirectedBrs(brs,["-r",work,program],{encoding:"utf8",timeout:15000});
  assert.ifError(run.error);
  assert.equal(run.status,0,run.stderr);
  assert.equal(run.stderr,"");
  process.stdout.write(run.stdout);
  const marks = [...run.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)].map(
    ([,status,data]) => [status,JSON.parse(data).label]);
  assert.equal(marks.length,ownerCases?96:writeCases?77:resetCases?50:29);
  const missed = marks.filter(([kind]) => kind === "FAIL").map(([,label])=>label);
  if (phase === "green" || phase === "attempt-owner-green") assert.deepEqual(missed,[]);
  else if (phase === "attempt-owner-red") assert.deepEqual(missed,[
    "Reset preserves the replacement lock: absent",
    "Replacement lock survives fresh runtime: absent",
    "Reset preserves the replacement lock: expired",
    "Replacement lock survives fresh runtime: expired",
    "Fifth write preserves the replacement lock",
    "Fifth write replacement remains locked after restart",
    "Reset preserves a newer counter",
    "Newer counter remains after reloading",
    "Attempt write preserves a newer counter",
    "Attempt replacement remains after reloading",
    "Reset stops before deleting a replaced lock",
    "Reset restores its deleted counter only",
    "Fifth write stops before changing a replaced counter",
    "Fifth write restores only its lock",
  ]);
  else if (phase === "attempt-write-red") assert.deepEqual(missed,[
    "Silent first-attempt write is a conservative lock, not no wait",
    "Silent first attempt preserves absent counter and blocks further PIN",
    "Home wrong PIN with silent write permits no subsequent access",
    "Settings wrong PIN with silent write permits no subsequent replacement",
    "Unverified attempt restores original counters and credential: silent-count",
    "Unverified attempt blocks another component: silent-count",
    "Unverified fifth attempt reports conservative wait: silent-lock",
    "Unverified attempt restores original counters and credential: silent-lock",
    "Unverified attempt blocks another component: silent-lock",
    "Unverified attempt restores original counters and credential: failed-count",
    "Unverified attempt restores original counters and credential: flush",
    "Unverified attempt restores original counters and credential: readback-count",
    "Unverified attempt blocks another component: readback-count",
    "Unverified fifth attempt reports conservative wait: readback-lock",
    "Unverified attempt restores original counters and credential: readback-lock",
    "Unverified attempt blocks another component: readback-lock",
    "Unexpected lock readback is preserved rather than deleted as our write"
  ]);
  else if (phase === "attempt-reset-red") assert.deepEqual(missed,[
    "Reset failure denies protected playback: delete",
    "Shared storage failure denies subsequent component: delete",
    "Reset failure denies protected playback: silent-delete",
    "Shared storage failure denies subsequent component: silent-delete",
    "Reset failure denies protected playback: flush",
    "Reset failure retains attempts and credential: flush",
    "Shared storage failure denies subsequent component: flush",
    "Reset failure denies protected playback: readback",
    "Shared storage failure denies subsequent component: readback",
    "Partial expired-lock retirement preserves both markers",
    "Reset alone cannot clear an active lock or attempt counter",
    "Expired lock readback failure never authorizes PIN",
    "Settings cannot enter PIN replacement after reset failure",
    "PIN persisted but failed reset cannot open protected content",
    "Settings cannot report full PIN success when reset was not verified"
  ]);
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
