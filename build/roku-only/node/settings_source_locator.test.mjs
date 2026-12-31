import assert from "node:assert/strict";
import {mkdtempSync,mkdirSync,writeFileSync,rmSync,readFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {dirname,join} from "node:path";
import test from "node:test";
import {settingsMember,settingsSourceRoot} from "./settings_source_locator.mjs";

test("Settings member resolves legacy or current but never both", t => {
  const root = mkdtempSync(join(tmpdir(),"xpr-settings-member-"));
  t.after(()=>rmSync(root,{recursive:true,force:true}));
  for (const name of ["SettingsScreen.brs","SettingsScreen.xml",
      "SettingsCodecPresentation.brs","SettingsOptionNavigation.brs","SettingsStoragePresentation.brs"]) {
    const old = join(root,name.startsWith("SettingsScreen.")?"components":"source",name);
    const current = join(root,"components/SettingsScreen",name);
    assert.throws(()=>settingsMember(root,name),/Missing or ambiguous/);
    for (const path of [old,current]) mkdirSync(dirname(path),{recursive:true});
    writeFileSync(old,"historical");
    assert.equal(readFileSync(settingsMember(root,name),"utf8"),"historical");
    writeFileSync(current,"current");
    assert.throws(()=>settingsMember(root,name),/Missing or ambiguous/);
    rmSync(old);
    assert.equal(readFileSync(settingsMember(root,name),"utf8"),"current");
  }
  assert.equal(settingsSourceRoot(join(root,"components/SettingsScreen.brs")),root);
  assert.equal(settingsSourceRoot(join(root,"components/SettingsScreen/SettingsScreen.brs")),root);
  assert.throws(()=>settingsMember(root,"../manifest"),/Unknown Settings member/);
});
