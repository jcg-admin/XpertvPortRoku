import {liveCatalogCacheFunctions} from "./live_catalog_cache_fixture.mjs";
/** Caracterización de acceso al catálogo y negociación por episodio. */
import {restrictionShape} from "./vod_restriction_fixture.mjs";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs] = process.argv.slice(2);
function methods(file, names) {
    const text = readFileSync(join(source, file), "utf8");
    return names.map((name) => {
        const matches = [...text.matchAll(new RegExp(
            `^(sub|function) ${name}\\([^\\n]*\\n[\\s\\S]*?^end \\1\\r?$`, "gmi"))];
        assert.equal(matches.length, 1, name);
        return matches[0][0];
    });
}
const home = methods("components/HomeScreen/HomeScreen.brs", ["LoadCategoriesForSection", "IsVodSection", "OpenItem"]);
const helpers = home.join("\n").includes("CanPlayVod(") ? ["SafeStr", "CanPlayVod"] : ["SafeStr"];
const parts = [...home, restrictionShape(readFileSync(join(source,"source/ProtocolAndParentalControls.brs"),"utf8"),readFileSync(join(source,"components/HomeScreen/HomeScreen.brs"),"utf8")), ...methods("source/ChannelUtilities.brs", helpers),
    ...methods("source/VisualTheme.brs", ["Tern"]),
    ...methods("source/HardwareCapabilities.brs", ["Hardware_CodecSupported"])];
for (const file of ["VodCatalogAccessTests.brs", "check_value.brs"]) {
    parts.push(readFileSync(new URL("../../../tests/roku/" + file, import.meta.url), "utf8"));
}
const dir = mkdtempSync(join(tmpdir(), "xpr-vod-catalog-"));
try {
    const probe = join(dir, "probe.brs");
    writeFileSync(join(dir, "manifest"), "title=Catalog access model\nmajor_version=1\n");
    writeFileSync(probe, [...parts,...liveCatalogCacheFunctions(source,parts)].join("\n"));
    const result = spawnSync(resolve(brs), ["-r", dir, probe], { encoding: "utf8", timeout: 15000 });
    assert.ifError(result.error);
    assert.equal(result.status, 0, result.stderr);
    assert.equal(result.stderr, "");
    process.stdout.write(result.stdout);
    const cases = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((r) => r[1]);
    assert.deepEqual(cases, Array(9).fill("PASS"));
    assert.match(result.stdout, /FAILURES= 0\s*$/);
} finally {
    rmSync(dir, { recursive: true, force: true });
}
