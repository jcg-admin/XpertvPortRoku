/** Comprueba la acción de búsqueda con el filtro persistente y su recuperación. */
import assert from "node:assert/strict";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source, brs, expected = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red","green"].includes(expected));
const home = readFileSync(join(source,"components/HomeScreen/HomeScreen.brs"),"utf8");
function routine(name) {
  const matches = [...home.matchAll(new RegExp("^(function|sub) " + name + "\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1\\b","gm"))];
  assert.equal(matches.length,1,name);
  return matches[0][0];
}
const stateView = readFileSync(join(source,"components/CatalogStateView/CatalogStateView.brs"),"utf8");
if (expected === "green") {
  assert.match(home,/searchCodecFiltered: nav\.id = "search" and CanRecoverFilteredSearch\(\)/);
  assert.match(stateView,/model\.searchCodecFiltered = true/);
  assert.match(stateView,/Presiona OK para cambiar el filtro global de códec a Todas/);
}
const blocks = ["Select_","ApplyVodFilter"].map(routine);
if (home.includes("function CanRecoverFilteredSearch(")) blocks.push(routine("CanRecoverFilteredSearch"));
if (home.includes("sub RecoverFilteredSearch(")) blocks.push(routine("RecoverFilteredSearch"));
const temp = mkdtempSync(join(tmpdir(),"xpr-search-codec-"));
try {
  let fixture = readFileSync(new URL("../../../tests/roku/SearchCodecRecoveryFixture.brs",import.meta.url),"utf8");
  if (expected === "red") {
    fixture = fixture.replace(/    m\.pageRequests = 0\n    m\.vodFilter = "hide_hevc"[\s\S]*?(?=    print "FAILURES=)/, "");
  }
  const checks = readFileSync(new URL("../../../tests/roku/check_value.brs",import.meta.url),"utf8");
  const program = join(temp,"Probe.brs");
  writeFileSync(program,[...blocks,fixture,checks].join("\n"));
  const result = runDirectedBrs(brs,["-r",temp,program],{encoding:"utf8",timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status,0,result.stderr);
  assert.equal(result.stderr,"");
  process.stdout.write(result.stdout);
  const failures = [...result.stdout.matchAll(/^FAIL /gm)].length;
  assert.equal(failures,expected === "red" ? 3 : 0);
  assert.match(result.stdout,new RegExp("FAILURES= " + failures + "\\s*$"));
} finally {
  rmSync(temp,{recursive:true,force:true});
}
