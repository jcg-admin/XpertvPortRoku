/** Verifica entrega de error del proxy con transporte y eventos sintéticos. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
const [source, brs, phase = 'green'] = process.argv.slice(2);
function extract(path, name, kind = "sub") {
    const script = readFileSync(join(source, path), "utf8");
    const re = new RegExp(`^${kind} ${name}\\([^\\n]*\\n[\\s\\S]*?^end ${kind}\\r?$`, "gm");
    const matches = [...script.matchAll(re)];
    assert.equal(matches.length, 1, name);
    return matches[0][0];
}
const dir = mkdtempSync(join(tmpdir(), "xpr-master-delivery-"));
try {
    const entry = join(dir, "Test.brs");
    writeFileSync(join(dir, "manifest"), "title=Proxy delivery model\nmajor_version=1\n");
    writeFileSync(entry, [
        extract("components/VideoPlayer/VideoPlayer.brs", "StreamFormatForUrl", "function"),
        `function CheckDashStartup() as Boolean\nreturn ${phase === "dash"}\nend function`,
        extract("components/VideoPlayer/hls/ManifestProxy.brs", "ServeOne"),
        extract("components/VideoPlayer/hls/LiveManifestTransport.brs", "StartLive")
            .replace('createObject("roSGNode", "ManifestProxy")', "MakeFixtureProxy()"),
        `function CheckProxyStartup() as Boolean\nreturn ${phase.startsWith("startup-")}\nend function`,
        extract("components/VideoPlayer/hls/LiveManifestTransport.brs", "OnProxyError"),
        extract("components/VideoPlayer/hls/LiveManifestTransport.brs", "RetireProxyForVod"),
        ...["ManifestErrorDeliveryTests.brs", "check_value.brs"].map(
            name => readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"))
    ].join("\n"));
    const result = spawnSync(resolve(brs), ["-r", dir, entry], {encoding: "utf8", timeout: 15000});
    assert.ifError(result.error);
    assert.equal(result.status, 0, result.stderr);
    assert.equal(result.stderr, "");
    process.stdout.write(result.stdout);
    const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(match => match[1]);
    const relative = phase === "red-relative" ? ["FAIL", "FAIL", "FAIL", "PASS"] : Array(4).fill("PASS");
    const startup = phase.startsWith("startup-")
        ? [...Array(2).fill(phase === "startup-red" ? "FAIL" : "PASS"), "PASS"] : [];
    assert.deepEqual(outcomes, [...Array(10).fill("PASS"), ...relative, ...startup, ...(phase === "dash" ? ["PASS"] : [])]);
    assert.match(result.stdout, new RegExp(`FAILURES= ${phase === "red-relative" ? 3 : phase === "startup-red" ? 2 : 0}\\s*$`));
} finally {
    rmSync(dir, {recursive: true, force: true});
}
