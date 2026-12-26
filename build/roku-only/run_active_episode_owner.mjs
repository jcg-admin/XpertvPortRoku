/** Reproduce los callbacks productivos de categoría con eventos simulados. */
import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join,resolve} from "node:path";

const [brs, source, phase="green"] = process.argv.slice(2);
assert.ok(["red","green"].includes(phase));
const app = readFileSync(source, "utf8");
const bodies = ["OnEpisodesResp", "OnItemsError"].map(name => {
  const match = app.match(new RegExp("^sub " + name + "\\([^\\n]*\\)[\\s\\S]*?^end sub", "im"));
  assert.ok(match, name);
  return match[0];
});
const tests = new URL("../../tests/roku/", import.meta.url);
const temp = mkdtempSync(join(tmpdir(), "xpr-live-category-"));
try {
  writeFileSync(join(temp,"manifest"),"title=Category probe\nmajor_version=1\n");
  const script = join(temp,"probe.brs");
  writeFileSync(script,[...bodies, ...["active_episode_owner_fixture.brs","check_value.brs"]
    .map(name=>readFileSync(new URL(name,tests),"utf8"))].join("\n"));
  const outcome = spawnSync(resolve(brs),["-r",temp,script],{encoding:"utf8",timeout:15000});
  assert.equal(outcome.status,0,outcome.stderr);
  assert.equal(outcome.stderr,"");
  console.log(outcome.stdout.trim());
  const actual = [...outcome.stdout.matchAll(/^(PASS|FAIL) /gm)].map(row=>row[1]);
  assert.deepEqual(actual, phase === "red" ? ["PASS", "FAIL", "PASS", "FAIL", "FAIL"] : Array(5).fill("PASS"));
} finally {
  rmSync(temp,{recursive:true,force:true});
}
