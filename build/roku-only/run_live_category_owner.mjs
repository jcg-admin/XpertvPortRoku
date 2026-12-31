import {liveCatalogContextFunctions} from "./node/live_catalog_context_fixture.mjs";
import {liveCatalogCacheFunctions} from "./node/live_catalog_cache_fixture.mjs";
import {dirname} from "node:path";
/** Reproduce los callbacks productivos de categoría con eventos simulados. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./node/directed_brs.mjs";
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";

const [brs, source, phase="green"] = process.argv.slice(2);
assert.ok(["red","local-red","green","recovery-red","start-red", "startup-malformed-red", "empty-envelope-red", "startup-task-red", "empty-cache-green"].includes(phase));
const app = readFileSync(source, "utf8");
const routines = ["OnItemsResp", "LoadItemsForCurrentCategory"];
if (/^    RetireCatalogItemTask\(\)/m.test(app.match(/^sub LoadItemsForCurrentCategory\([^\n]*\)[\s\S]*?^end sub/m)?.[0] ?? "")) {
  routines.push("RetireCatalogItemTask");
}
const bodies = routines.map(name => {
  const match = app.match(new RegExp("^sub " + name + "\\([^\\n]*\\)[\\s\\S]*?^end sub", "im"));
  assert.ok(match, name);
  return match[0];
});
const shape = app.match(/^function LiveCategoryArray\([^\r\n]*\)[\s\S]*?^end function/m);
if (shape) bodies.push(shape[0]);
const cachePolicy = app.match(/^function StoreCatalogCacheEntry\([^\r\n]*\)[\s\S]*?^end function/m);
if (cachePolicy) bodies.push(cachePolicy[0]);
const tests = new URL("../../tests/roku/", import.meta.url);
const temp = mkdtempSync(join(tmpdir(), "xpr-live-category-"));
try {
  writeFileSync(join(temp,"manifest"),"title=Category probe\nmajor_version=1\n");
  const script = join(temp,"probe.brs");
  const emptyCache = phase === "empty-cache-green";
  const checkRecovery = emptyCache || ["startup-task-red", "empty-envelope-red", "recovery-red", "start-red", "green", "startup-malformed-red"].includes(phase);
  const checkStart = emptyCache || ["startup-task-red", "empty-envelope-red", "start-red", "green", "startup-malformed-red"].includes(phase);
  const checkStartup = emptyCache || ["startup-task-red", "empty-envelope-red", "startup-malformed-red", "green"].includes(phase);
  const checkEnvelope = emptyCache || ["startup-task-red", "empty-envelope-red", "green"].includes(phase);
  const checkStartupTask = emptyCache || ["startup-task-red", "green"].includes(phase);
  const fixtureBlocks=[...bodies, `function IncludeEmptyCacheCase() as Boolean\nreturn ${emptyCache}\nend function`, `function IncludeStartupTaskCase() as Boolean\nreturn ${checkStartupTask}\nend function`, `function IncludeEmptyEnvelopeCase() as Boolean\nreturn ${checkEnvelope}\nend function`, `function IncludeStartupMalformedCase() as Boolean\nreturn ${checkStartup}\nend function`, `function CheckUnavailableStart() as Boolean\nreturn ${checkStart}\nend function`, `function CheckMalformedRecovery() as Boolean\nreturn ${checkRecovery}\nend function`, ...["LiveCategoryOwnerFixture.brs","check_value.brs"]
    .map(name=>readFileSync(new URL(name,tests),"utf8"))];
  const sourceRoot=join(dirname(source),"../..");
  // El contexto de propiedad se extrae de producción; el fixture simula
  // únicamente los datos del proveedor y su cambio de configuración.
  if (app.includes("CurrentPortalCatalogContext()")) {
    const portal=readFileSync(join(sourceRoot,"source/PortalService/PortalSessionState.brs"),"utf8");
    const context=portal.match(/^function CurrentPortalCatalogContext\([^\n]*\)[\s\S]*?^end function/m);
    assert.ok(context,"CurrentPortalCatalogContext");
    fixtureBlocks.push(context[0]);
  } else {
    // Los RED históricos preceden este contrato; el campo sólo se asigna
    // en el fixture y ninguna rutina de producción de esos cortes lo usa.
    assert.ok(!["green","empty-cache-green"].includes(phase),"Missing current provider scope contract");
    fixtureBlocks.push('function CurrentPortalCatalogContext() as Dynamic\nreturn "fixture-historical"\nend function');
  }
  fixtureBlocks.push(...liveCatalogCacheFunctions(sourceRoot,fixtureBlocks));
  fixtureBlocks.push(...liveCatalogContextFunctions(sourceRoot,fixtureBlocks));
  writeFileSync(script,fixtureBlocks.join("\n"));
  const outcome = runDirectedBrs(brs,["-r",temp,script],{encoding:"utf8",timeout:15000});
  assert.equal(outcome.status,0,outcome.stderr);
  assert.equal(outcome.stderr,"");
  console.log(outcome.stdout.trim());
  const actual = [...outcome.stdout.matchAll(/^(PASS|FAIL) /gm)].map(row=>row[1]);
  const expected = Array(7).fill("PASS");
  const local = checkRecovery ? Array(6).fill("PASS") : ["PASS","PASS","FAIL","FAIL","FAIL","FAIL"];
  const recovery = checkRecovery ? [phase === "recovery-red" ? "FAIL" : "PASS", "PASS"] : [];
  const start = checkStart ? phase === "start-red" ? ["FAIL", "FAIL", "PASS"] : Array(3).fill("PASS") : [];
  const startup = checkStartup ? [phase === "startup-malformed-red" ? "FAIL" : "PASS"] : [];
  const envelope = checkEnvelope ? [phase === "empty-envelope-red" ? "FAIL" : "PASS", "PASS"] : [];
  const startupTask = checkStartupTask ? Array(2).fill(phase === "startup-task-red" ? "FAIL" : "PASS") : [];
  assert.deepEqual(actual, [...expected, ...local, ...local, ...recovery, ...start, ...startup, ...envelope, ...startupTask, ...(emptyCache ? Array(4).fill("PASS") : [])]);
} finally {
  rmSync(temp,{recursive:true,force:true});
}
