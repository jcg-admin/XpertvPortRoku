import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import {fileURLToPath} from "node:url";
import test from "node:test";
import {sceneMember} from "./scene_source_locator.mjs";
import {verifySceneRetirementOwnership} from "./scene_context_ownership.mjs";

const root=fileURLToPath(new URL("../../../xupertv-lib/src/",import.meta.url));
const scene=readFileSync(sceneMember(root,"MainScene.brs"),"utf8");
const change=(owner,mutate)=>scene.replace(new RegExp("^sub "+owner+"\\([^\\n]*\\n[\\s\\S]*?^end sub","m"),mutate);

test("Every real scene retirement call has the intended owner",()=>{
  assert.doesNotThrow(()=>verifySceneRetirementOwnership(scene));
});
test("Missing and repeated lifecycle retirements cannot pass",()=>{
  assert.throws(()=>verifySceneRetirementOwnership(change("RetireLibraryActivation",body=>body.replace("    RetireOwnedPlaybackContext()\n",""))));
  assert.throws(()=>verifySceneRetirementOwnership(change("ShowSetup",body=>body.replace("    RetireOwnedPlaybackContext()","    RetireOwnedPlaybackContext()\n    RetireOwnedPlaybackContext()"))));
});
test("Same total calls cannot disguise the wrong owner",()=>{
  const bad=change("RetireLibraryActivation",body=>body.replace("    RetireOwnedPlaybackContext()\n",""))
    +"\nsub UnrelatedAction()\n    RetireOwnedPlaybackContext()\nend sub\n";
  assert.throws(()=>verifySceneRetirementOwnership(bad));
});
test("Scope guard and library retirement ordering cannot be removed",()=>{
  assert.throws(()=>verifySceneRetirementOwnership(change("OnRenewActive",body=>body.replace("if m.enteredHome and (nextWatchScope = invalid or nextWatchScope <> CurrentWatchScope())","if m.enteredHome"))));
  assert.throws(()=>verifySceneRetirementOwnership(change("RetireLibraryActivation",body=>body.replace("    RetireOwnedPlaybackContext()\n","").replace('    m.top.libraryActivationStatus = "retired"','    m.top.libraryActivationStatus = "retired"\n    RetireOwnedPlaybackContext()'))));
});
