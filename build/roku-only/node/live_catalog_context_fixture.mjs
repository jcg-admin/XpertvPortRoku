/** Extrae las fronteras de propiedad productivas para los arneses Live. */
import {readFileSync} from "node:fs";
import {join} from "node:path";

export function liveCatalogContextFunctions(source, blocks) {
    const home = readFileSync(join(source, "components/HomeScreen/HomeScreen.brs"), "utf8");
    const result = [];
    const contains = name => new RegExp("^\\s*(?:sub|function) " + name + "\\(", "im")
        .test([...blocks, ...result].join("\n"));
    if (!/^function LiveCatalogRequestContextCurrent\(/m.test(home)) return [];
    for (const name of ["LiveCatalogRequestContextCurrent", "RetireCatalogItemTask"]) {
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
