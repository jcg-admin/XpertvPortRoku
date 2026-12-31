import assert from "node:assert/strict";
import test from "node:test";
import {mkdtempSync,mkdirSync,writeFileSync,readFileSync,rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {dirname,join} from "node:path";
import {sceneMember,sceneSourceRoot} from "./scene_source_locator.mjs";

test("MainScene source aliases never select multiple layouts", t=>{
  const root=mkdtempSync(join(tmpdir(),"xpr-main-scene-owner-"));
  t.after(()=>rmSync(root,{recursive:true,force:true}));
  for(const [previous,name] of [
    ["components/MainScene.brs","MainScene.brs"],
    ["components/MainScene.xml","MainScene.xml"],
    ["components/PortalRetrySchedule.brs","PortalRetrySchedule.brs"],
    ["source/SceneOverlayNavigation.brs","SceneOverlayNavigation.brs"]
  ]) {
    const old=join(root,previous),current=join(root,"components/MainScene",name);
    assert.throws(()=>sceneMember(root,name),/Missing or ambiguous/);
    for(const path of [old,current]) mkdirSync(dirname(path),{recursive:true});
    writeFileSync(old,"old");
    assert.equal(readFileSync(sceneMember(root,name),"utf8"),"old");
    writeFileSync(current,"current");
    assert.throws(()=>sceneMember(root,name),/Missing or ambiguous/);
    rmSync(old);
    assert.equal(readFileSync(sceneMember(root,name),"utf8"),"current");
  }
  assert.equal(sceneSourceRoot(join(root,"components/MainScene.brs")),root);
  assert.equal(sceneSourceRoot(join(root,"components/MainScene/MainScene.brs")),root);
});
