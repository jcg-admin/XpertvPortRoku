/** Comprueba formato productivo sin levantar sesión ni transporte. */
import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";
import {rokuHarnessURL} from "./roku_harness_source.mjs";

const [interpreter, baseline] = process.argv.slice(2);
assert.ok(interpreter && (baseline === undefined || baseline === "baseline"));
const repo = new URL("../../../", import.meta.url);
const load = (path) => readFileSync(rokuHarnessURL("roku:/" + path, repo), "utf8");
const helper = "source/PortalValueFormatting.brs";
const code = load(baseline ? "source/PortalApi.brs" : helper);
const symbols = ["JsonEsc", "CoerceInteger"];
const bodies = symbols.map((name) => {
  const match = code.match(new RegExp("^function " + name + "\\([^\\n]*\\n[\\s\\S]*?^end function", "m"));
  assert.ok(match, name);
  return match[0];
});
if (!baseline) {
  assert.equal(code.trim(), bodies.join("\n"));
  for (const scene of ["DebugScreen", "HomeScreen/HomeScreen",
    "HomeScreen/CodecProbeTask/CodecProbeTask", "MainScene", "VideoPlayer/VideoPlayer"]) {
    const xml = load("components/" + scene + ".xml");
    assert.equal(xml.split('uri="pkg:/' + helper + '"').length, 2, scene);
  }
}
const lab = mkdtempSync(join(tmpdir(), "xpr-portal-values-"));
try {
  writeFileSync(join(lab, "manifest"), "title=Local formatting model\nmajor_version=1\n");
  const entry = join(lab, "Test.brs");
  writeFileSync(entry, [...bodies, "function CheckJsonControls() as Boolean\nreturn false\nend function", "function CheckJsonRoundTrip() as Boolean\nreturn false\nend function", ...["PortalValueFormattingTests.brs", "check_value.brs"]
    .map((name) => readFileSync(new URL("tests/roku/" + name, repo), "utf8"))].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", lab, entry], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((m) => m[1]),
    Array(6).fill("PASS"));
  assert.match(result.stdout, /FAILURES= 0\s*$/);
} finally {
  rmSync(lab, {recursive: true, force: true});
}
