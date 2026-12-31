/** Extrae las fronteras de propiedad productivas para los arneses Live. */
import {readFileSync} from "node:fs";
import {join} from "node:path";

export function liveCatalogContextFunctions(source, blocks) {
    const home = readFileSync(join(source, "components/HomeScreen/HomeScreen.brs"), "utf8");
    const result = [];
    const contains = name => new RegExp("^\\s*(?:sub|function) " + name + "\\(", "im")
        .test([...blocks, ...result].join("\n"));
    if (!/^function LiveCatalogRequestContextCurrent\(/m.test(home)) return [];
    const names = ["LiveCatalogRequestContextCurrent", "RetireCatalogItemTask"];
    if ([...blocks].join("\n").includes("TakeLiveColumnsTask(")) names.push("TakeLiveColumnsTask");
    for (const name of names) {
        if (contains(name)) continue;
        const routine = home.match(new RegExp("^(sub|function) " + name +
            "\\([^\\n]*\\)[\\s\\S]*?^end \\1\\b", "im"));
        if (!routine) throw new Error("Missing production owner: " + name);
        result.push(routine[0]);
    }
    if (!contains("CurrentPortalCatalogContext")) {
        // Sólo el contexto del proveedor es simulado; los dueños son reales.
        result.push('function CurrentPortalCatalogContext() as Dynamic\n    if m.fixturePortalContextInvalid = true then return invalid\n    return "fixture"\nend function');
    }
    return result;
}

/** Incorpora la frontera real de búsqueda y simula sólo el proveedor. */
export function searchCatalogContextFunctions(source, blocks) {
    const body = blocks.join("\n");
    if (!body.includes("SearchViewContextChanged(") && !body.includes("CurrentPortalCatalogContext(")) return searchRequestOwnerFixture(blocks);
    const extra = searchRequestOwnerFixture(blocks);
    if (!/^function SearchViewContextChanged\(/m.test(body) && body.includes("SearchViewContextChanged(")) {
        const search = readFileSync(join(source,"components/HomeScreen/SearchCatalog.brs"),"utf8");
        const routine = search.match(/^function SearchViewContextChanged\([^\n]*\)[\s\S]*?^end function/m);
        if (!routine) throw new Error("Missing production search context");
        extra.push(routine[0]);
    }
    if (!/^function CurrentPortalCatalogContext\(/m.test(body)) {
        extra.push('function CurrentPortalCatalogContext() as Dynamic\n    return "fixture"\nend function');
    }
    return extra;
}

// Los arneses Home conservan un doble del propietario SearchScreen. El
// arnés específico de SearchScreen ejecuta su implementación y Task interno.
export function searchRequestOwnerFixture(blocks) {
    const body = blocks.join("\n");
    const parts = [];
    if (body.includes("CreateSearchRequestOwner(") && !/^function CreateSearchRequestOwner\(/m.test(body))
        parts.push('function CreateSearchRequestOwner(query as String, page as Integer, scope as Dynamic, context as Dynamic) as Dynamic\n    return Api_OpTask("search",{value:query,page:page})\nend function');
    if (body.includes("ReleaseSearchRequestOwner(") && !/^sub ReleaseSearchRequestOwner\(/m.test(body))
        parts.push('sub ReleaseSearchRequestOwner(owner as Object, completed = false as Boolean)\n    if not completed then owner.control="STOP"\nend sub');
    return parts;
}
