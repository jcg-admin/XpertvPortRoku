import {sceneMember} from "./scene_source_locator.mjs";
/** Usa el arranque productivo sin ejecutar la activación ni un instalador. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";

const [source, brs, phase] = process.argv.slice(2);
const scopeRecovery = ["scope-recovery", "scope-storage-red"].includes(phase);
const read = (name) => readFileSync(join(source, name), "utf8");
const scene = readFileSync(sceneMember(source,"MainScene.brs"),"utf8");
const matchSub = (name) => {
  const match = scene.match(new RegExp("^sub " + name + "\\([^\\n]*\\n[\\s\\S]*?^end sub", "m"));
  assert.ok(match, name);
  return match[0];
};
const manifest = Object.fromEntries(read("manifest").split(/\r?\n/).filter((line) => /^[a-z_]+=/.test(line)).map((line) => {
  const index = line.indexOf("=");
  return [line.slice(0,index),line.slice(index+1)];
}));
const {title, major_version, minor_version, build_version} = manifest;
assert.ok([title, major_version, minor_version, build_version].every(Boolean));
const quote = (value) => '"' + value.replaceAll('"','""') + '"';
const hasActivation = /^sub ActivateMainUi\(/mi.test(scene);
const activation = hasActivation ? matchSub("ActivateMainUi") :
  "sub ActivateMainUi()\n    InitScene()\nend sub";
const keyHandler = scene.match(/^function onKeyEvent\([^\n]*\n[\s\S]*?^end function/m);
const libraryRequest = /^sub OnLibraryStartRequested\(/mi.test(scene)
  ? matchSub("OnLibraryStartRequested")
  : "sub OnLibraryStartRequested()\nend sub";
const wiring = scene.match(/^function WireMainUiObservers\([^\n]*\n[\s\S]*?^end function/m);
const files = [activation, keyHandler[0], libraryRequest, ...(wiring ? [wiring[0]] : []),
  ...(scene.includes("sub RetireLibraryActivation(") ? [matchSub("RetireLibraryActivation"),matchSub("RetirePortalSetupWork")] : []),
  "function CheckLibraryRetirement() as Boolean\nreturn " + phase.startsWith("retirement-") + "\nend function",
  ...(scene.includes("sub RetireOwnedPlaybackContext(")?[matchSub("RetireOwnedPlaybackContext")]:[]),
  "function CheckStartupScopeRecovery() as Boolean\nreturn " + scopeRecovery + "\nend function",
  ...(scopeRecovery ? [readFileSync(sceneMember(source,"PortalRetrySchedule.brs"),"utf8").match(/^sub RenewFailed\([^\n]*\)[\s\S]*?^end sub/m)[0].replaceAll('CreateObject("roSGNode", "Timer")', "FixtureUnexpectedRetryTimer()")] : []),
  "function CheckObserverRejection() as Boolean\nreturn " + (phase === "ack" || phase.startsWith("observers-")) + "\nend function",
  "function CheckLibraryAck() as Boolean\nreturn " + (["ack", "ack-red"].includes(phase)) + "\nend function",
  "function CheckLibraryActivation() as Boolean\nreturn " + (phase === "library") + "\nend function",
  "function CheckExplicitActivation() as Boolean\nreturn " + (phase === "activation") + "\nend function",matchSub("init").replace("sub init()", "sub InitScene()"),
  ...["FinishIntro", "TryEnterHome", "ShowHome", ...(scene.includes("sub RetireIntroTimer(") ? ["RetireIntroTimer"] : [])].map(matchSub),
  ...(scene.includes("SceneHasVisibleOverlay(") ? [readFileSync(sceneMember(source,"SceneOverlayNavigation.brs"),"utf8")] : []),
  read("source/AppTitleVersionLabel.brs"),
  "function FixtureManifest() as Object\nreturn {title:" + quote(title) +
    ",major_version:" + quote(major_version) + ",minor_version:" + quote(minor_version) +
    ",build_version:" + quote(build_version) + "}\nend function",
  "function FixtureIdentity() as String\nreturn " + quote(title + " " + [major_version,minor_version,build_version].join(".")) + "\nend function",
  ...["OwnedColdStartupFixture.brs","check_value.brs"].map((name) =>
    readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"))];
const temp = mkdtempSync(join(tmpdir(),"xpr-owned-cold-startup-"));
try {
  const script = join(temp,"probe.brs");
  writeFileSync(script,files.join("\n"));
  const result = runDirectedBrs(brs,["-r",temp,script],{encoding:"utf8",timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status,0,result.stderr);
  assert.equal(result.stderr,"");
  process.stdout.write(result.stdout);
  if (phase.startsWith("retirement-")) {
    const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(match => match[1]);
    assert.deepEqual(outcomes, [...Array(7).fill("PASS"), phase === "retirement-red" ? "FAIL" : "PASS", "PASS", phase === "retirement-red" ? "FAIL" : "PASS", "PASS"]);
    assert.match(result.stdout, new RegExp("FAILURES= " + (phase === "retirement-red" ? 2 : 0) + "\\s*$"));
  } else if (phase.startsWith("observers-")) {
    const failures = phase === "observers-red" ? 12 : 0;
    const passes = 17 - failures;
    assert.equal(result.stdout.match(/^FAIL \{/gm)?.length ?? 0, failures);
    assert.equal(result.stdout.match(/^PASS \{/gm)?.length ?? 0, passes);
    assert.match(result.stdout,new RegExp("FAILURES= " + failures + "\\s*$"));
  } else if (phase === "ack-red") {
    assert.equal(result.stdout.match(/^FAIL \{/gm)?.length, 5);
    assert.match(result.stdout,/FAILURES= 5\s*$/);
  } else if (phase === "scope-storage-red") {
    const marks = [...result.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)];
    assert.equal(marks.length,17);
    assert.deepEqual(marks.filter(([,outcome])=>outcome==="FAIL").map(([, ,row])=>JSON.parse(row).label),[
      "Uncertain watch storage must not force technical renewal",
      "Uncertain storage consumes startup repair without registration",
    ]);
    assert.match(result.stdout,/FAILURES= 2\s*$/);
  } else {
    assert.equal(result.stdout.match(/^PASS \{/gm)?.length,phase === "ack" ? 24 : phase === "library" ? 12 : phase === "activation" ? 9 : phase === "scope-recovery" ? 17 : 5);
    assert.match(result.stdout,/FAILURES= 0\s*$/);
  }
} finally {
  rmSync(temp,{recursive:true,force:true});
}
