import {sceneMember} from "./scene_source_locator.mjs";
/** Contrasta el retorno de Home por renovación con la propiedad del overlay. */
import assert from "node:assert/strict";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source, brs, phase="green"] = process.argv.slice(2);
assert.ok(source && brs && ["red","green"].includes(phase));
const read = path => readFileSync(join(source,path),"utf8");
function routine(code,name) {
  const match = code.match(new RegExp("^(sub|function) " + name +
    "\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1","m"));
  assert.ok(match,name);
  return match[0];
}
const scene = readFileSync(sceneMember(source,"MainScene.brs"),"utf8");
const fixture = name => readFileSync(new URL("../../../tests/roku/" + name,import.meta.url),"utf8");
const dir = mkdtempSync(join(tmpdir(),"xpr-overlay-resume-"));
try {
  const probe = join(dir,"probe.brs");
  writeFileSync(probe, [
    ...["ShowHome","OnSettingsAction","OnDebugAction","CloseDebug",...(phase === "green" ? ["OnSessionStale"] : []),...(scene.includes("sub RetireOwnedPlaybackContext(")?["RetireOwnedPlaybackContext"]:[])].map(name => routine(scene,name)),
    readFileSync(sceneMember(source,"SceneOverlayNavigation.brs"),"utf8"),
    routine(read("source/ChannelUtilities.brs"),"SafeStr"),
    fixture("SceneOverlayResumeTests.brs").replace("m.failures = 0", "m.failures = 0\n    m.testExplicitRearm = " + (phase === "green")), fixture("check_value.brs")
  ].join("\n"));
  const r = runDirectedBrs(brs,["-r",dir,probe],{encoding:"utf8",timeout:15000});
  assert.ifError(r.error);
  assert.equal(r.status,0,r.stderr);
  assert.equal(r.stderr,"");
  process.stdout.write(r.stdout);
  const marks = [...r.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)].map(
    ([,state,row]) => [state,JSON.parse(row).label]);
  assert.equal(marks.length,phase === "green" ? 18 : 12);
  const failures = [
    "Renewal does not move focus out of Settings",
    "Renewal cannot restart catalog behind Settings",
    "Renewal preserves the pending Home resume",
    "Closing Settings consumes deferred Home resume",
    "Closing Settings restores Home focus once",
    "Renewal leaves Debug focus unchanged",
    "Renewal cannot restart catalog behind Debug",
    "Closing Debug consumes the resume once",
    "Explicit Debug renew restores Home focus before network response",
  ];
  assert.deepEqual(marks.filter(([state]) => state === "FAIL").map(([,name]) => name),
    phase === "red" ? failures : []);
} finally {
  rmSync(dir,{recursive:true,force:true});
}
