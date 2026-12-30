/** Selecciona un miembro Portal de un único layout de fuentes conocido. */
import {existsSync, readFileSync} from "node:fs";
import {join} from "node:path";
import assert from "node:assert/strict";

export function readPortalSource(root, name) {
    const historical = name === "PortalRequestTask.brs"
        ? "components/portal/" : "source/";
    const current = ["PortalSessionState.brs", "PortalIdentityHelpers.brs"].includes(name)
        ? "source/PortalService/" : "components/PortalService/";
    const paths = [current + name, historical + name]
        .map(member => join(root, member)).filter(existsSync);
    assert.equal(paths.length, 1, "Missing or ambiguous Portal member: " + name);
    return readFileSync(paths[0], "utf8");
}
