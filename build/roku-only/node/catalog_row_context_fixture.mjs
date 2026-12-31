/** Incorpora el contrato productivo de alcance a fixtures de consumidores extraídos. */
import assert from "node:assert/strict";
import {existsSync,readFileSync} from "node:fs";
import {join} from "node:path";
export function catalogRowContextSupport(source, parts) {
    const file=join(source,"source/VodCatalogPageData.brs");
    if (!existsSync(file)) return [];
    const body=readFileSync(file,"utf8");
    const actual=body.match(/^function VodCatalogRowContextAllowed\([^\n]*\n[\s\S]*?^end function/m);
    if (!actual || parts.some(part=>/^function VodCatalogRowContextAllowed\(/m.test(part))) return [];
    const support=[actual[0]];
    const local=body.match(/^function CatalogRowLocalScopeAllowed\([^\n]*\n[\s\S]*?^end function/m);
    if (local && !parts.some(part=>/^function CatalogRowLocalScopeAllowed\(/m.test(part))) support.push(local[0]);
    if (!parts.some(part=>/^function IsWatchScope\(/m.test(part))) {
        const scope=readFileSync(join(source,"source/WatchPersistence/WatchPersistenceContext.brs"),"utf8");
        const validator=scope.match(/^function IsWatchScope\([^\n]*\n[\s\S]*?^end function/m);
        assert.ok(validator,"IsWatchScope");
        support.push(validator[0]);
    }
    return support;
}
