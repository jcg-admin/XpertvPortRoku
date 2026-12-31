import {sceneMember} from "./scene_source_locator.mjs";
/** Reproduce fallas y avisos retirados del temporizador opcional de inicio. */
import assert from "node:assert/strict";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source, brs, phase="green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green"].includes(phase));
const scene = readFileSync(sceneMember(source,"MainScene.brs"),"utf8");
function routine(name) {
  const match = scene.match(new RegExp("^sub " + name + "\\([^\\r\\n]*\\)[\\s\\S]*?^end sub","m"));
  assert.ok(match,name);
  return match[0].replaceAll('CreateObject("roSGNode", "Timer")',"FixtureTimer()");
}
const names = ["PlayStartupIntro","OnIntroTimeout","FinishIntro","TryEnterHome"];
if (scene.includes("sub RetireIntroTimer(")) names.push("RetireIntroTimer");
const fixture = name => readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8");
const work = mkdtempSync(join(tmpdir(),"xpr-startup-timer-"));
try {
  function run(allocationOnly) {
    const entry = join(work,allocationOnly ? "allocation.brs" : "lifecycle.brs");
    writeFileSync(entry,[...names.map(routine),
      "function AllocationOnly() as Boolean\nreturn " + allocationOnly + "\nend function",
      fixture("StartupTimerOwnershipTests.brs"),fixture("check_value.brs")].join("\n"));
    const result = runDirectedBrs(brs,["-r",work,entry],{encoding:"utf8",timeout:15000});
    assert.ifError(result.error);
    process.stdout.write(result.stdout);
    return result;
  }
  const lifecycle = run(false);
  assert.equal(lifecycle.status,0,lifecycle.stderr);
  assert.equal(lifecycle.stderr,"");
  const marks = [...lifecycle.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)].map(
    ([,state,row]) => [state,JSON.parse(row).label]);
  assert.equal(marks.length,14);
  const red = [
    "Rejected timer observer cannot stall cached Home",
    "Unobserved timer cannot be started",
    "Rejected timer is not retained",
    "Rejected timer does not bypass Portal authentication",
    "After authentication Home opens without retrying the intro",
    "Superseded timer releases its observer",
    "Retired timer cannot consume active startup",
    "Missing event sender cannot finish startup",
    "Current completion stops and releases observer",
    "Duplicate completion cannot release current observer twice",
    "Explicit skip releases pending timer",
  ];
  assert.deepEqual(marks.filter(([state]) => state === "FAIL").map(([,row]) => row),
    phase === "red" ? red : []);
  const allocation = run(true);
  if (phase === "red") {
    assert.match(allocation.stderr,/invalid|non-iterable/i);
    assert.doesNotMatch(allocation.stdout,/^PASS /m);
    console.log("Allocation RED: missing optional timer prevented startup");
  } else {
    assert.equal(allocation.status,0,allocation.stderr);
    assert.equal(allocation.stderr,"");
    assert.equal(allocation.stdout.match(/^PASS /gm)?.length,2);
    assert.match(allocation.stdout,/FAILURES= 0\s*$/);
  }
} finally {
  rmSync(work,{recursive:true,force:true});
}
