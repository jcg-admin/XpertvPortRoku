/** Verifica entrega de error del proxy con transporte y eventos sintéticos. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
const [source, brs] = process.argv.slice(2);
function extract(path, name) {
    const script = readFileSync(join(source, path), "utf8");
    const re = new RegExp(`^sub ${name}\\([^\\n]*\\n[\\s\\S]*?^end sub\\r?$`, "gm");
    const matches = [...script.matchAll(re)];
    assert.equal(matches.length, 1, name);
    return matches[0][0];
}
const dir = mkdtempSync(join(tmpdir(), "xpr-master-delivery-"));
try {
    const entry = join(dir, "Test.brs");
    writeFileSync(join(dir, "manifest"), "title=Proxy delivery model\nmajor_version=1\n");
    writeFileSync(entry, [
        extract("components/Tasks/ManifestProxy.brs", "ServeOne"),
        extract("components/LiveManifestTransport.brs", "OnProxyError"),
        extract("components/LiveManifestTransport.brs", "RetireProxyForVod"),
        ...["ManifestErrorDeliveryTests.brs", "check_value.brs"].map(
            name => readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"))
    ].join("\n"));
    const result = spawnSync(resolve(brs), ["-r", dir, entry], {encoding: "utf8", timeout: 15000});
    assert.ifError(result.error);
    assert.equal(result.status, 0, result.stderr);
    assert.equal(result.stderr, "");
    assert.equal([...result.stdout.matchAll(/^PASS \{/gm)].length, 10);
    assert.match(result.stdout, /FAILURES= 0\s*$/);
    process.stdout.write(result.stdout);
} finally {
    rmSync(dir, {recursive: true, force: true});
}
