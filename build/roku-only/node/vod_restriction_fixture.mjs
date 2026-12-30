/** Extrae una única definición productiva, incluso al reproducir cortes previos. */
import assert from "node:assert/strict";

export function restrictionShape(shared, historicalHome, optional = false) {
    const definition = /^function HasVodSeasonRestrictionShape\([^\r\n]*\)[\s\S]*?^end function\b/gmi;
    const sharedDefinitions = [...shared.matchAll(definition)];
    const historicalDefinitions = [...historicalHome.matchAll(definition)];
    const definitions = [...sharedDefinitions, ...historicalDefinitions];
    if (optional && definitions.length === 0) return "";
    assert.equal(definitions.length, 1, "Expected one production restriction validator");
    return definitions[0][0];
}
