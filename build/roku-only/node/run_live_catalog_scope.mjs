import {liveCatalogCacheFunctions} from "./live_catalog_cache_fixture.mjs";
/** Verifica propiedad del ámbito técnico en respuestas Live reales. */
import assert from "node:assert/strict";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source, brs] = process.argv.slice(2);
const home = readFileSync(join(source, "components/HomeScreen/HomeScreen.brs"), "utf8");
const portal = readFileSync(join(source, "source/PortalService/PortalSessionState.brs"), "utf8");
const owner = portal.match(/^function CurrentPortalCatalogContext[(][^\n]*[)][\s\S]*?^end function/m);
assert.ok(owner, "CurrentPortalCatalogContext");
const scope = home.match(/^function LiveCatalogRequestContextCurrent[(][^\n]*[)][\s\S]*?^end function/m);
assert.ok(scope, "LiveCatalogRequestContextCurrent");
const routines = ["OnItemsResp", "OnItemsError", "RetireCatalogItemTask", "OpenSeries"].map(name => {
    const match = home.match(new RegExp(`^sub ${name}\\([^\\n]*\\)[\\s\\S]*?^end sub`, "m"));
    assert.ok(match, name);
    return match[0];
});
const fixture = readFileSync(new URL("./LiveCatalogScopeFixture.brs", import.meta.url), "utf8");
const checks = readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8");
const dir = mkdtempSync(join(tmpdir(), "xpr-live-scope-"));
try {
    const program = join(dir, "probe.brs");
    const blocks=[owner[0], scope[0], ...routines, fixture, checks];
    writeFileSync(program, [...blocks,...liveCatalogCacheFunctions(source,blocks)].join("\n"));
    const result = runDirectedBrs(brs, ["-r", dir, program], {encoding:"utf8", timeout:15000});
    assert.ifError(result.error);
    assert.equal(result.status, 0, result.stderr);
    assert.equal(result.stderr, "");
    process.stdout.write(result.stdout);
    assert.equal((result.stdout.match(/^PASS \{/gm) ?? []).length, 13);
    assert.equal((result.stdout.match(/^FAIL \{/gm) ?? []).length, 0);
    // El dueño debe fijarse al crear la tarea y retirarse al cancelar.
    assert.match(home, /catalogContext\s*=\s*CurrentPortalCatalogContext\(\)/);
    assert.match(home, /m\.activeItemCatalogContext\s*=\s*invalid/);
} finally {
    rmSync(dir, {recursive:true, force:true});
}
