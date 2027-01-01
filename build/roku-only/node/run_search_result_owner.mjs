import {searchCatalogContextFunctions} from "./live_catalog_context_fixture.mjs";
/** Ejecuta el callback real con nodos sintéticos; no abre conexiones. */
import {restrictionShape} from "./vod_restriction_fixture.mjs";
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {basename, dirname, join, resolve} from "node:path";

const [interpreter, path, phase] = process.argv.slice(2);
assert.ok(["red", "retry-red", "dedup-red", "green", "nested-id-red", "nested-id-green", "partial-group-green", "observer-red", "observer-green", "restriction-shape-green", "blocked-first-page", "partial-growth", "blocked-later-page-red", "blocked-later-page-green", "retirement-red", "retirement-green","openable-id-red","openable-id-green","admission-boundary-red","admission-boundary-green","search-envelope-green"].includes(phase));
const searchEnvelope = phase === "search-envelope-green";
const admissionBoundary = phase.startsWith("admission-boundary-");
const laterPageCase = phase.startsWith("blocked-later-page-");
const retirementCase = phase.startsWith("retirement-");
const observerCase = ["observer-red", "observer-green"].includes(phase);
const componentDirectory = dirname(resolve(path));
// Usa la misma raíz pkg que el HomeScreen explícito, incluso en un árbol combinado.
const componentsDirectory = basename(componentDirectory) === "HomeScreen"
  ? dirname(componentDirectory)
  : componentDirectory;
