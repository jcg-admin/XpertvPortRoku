import {addLivePreviewOwnerFixture} from "./live_preview_owner_fixture.mjs";
import {verifySceneRetirementOwnership} from "./scene_context_ownership.mjs";
import {sceneMember} from "./scene_source_locator.mjs";
import {settingsMember} from "./settings_source_locator.mjs";
/** Reproduce la renovación de contexto con Ajustes abierto usando fuentes productivas. */
import assert from "node:assert/strict";
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";
const [source,brs,phase="green"]=process.argv.slice(2);
assert.ok(["red","green"].includes(phase));
const read=path=>readFileSync(join(source,path),"utf8");
const routine=(code,name)=>{
  const part=code.match(new RegExp("^(function|sub) "+name+"\\([^\\n]*\\n[\\s\\S]*?^end \\1","m"))?.[0];
  assert.ok(part,name);
  return part;
};
const scene=readFileSync(sceneMember(source,"MainScene.brs"),"utf8");
const components=["OnRenewActive","ShowHome"];
if(scene.includes("sub RetireOwnedPlaybackContext(")) components.push("RetireOwnedPlaybackContext");
if(phase==="green") verifySceneRetirementOwnership(scene);
const fixture=name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8");
const sandbox=mkdtempSync(join(tmpdir(),"xpr-scene-context-diagnostic-"));
try {
  const file=join(sandbox,"Probe.brs");
  writeFileSync(file,[
    ...components.map(name=>routine(scene,name)),
    readFileSync(sceneMember(source,"SceneOverlayNavigation.brs"),"utf8"),
    routine(read("components/HomeScreen/HomeScreen.brs"),"RetirePlaybackContext"),
    routine(readFileSync(settingsMember(source,"SettingsScreen.brs"),"utf8"),"SetRuntimeDiagnostic"),
    read("source/SettingsConnectionPresentation.brs"),
    fixture("SceneContextDiagnosticTests.brs"),fixture("check_value.brs"),
  ].join("\n"));addLivePreviewOwnerFixture(file);
  const result=runDirectedBrs(brs,["-r",sandbox,file],{encoding:"utf8",timeout:15000});
  assert.equal(result.status,0,result.stderr);
  assert.equal(result.stderr,"");
  console.log(result.stdout);
  const marks=[...result.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)];
  assert.equal(marks.length,10);
  assert.deepEqual(marks.filter(([,state])=>state==="FAIL").map(([, ,row])=>JSON.parse(row).label),
    phase==="red"?["Visible Settings no longer displays retired playback observation"]:[]);
} finally {rmSync(sandbox,{recursive:true,force:true});}
