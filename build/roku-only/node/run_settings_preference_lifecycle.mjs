/** Ejecuta los observadores productivos de Ajustes con nodos sintéticos. */
import assert from "node:assert/strict";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source, brs, phase="green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green"].includes(phase));
const read = file => readFileSync(join(source, file), "utf8");
function routine(code, name) {
  const match = code.match(new RegExp("^(sub|function) " + name +
    "\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1", "m"));
  assert.ok(match, name);
  return match[0];
}
const screen = read("components/SettingsScreen.brs");
const names = ["OnSettingsPinResetFire", "OnConfirmChoice", "CloseConfirm", "OnSettingsPinButton", "CloseSettingsPin"];
if (screen.includes("sub RetireSettingsPinReset(")) names.push("RetireSettingsPinReset");
const work = mkdtempSync(join(tmpdir(),"xpr-settings-preferences-"));
try {
  const program = join(work,"probe.brs");
  const fixture = name => readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8");
  writeFileSync(program, [
    ...names.map(name => routine(screen, name)),
    routine(read("source/ChannelUtilities.brs"), "SafeStr"),
    routine(read("source/VisualTheme.brs"), "Tern"),
    routine(read("source/WatchPersistenceContext.brs"), "IsWatchScope"),
    fixture("SettingsPreferenceLifecycleTests.brs"), fixture("check_value.brs")
  ].join("\n"));
  const run = runDirectedBrs(brs, ["-r",work,program], {encoding:"utf8",timeout:15000});
  assert.ifError(run.error);
  assert.equal(run.status,0,run.stderr);
  assert.equal(run.stderr,"");
  process.stdout.write(run.stdout);
  const marks = [...run.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)].map(
    ([,status,data]) => [status, JSON.parse(data).label]);
  assert.equal(marks.length,18);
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
  assert.deepEqual(marks.filter(([status]) => status === "FAIL").map(([,label]) => label),
    phase === "red" ? red : []);
} finally {
  rmSync(work,{recursive:true,force:true});
}
