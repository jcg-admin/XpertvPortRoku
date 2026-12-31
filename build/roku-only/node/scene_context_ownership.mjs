/** Comprueba propietarios concretos y guardas del retiro del contexto. */
import assert from "node:assert/strict";

export function verifySceneRetirementOwnership(scene) {
  const routines = [...scene.matchAll(/^(sub|function) (\w+)\([^\n]*\n[\s\S]*?^end \1/gm)];
  const bodies = new Map(routines.map(([body,,name])=>[name,body]));
  const expectation = [
    "ActivateMainUi", "RetireLibraryActivation", "ShowSetup", "OnDebugAction", "OnRenewActive"
  ];
  const owners = routines.flatMap(([body,,name])=>
    [...body.matchAll(/^\s+RetireOwnedPlaybackContext\(\)\s*$/gm)].map(()=>name));
  assert.deepEqual(owners.sort(),expectation.sort(),"Retirement lifecycle owners");
  assert.equal((scene.match(/\bRetireOwnedPlaybackContext\s*\(/g)??[]).length,expectation.length+1,"No hidden retirement callsites");
  assert.equal((scene.match(/m\.homeScreen\.CallFunc\("RetirePlaybackContext"\)/g)??[]).length,1);
  assert.match(bodies.get("RetireOwnedPlaybackContext"),/m\.homeScreen\.CallFunc\("RetirePlaybackContext"\)/);
  assert.match(bodies.get("OnRenewActive"),/if m\.enteredHome and \(nextWatchScope = invalid or nextWatchScope <> CurrentWatchScope\(\)\)\s+RetireOwnedPlaybackContext\(\)\s+end if/);
  assert.match(bodies.get("OnDebugAction"),/else if action = "wipe"\s+RetireOwnedPlaybackContext\(\)/);
  assert.match(bodies.get("RetireLibraryActivation"),/if m\.libraryActivationRetired = true then return\s+m\.libraryActivationRetired = true[\s\S]*?RetireOwnedPlaybackContext\(\)[\s\S]*?m\.top\.libraryActivationStatus = "retired"/);
}
