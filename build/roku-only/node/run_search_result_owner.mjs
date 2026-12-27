/** Ejecuta el callback real con nodos sintéticos; no abre conexiones. */
import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {dirname, join, resolve} from "node:path";

const [interpreter, path, phase] = process.argv.slice(2);
assert.ok(["red", "green"].includes(phase));
let source = readFileSync(path, "utf8");
if (!/^sub RetireSearchTask\(/mi.test(source) && phase === "green") {
  source += "\n" + readFileSync(join(dirname(path), "SearchCatalog.brs"), "utf8");
}
const nodes = [...source.matchAll(/^(?:sub|function) (?:OnSearchResp|OnSearchErr|TakeOwnedSearchTask|AppendSearchRows|IsLocked)\([^\r\n]*\)[\s\S]*?^end (?:sub|function)/gm)];
assert.equal(nodes.length, phase === "green" ? 5 : 4);
const utilities = readFileSync(join(dirname(path), "../source/ChannelUtilities.brs"), "utf8");
const stringify = utilities.match(/^function SafeStr\([^\r\n]*\)[\s\S]*?^end function/gm);
assert.equal(stringify?.length, 1);
const lab = mkdtempSync(join(tmpdir(), "xpr-search-result-"));
try {
  const fixtureRoot = new URL("../../../tests/roku/", import.meta.url);
  writeFileSync(join(lab, "manifest"), "title=Search response ownership\nmajor_version=1\n");
  const entry = join(lab, "Test.brs");
  writeFileSync(entry, [...nodes.map((node) => node[0]), ...stringify, ...["SearchResultOwnerTests.brs", "check_value.brs"]
    .map((name) => readFileSync(new URL(name, fixtureRoot), "utf8"))].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", lab, entry], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  const rows = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((m) => m[1]);
  assert.equal(rows.length, 20);
  assert.equal(rows.filter((m) => m === "FAIL").length, phase === "red" ? 2 : 0);
} finally {
  rmSync(lab, {recursive:true, force:true});
}
