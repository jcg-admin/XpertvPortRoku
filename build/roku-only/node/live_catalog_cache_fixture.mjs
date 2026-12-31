/** Reúne funciones productivas requeridas por el contrato de caché Live. */
import { readFileSync } from "node:fs";
import { join } from "node:path";

export function liveCatalogCacheFunctions(source, blocks) {
    const tables = [
        ["components/HomeScreen/HomeScreen.brs", ["ReadLiveCatalogCacheEntry", "RememberLiveCatalogCacheEntry", "StoreCatalogCacheEntry","HasPlayableEpisodeId"]],
        ["components/HomeScreen/VodMetadataCache.brs", ["VodCacheMetadataRow","VodCacheMetadataScalar","VodCacheArtwork"]],
        ["source/ProtocolAndParentalControls.brs", ["HasVodSeasonRestrictionShape"]],
        ["source/WatchPersistence/WatchPersistenceContext.brs", ["IsWatchScope"]],
        ["source/ChannelUtilities.brs", ["SafeStr"]]
    ];
    if (blocks.join("\n").includes("ResolveLiveCatalogAdmission(")) {
        tables.push(["components/HomeScreen/HomeScreen.brs",["ResolveLiveCatalogAdmission","LiveCategoryArray"]]);
        tables.push(["source/VodCatalogPageData.brs",["CatalogRowLocalScopeAllowed"]]);
    }
    if (blocks.join("\n").includes("AdmitLiveCatalogRows(")) {
        tables.push(["components/HomeScreen/HomeScreen.brs",["AdmitLiveCatalogRows","LiveCategoryArray"]]);
        tables.push(["source/VodCatalogPageData.brs",["CatalogRowLocalScopeAllowed"]]);
    }
    if (!blocks.join("\n").includes("ReadLiveCatalogCacheEntry(") && !blocks.join("\n").includes("RememberLiveCatalogCacheEntry(")) return [];
    const extra = [];
    for (const [path,names] of tables) {
        const file = readFileSync(join(source,path),"utf8");
        for (const name of names) {
            const exists = new RegExp("^function " + name + "\\(", "im");
            if (exists.test([...blocks,...extra].join("\n"))) continue;
            const routine = file.match(new RegExp("^function " + name + "\\([^\\n]*\\)[\\s\\S]*?^end function","im"));
            if (!routine) throw new Error("Missing production fixture routine: " + name);
            extra.push(routine[0]);
        }
    }
    if (!/^function CurrentWatchScope\(/im.test([...blocks,...extra].join("\n"))) extra.push(`function CurrentWatchScope() as Dynamic
    if m.fixtureLiveScope <> invalid then return m.fixtureLiveScope
    return "v1:" + String(64,"a")
end function`);
    if (!/^function CurrentPortalCatalogContext\(/im.test([...blocks,...extra].join("\n"))) extra.push(`function CurrentPortalCatalogContext() as Dynamic
    if m.fixturePortalContextInvalid = true then return invalid
    return "fixture"
end function`);
    return extra;
}
