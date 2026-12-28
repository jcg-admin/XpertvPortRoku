import {rokuHarnessURL} from "./roku_harness_source.mjs";
/** Prueba los consumidores productivos sin abrir sockets. */
import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";
const [interpreter, phase] = process.argv.slice(2);
assert.ok(["before", "after"].includes(phase));
const root = new URL("../../../", import.meta.url);
const read = (name) => readFileSync(rokuHarnessURL(name, root), "utf8");
const app = "roku:/";
const theme = "source/VisualTheme.brs";
const owner = phase === "before" ? theme : "source/ManifestProxyEndpoint.brs";
const port = read(app + owner).match(/^function PROXY_PORT\(\).*?end function$/im)?.[0];
assert.ok(port);
const manifest = "components/VideoPlayer/hls/ManifestProxy";
const player = "components/VideoPlayer/VideoPlayer";
for (const consumer of [manifest, player]) {
  assert.ok(read(app + consumer + ".xml").includes('uri="pkg:/' + owner + '"'), consumer);
}
if (phase === "after") {
  assert.doesNotMatch(read(app + theme), /^function PROXY_PORT\(/im);
  assert.ok(!read(app + manifest + ".xml").includes(theme));
}
function routine(component, name) {
  const found = read(app + component + ".brs").match(
    new RegExp("^(sub|function) " + name + "\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1", "m"));
  assert.ok(found, name);
  return found[0];
}
const transport = phase === "before" ? player : "components/VideoPlayer/hls/LiveManifestTransport";
let server = routine(manifest, "RunProxy");
for (const [name, dummy] of [
  ["roStreamSocket", "FixtureSocket()"],
  ["roSocketAddress", "FixtureAddress()"],
  ["roMessagePort", "{}"],
]) {
  const creator = 'CreateObject("' + name + '")';
  assert.equal(server.split(creator).length, 2);
  server = server.replace(creator, dummy);
}
const lab = mkdtempSync(join(tmpdir(), "xpr-manifest-endpoint-"));
try {
  writeFileSync(join(lab, "manifest"), "title=Manifest proxy address\nmajor_version=1\n");
  const entry = join(lab, "Test.brs");
  writeFileSync(entry, [port, server, routine(transport, "OnProxyReady"),
  ...(read(app + transport + ".brs").includes("function LiveProxyPlaybackUrl(") ? [routine(transport, "LiveProxyPlaybackUrl")] : []),
    read("tests/roku/ManifestProxyEndpointTests.brs"), read("tests/roku/check_value.brs")].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", lab, entry], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((row) => row[1]), Array(6).fill("PASS"));
} finally {
  rmSync(lab, {recursive: true, force: true});
}
