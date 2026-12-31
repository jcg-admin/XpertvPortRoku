import {searchRequestOwnerFixture} from "./node/live_catalog_context_fixture.mjs";
/** Ejecuta callbacks productivos con eventos y foco simulados, sin Roku. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";
const [brs, source, phase = "green"] = process.argv.slice(2);
assert.ok(["green", "red", "preview-red", "blank-red", "columns-owner-red"].includes(phase));
let app = readFileSync(source, "utf8");
if (!/^sub RetireSearchTask\(/mi.test(app)) {
  app += "\n" + readFileSync(join(dirname(source), "SearchCatalog.brs"), "utf8");
}
const code = ["EnterContent", "SetSection", "OnSearchClosed", "RetireSearchTask", ...(app.includes("sub CommitSearchDialogTerm(") ? ["CommitSearchDialogTerm"] : []), ...(phase !== "red" ? ["RetireCatalogItemTask"] : [])].map((name) => {
  const match = app.match(new RegExp("^sub " + name + "\\([^\\n]*\\)[\\s\\S]*?^end sub", "im"));
  assert.ok(match, name);
  return match[0];
});
if (app.includes("sub SuspendCatalogForSettings(")) {
  for (const name of ["SuspendCatalogForSettings", "IsVodSection", "SetGridError"]) {
    const match = app.match(new RegExp("^(sub|function) " + name + "\\([^\\n]*\\)[\\s\\S]*?^end \\1", "im"));
    assert.ok(match, name);
    code.push(match[0]);
  }
}
const settingsOwner = app.match(/^function ResolveHomeSignalOwner\([^\n]*\)[\s\S]*?^end function/im);
if (settingsOwner) code.push(settingsOwner[0]);
const base = new URL("../../tests/roku/", import.meta.url);
const work = mkdtempSync(join(tmpdir(), "xpr-search-focus-"));
try {
  writeFileSync(join(work, "manifest"), "title=Search focus probe\nmajor_version=1\n");
  const script = join(work, "probe.brs");
  const checkColumns = ["green", "columns-owner-red"].includes(phase);
  writeFileSync(script, [...code, ...searchRequestOwnerFixture(code), `function IncludeColumnsOwnerCase() as Boolean\nreturn ${checkColumns}\nend function`, `function IncludeBlankQueryCase() as Boolean\nreturn ${["blank-red", "green", "columns-owner-red"].includes(phase)}\nend function`, `function IncludeLivePreviewCases() as Boolean\nreturn ${phase !== "red"}\nend function`, ...["CatalogRailFixture.brs", "check_value.brs"].map(
    (name) => readFileSync(new URL(name, base), "utf8"))].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", work, script], {encoding:"utf8", timeout:15000});
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  const observed = [...result.stdout.matchAll(/^(PASS|FAIL) /gm)].map((row) => row[1]);
  console.log(result.stdout.trim());
  const expected = phase === "red"
    ? ["FAIL", "PASS", "PASS", "FAIL", "PASS", "PASS", "FAIL", "PASS"]
    : [...Array(10).fill("PASS"), phase === "preview-red" ? "FAIL" : "PASS"];
  if (phase === "blank-red" || checkColumns) expected.push(phase === "blank-red" ? "FAIL" : "PASS");
  if (checkColumns) expected.push("PASS", phase === "columns-owner-red" ? "FAIL" : "PASS");
  assert.deepEqual(observed, expected);
} finally {
  rmSync(work, {recursive:true,force:true});
}
