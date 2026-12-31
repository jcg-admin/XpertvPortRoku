import assert from "node:assert/strict";
import {mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {dirname, join} from "node:path";
import test from "node:test";
import {pathToFileURL} from "node:url";
import {rokuHarnessURL, videoBridgeFactory} from "./roku_harness_source.mjs";

test("resolves split app and lib by package path without mixing", t => {
  const root = mkdtempSync(join(tmpdir(), "xpr-harness-roots-"));
  t.after(() => rmSync(root, {recursive:true, force:true}));
  const repo = pathToFileURL(root + "/");
  const file = (path, value) => {
    const target = join(root, path);
    mkdirSync(dirname(target), {recursive:true});
    writeFileSync(target, value);
  };
  const read = path => readFileSync(rokuHarnessURL("roku:/" + path, repo, {explicit:""}), "utf8");
  file("xupertv-app/src/manifest", "app manifest");
  file("xupertv-lib/src/manifest", "library descriptor");
  file("xupertv-app/src/source/Main.brs", "app");
  file("xupertv-lib/src/source/Shared.brs", "lib");
  assert.equal(read("source/Main.brs"), "app");
  assert.equal(read("source/Shared.brs"), "lib");
  assert.equal(read("manifest"), "app manifest");
  assert.throws(() => read("../secrets"), /Invalid Roku package-relative path/);
  file("xupertv-app/src/source/Shared.brs", "collision");
  assert.throws(() => read("source/Shared.brs"), /Ambiguous/);
  file("xupertv-roku/components/HomeScreen.brs", "historic");
  assert.throws(() => read("source/Shared.brs"), /Mixed/);
  file("composed/manifest", "app manifest");
  file("composed/source/Main.brs", "app");
  file("composed/components/HomeScreen/HomeScreen.brs", "composed");
  const options = {explicit:join(root, "composed")};
  assert.equal(readFileSync(rokuHarnessURL("roku:/components/HomeScreen/HomeScreen.brs", repo, options), "utf8"), "composed");
  assert.throws(() => rokuHarnessURL("roku:/source/Shared.brs", repo, options), /Missing Roku source path/);
  rmSync(join(root, "xupertv-app"), {recursive:true});
  rmSync(join(root, "xupertv-lib"), {recursive:true});
  assert.equal(read("components/HomeScreen/HomeScreen.brs"), "historic");
});

test("finds one historical or co-located Bridge factory in either harness layout", t => {
  const root = mkdtempSync(join(tmpdir(), "xpr-bridge-roots-"));
  t.after(() => rmSync(root, {recursive:true, force:true}));
  const repo = pathToFileURL(root + "/");
  const lib = join(root, "xupertv-lib/src");
  const current = "components/VideoPlayer/bridge/VideoBridgeFactory.brs";
  const old = "source/VideoBridgeFactory.brs";
  const file = (member, value) => {
    const path = join(lib, member);
    mkdirSync(dirname(path), {recursive:true});
    writeFileSync(path, value);
    return path;
  };
  mkdirSync(join(root, "xupertv-app/src"), {recursive:true});
  mkdirSync(lib, {recursive:true});
  const locate = () => videoBridgeFactory({repo, explicit:""});
  assert.throws(locate, /Missing Roku Bridge factory/);
  const prior = file(old, "prior");
  assert.equal(locate().member, old);
  assert.equal(readFileSync(locate().path, "utf8"), "prior");
  file(current, "current");
  assert.throws(locate, /Ambiguous Roku Bridge factory/);
  assert.throws(() => videoBridgeFactory({source:lib}), /Ambiguous Roku Bridge factory/);
  rmSync(prior);
  assert.equal(locate().member, current);
  assert.equal(readFileSync(videoBridgeFactory({source:lib}).path, "utf8"), "current");
});

test("Settings aliases resolve only one component layout", t => {
  const root = mkdtempSync(join(tmpdir(), "xpr-settings-roots-"));
  t.after(() => rmSync(root,{recursive:true,force:true}));
  const repo = pathToFileURL(root + "/");
  const lib = join(root,"xupertv-lib/src");
  mkdirSync(join(root,"xupertv-app/src"),{recursive:true});
  const file = member => {
    const path = join(lib,member);
    mkdirSync(dirname(path),{recursive:true});
    writeFileSync(path,member);
    return path;
  };
  const locate = member => rokuHarnessURL("roku:/" + member,repo,{explicit:""});
  for (const [old,current] of [
    ["components/SettingsScreen.xml","components/SettingsScreen/SettingsScreen.xml"],
    ["source/SettingsOptionNavigation.brs","components/SettingsScreen/SettingsOptionNavigation.brs"],
  ]) {
    const previous = file(old);
    assert.equal(readFileSync(locate(current),"utf8"),old);
    const next = file(current);
    assert.throws(()=>locate(old),/Ambiguous/);
    rmSync(previous);
    assert.equal(readFileSync(locate(old),"utf8"),current);
    assert.equal(readFileSync(next,"utf8"),current);
  }
});
