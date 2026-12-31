import {liveCatalogContextFunctions} from "./live_catalog_context_fixture.mjs";
import {liveCatalogCacheFunctions} from "./live_catalog_cache_fixture.mjs";
import assert from "node:assert/strict";
import { readFileSync, mkdtempSync, writeFileSync, rmSync, statSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { runDirectedBrs } from "./directed_brs.mjs";
const [source, interpreter, phase] = process.argv.slice(2);
assert.ok(["red", "green","privacy-red","provider-red"].includes(phase));
const home = statSync(source).isDirectory() ? join(source, "components/HomeScreen/HomeScreen.brs") : source;
const code = readFileSync(home, "utf8");
const parts = ["OnItemsResp", "LiveCategoryArray", "StoreCatalogCacheEntry"].map(name =>
    code.match(new RegExp("^(sub|function) " + name + "\\([^\\n]*\\)[\\s\\S]*?^end \\1", "m"))?.[0]).filter(Boolean);
assert.ok(parts.length >= 2);
const portal = readFileSync(join(source,"source/PortalService/PortalSessionState.brs"),"utf8");
parts.push(portal.match(/^function CurrentPortalCatalogContext\([^\n]*\)[\s\S]*?^end function/m)[0]);
parts.push(`function IncludeProviderCache() as Boolean\nreturn ${phase === "green" || phase === "provider-red"}\nend function`);
for (const path of ["./CatalogCacheFixture.brs", "../../../tests/roku/check_value.brs"]) {
    parts.push(readFileSync(new URL(path, import.meta.url), "utf8"));
}
const dir = mkdtempSync(join(tmpdir(), "xpr-catalog-cache-"));
try {
    parts.push(...liveCatalogCacheFunctions(source,parts));
    parts.push(...liveCatalogContextFunctions(source,parts));
    const program = join(dir, "probe.brs");
    writeFileSync(program, parts.join("\n"));
    const result = runDirectedBrs(interpreter, ["-r",dir,program], { encoding:"utf8", timeout:15000 });
    assert.ifError(result.error);
    assert.equal(result.status, 0, result.stderr);
    assert.equal(result.stderr, "");
    process.stdout.write(result.stdout);
    const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(m => m[1]);
    assert.deepEqual(outcomes, phase === "red" ? ["FAIL","FAIL","FAIL","PASS","FAIL","PASS","PASS"] : phase === "privacy-red" ? [...Array(7).fill("PASS"),"FAIL","PASS"] : phase === "provider-red" ? [...Array(9).fill("PASS"),"PASS","PASS","FAIL","FAIL","PASS","PASS","FAIL","FAIL","FAIL","FAIL","FAIL","PASS"] : Array(21).fill("PASS"));
} finally {
    rmSync(dir, {recursive:true, force:true});
}
