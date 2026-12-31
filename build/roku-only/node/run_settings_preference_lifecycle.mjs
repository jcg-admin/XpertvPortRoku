import {settingsMember} from "./settings_source_locator.mjs";
/** Ejecuta los observadores productivos de Ajustes con nodos sintéticos. */
import assert from "node:assert/strict";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source, brs, phase="green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "owner-red", "terminal-red", "terminal-green"].includes(phase));
const read = file => readFileSync(join(source, file), "utf8");
function routine(code, name) {
  const match = code.match(new RegExp("^(sub|function) " + name +
    "\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1", "m"));
  assert.ok(match, name);
  return match[0];
}
const screen = readFileSync(settingsMember(source,"SettingsScreen.brs"),"utf8");
const names = ["OnSettingsPinResetFire", "OnConfirmChoice", "CloseConfirm", "OnSettingsPinButton", "CloseSettingsPin"];
if (screen.includes("sub RetireSettingsPinReset(")) names.push("RetireSettingsPinReset");
const work = mkdtempSync(join(tmpdir(),"xpr-settings-preferences-"));
try {
  const program = join(work,"probe.brs");
  const fixture = name => readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8");
  const base = [...names.map(name=>routine(screen,name)),routine(read("source/ChannelUtilities.brs"),"SafeStr"),
    routine(read("source/VisualTheme.brs"),"Tern"),routine(read("source/WatchPersistence/WatchPersistenceContext.brs"),"IsWatchScope")];
  function runFixture(parts) {
    writeFileSync(program,[...parts,fixture("check_value.brs")].join("\n"));
    const result=runDirectedBrs(brs,["-r",work,program],{encoding:"utf8",timeout:15000});
    assert.ifError(result.error);assert.equal(result.status,0,result.stderr);assert.equal(result.stderr,"");
    process.stdout.write(result.stdout);
    return [...result.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)].map(([,state,data])=>[state,JSON.parse(data).label]);
  }
  const legacy=fixture("SettingsPreferenceLifecycleTests.brs");
  const red = [
    "Retired timer does not consume the active settings timer",
    "Retired timer leaves the pending settings dialog owned",
    "Retired timer cannot reset the current PIN",
    "Retired timer cannot move focus",
    "Duplicate callback cannot release the observer again",
    "Hidden confirmation cannot delete preferences",
    "Hidden confirmation cannot take focus",
    "Unknown confirmation cannot default to deleting history",
    "Hidden PIN confirmation cannot write the registry",
    "Hidden PIN confirmation does not restore hidden focus",
    "Canceled PIN clears provisional PIN",
  ];
  if (!phase.startsWith("terminal-") && phase !== "owner-red") {
    const marks=runFixture([...base,legacy]);
    assert.equal(marks.length,18);
    assert.deepEqual(marks.filter(([status])=>status==="FAIL").map(([,label])=>label),phase==="red"?red:[]);
  }
  if (!phase.startsWith("terminal-") && phase !== "red") {
    const ownerNames=["OnSettingsShown","ActivateSetting","OpenPin"];
    if(screen.includes("sub OpenSettingsConfirmation(")) ownerNames.push("OpenSettingsConfirmation");
    const ownerParts=ownerNames.map(name=>routine(screen,name).replaceAll('CreateObject("roSGNode", "StandardMessageDialog")',"FixtureMessageDialog()").replaceAll('CreateObject("roSGNode", "PinDialog")',"FixtureMessageDialog()"));
    const marks=runFixture([...base,...ownerParts,legacy.replace("sub Main()", "sub LegacyMain()").replace("sub OpenPin(", "sub LegacyOpenPin("),fixture("SettingsDialogOwnershipTests.brs")]);
    assert.equal(marks.length,26);
    assert.equal(marks.filter(([state])=>state==="FAIL").length,phase==="owner-red"?11:0);
  }
  if (phase.startsWith("terminal-")) {
    const extra = ["OnConfirmClosed","OnSettingsPinClosed"].map(name=>routine(screen,name));
    const marks = runFixture([...base,...extra,legacy.replace("sub Main()", "sub LegacyMain()"),
      fixture("SettingsDialogTerminalTests.brs")]);
    assert.equal(marks.length,12);
    assert.deepEqual(marks.filter(([state])=>state==="FAIL").map(([,label])=>label),
      phase==="terminal-red"?[
        "Nonterminal confirmation notice preserves dialog",
        "Nonterminal confirmation notice preserves focus",
        "Already closed confirmation cannot delete history",
        "Nonterminal PIN notice preserves dialog",
        "Nonterminal PIN notice preserves pending digits",
        "Already closed PIN cannot persist",
        "Closed PIN timer cannot clear input",
        "Closed PIN timer cannot restore input focus"
      ]:[]);
  }

} finally {
  rmSync(work,{recursive:true,force:true});
}