assert.equal(basename(componentsDirectory), "components", "Expected a Roku HomeScreen source path");
const sharedSourceDirectory = join(dirname(componentsDirectory), "source");
let source = readFileSync(path, "utf8");
if (!/^sub RetireSearchTask\(/mi.test(source) && phase !== "red") {
  source += "\n" + readFileSync(join(dirname(path), "SearchCatalog.brs"), "utf8");
}
const nodes = [...source.matchAll(/^(?:sub|function) (?:OnSearchResp|OnSearchErr|TakeOwnedSearchTask|AppendSearchRows|IsLocked)\([^\r\n]*\)[\s\S]*?^end (?:sub|function)/gm)];
assert.equal(nodes.length, phase === "red" ? 4 : 5);
const retryNames = ["Select_", "RunSearch", "RetireSearchTask"];
if (phase !== "red") {
  for (const name of retryNames) {
    const matches = [...source.matchAll(new RegExp("^sub " + name + "\\([^\\r\\n]*\\)[\\s\\S]*?^end sub", "gm"))];
    assert.equal(matches.length, 1, name);
    nodes.push(matches[0]);
  }
}
for (const name of ["ResolveSearchPageAdmission", "LoadSearchPage", "FinishSearchPageFailure", "MergeSearchPageRows", "SearchRowKey", "RequestMoreSearchResults", "SearchPageNotice"]) {
  const implementation = source.match(new RegExp(
    "^(sub|function) " + name + "\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1\\b", "m"));
  if (implementation) nodes.push(implementation);
}
if (nodes.some(node => node[0].includes("HasPlayableEpisodeId(row.contentId)"))) {
  for (const [name, content] of [["HasPlayableEpisodeId", source],["WatchContextId", readFileSync(join(sharedSourceDirectory,"WatchPersistence/WatchPersistenceContext.brs"),"utf8")],["IsWatchScope", readFileSync(join(sharedSourceDirectory,"WatchPersistence/WatchPersistenceContext.brs"),"utf8")]]) {
    const match = content.match(new RegExp("^(function) " + name + "\\([^\\r\\n]*\\)[\\s\\S]*?^end function", "m"));
    assert.ok(match,name);
    nodes.push(match);
  }
}
if (phase === "admission-boundary-green") {
  const admission=nodes.find(node=>node[0].startsWith("function ResolveSearchPageAdmission("))?.[0];
  const callback=nodes.find(node=>node[0].startsWith("sub OnSearchResp("))?.[0];
  assert.ok(admission && callback);
  assert.doesNotMatch(admission,/\bm\.|RenderGrid\(|ApplyVodFilter\(|FinishSearchPageFailure\(/);
  assert.match(callback,/ResolveSearchPageAdmission\(/);
  assert.doesNotMatch(callback,/\.resourceResult|\.seriesResult|MergeSearchPageRows\(|AppendSearchRows\(/);
}
const shape = restrictionShape(readFileSync(join(sharedSourceDirectory,"ProtocolAndParentalControls.brs"),"utf8"),source,true);
if (shape) nodes.push([shape]);
const utilities = readFileSync(join(sharedSourceDirectory, "ChannelUtilities.brs"), "utf8");
const stringify = utilities.match(/^function SafeStr\([^\r\n]*\)[\s\S]*?^end function/gm);
assert.equal(stringify?.length, 1);
const lab = mkdtempSync(join(tmpdir(), "xpr-search-result-"));
try {
  const support = nodes.some((node) => node[0].includes("MergeVodPageRows(")) ?
    [readFileSync(join(sharedSourceDirectory, "VodCatalogPageData.brs"), "utf8")] : [];
  const fixtureRoot = new URL("../../../tests/roku/", import.meta.url);
  writeFileSync(join(lab, "manifest"), "title=Search response ownership\nmajor_version=1\n");
  const entry = join(lab, "Test.brs");
  writeFileSync(entry, [...nodes.map((node) => node[0]), ...searchCatalogContextFunctions(dirname(componentsDirectory),nodes.map(node=>node[0])), ...stringify, ...support, `function IncludeSearchEnvelope() as Boolean\nreturn ${searchEnvelope}\nend function`, `function IncludeOpenableIdentity() as Boolean\nreturn ${phase.startsWith("openable-id-")}\nend function`, `function IncludeAdmissionBoundary() as Boolean\nreturn ${admissionBoundary}\nend function`, ...["SearchResultOwnerTests.brs", "check_value.brs"]
    .map((name) => {
      let fixture = readFileSync(new URL(name, fixtureRoot), "utf8");
      if (phase !== "restriction-shape-green") fixture = fixture.replace("    CheckRestrictionShapeDuringPaging()\n", "");
      if (phase !== "partial-growth") fixture = fixture.replace("    CheckPartialSearchGrowth()\n", "");
      if (!retirementCase) fixture = fixture.replace("    CheckSearchObserverRetirement()\n", "");
      if (!laterPageCase) fixture = fixture.replace("    CheckBlockedLaterPageContinuation()\n", "");
      if (phase !== "blocked-first-page") fixture = fixture.replace("    CheckBlockedFirstPageContinuation()\n", "");
      if (!observerCase) fixture = fixture.replace("    CheckSearchObserverFailure()\n", "");
      if (phase !== "partial-group-green") fixture = fixture.replace("    CheckPartialSearchGroups()\n", "").replace("    CheckFirstPagePartialRecovery()\n", "").replace("    CheckRetiredFirstPageRecovery()\n", "");
      if (!phase.startsWith("nested-id-")) fixture = fixture.replace("    CheckMalformedSearchIdentities()\n", "");
      if (phase === "red" || phase === "retry-red") {
        fixture = fixture.replace(/    ConfigureFixture\("search"\)\n    OnSearchResp\(ResultEvent\(m.searchTask, "duplicate_hits"\)\)[\s\S]*?(?=    print "FAILURES=")/, "");
      }
      return phase === "red" ? fixture.replace(/    ConfigureFixture\("search"\)\n    OnSearchResp\(ResultEvent\(m.searchTask, "bad_groups"\)\)[\s\S]*?    CheckSearchRetry\(\)/, "") : fixture;
    })].join("\n"));
  const result = runDirectedBrs(interpreter, ["-r", lab, entry], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  const rows = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((m) => m[1]);
  assert.match(result.stdout, new RegExp("^FAILURES=\\s*" + rows.filter((row) => row === "FAIL").length + "\\s*$", "m"));
  if (phase === "red") {
    assert.equal(rows.length, 20);
    assert.equal(rows.filter((m) => m === "FAIL").length, 2);
  } else if (searchEnvelope) {
    assert.deepEqual(rows,Array(43).fill("PASS"));
  } else if (admissionBoundary) {
    assert.deepEqual(rows,[...Array(35).fill("PASS"),...(phase.endsWith("-red")?["FAIL","FAIL","PASS","FAIL","PASS","PASS","FAIL","PASS","PASS","PASS","PASS"]:Array(11).fill("PASS"))]);
  } else if (phase.startsWith("openable-id-")) {
    assert.deepEqual(rows,[...Array(35).fill("PASS"),...Array(3).fill(phase.endsWith("-red")?"FAIL":"PASS")]);
  } else if (retirementCase) {
    assert.deepEqual(rows, [...Array(35).fill("PASS"), ...(phase.endsWith("-red") ? ["FAIL", "PASS", "PASS", "FAIL", "FAIL", "FAIL"] : Array(6).fill("PASS"))]);
  } else if (laterPageCase) {
    assert.deepEqual(rows, [...Array(36).fill("PASS"), ...Array(4).fill(phase.endsWith("-red") ? "FAIL" : "PASS")]);
  } else {
    assert.deepEqual(rows, observerCase ? [...Array(35).fill("PASS"), ...Array(8).fill(phase === "observer-red" ? "FAIL" : "PASS")] : phase === "retry-red" ?
      [...Array(28).fill("PASS"), "FAIL", "PASS", "FAIL", "FAIL", "PASS"] : phase === "dedup-red" ? [...Array(33).fill("PASS"), "FAIL", "FAIL"] : phase === "nested-id-red" ? [...Array(35).fill("PASS"), "FAIL", "FAIL", "PASS"] :
        Array(phase === "partial-growth" ? 41 : phase === "blocked-first-page" ? 40 : phase === "partial-group-green" ? 55 : phase === "nested-id-green" ? 38 : phase === "restriction-shape-green" ? 37 : 35).fill("PASS"));
  }
} finally {
  rmSync(lab, {recursive:true, force:true});
}
