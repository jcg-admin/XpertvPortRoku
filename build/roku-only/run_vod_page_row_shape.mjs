/** Reproduce los callbacks productivos de categoría con eventos simulados. */
import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {dirname,join,resolve} from "node:path";

const [brs, source, phase="green"] = process.argv.slice(2);
assert.ok(["red","green","initial-red"].includes(phase));
const app = readFileSync(source, "utf8");
const routines = ["OnVodPageResp"];
if (app.includes("sub FinishVodPageFailure(")) routines.push("FinishVodPageFailure");
const bodies = routines.map(name => {
  const match = app.match(new RegExp("^sub " + name + "\\([^\\n]*\\)[\\s\\S]*?^end sub", "im"));
  assert.ok(match, name);
  return match[0];
});
if (app.includes("MergeVodPageRows(") || app.includes("ResolveVodPageAdmission(")) {
  bodies.push(readFileSync(join(dirname(source), "../source/VodCatalogPageData.brs"), "utf8"));
}
const tests = new URL("../../tests/roku/", import.meta.url);
const temp = mkdtempSync(join(tmpdir(), "xpr-live-category-"));
try {
  writeFileSync(join(temp,"manifest"),"title=Category probe\nmajor_version=1\n");
  const script = join(temp,"probe.brs");
  writeFileSync(script,[...bodies, `function IncludeFirstPageCases() as Boolean\nreturn ${phase !== "red"}\nend function\nfunction IncludePageRetryCase() as Boolean\nreturn ${phase === "green"}\nend function`, readFileSync(new URL("VodPageDedupFixture.brs", tests), "utf8").split("sub Main()")[0],
    ...["VodPageRowShapeFixture.brs", "check_value.brs"]
      .map(name => readFileSync(new URL(name,tests), "utf8"))].join("\n"));
  const outcome = spawnSync(resolve(brs),["-r",temp,script],{encoding:"utf8",timeout:15000});
  assert.equal(outcome.status,0,outcome.stderr);
  assert.equal(outcome.stderr,"");
  console.log(outcome.stdout.trim());
  const actual = [...outcome.stdout.matchAll(/^(PASS|FAIL) /gm)].map(row=>row[1]);
  const expected = phase === "red" ? ["FAIL", "FAIL", "PASS", "FAIL"] : phase === "initial-red" ? [...Array(4).fill("PASS"), "FAIL", "PASS"] : Array(6).fill("PASS");
  assert.deepEqual(actual, expected);
} finally {
  rmSync(temp,{recursive:true,force:true});
}
