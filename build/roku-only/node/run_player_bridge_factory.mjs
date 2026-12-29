import {rokuHarnessURL, videoBridgeFactory} from "./roku_harness_source.mjs";
/** Ejecuta inicio/retiro del Puente con construcción sintética. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
const [brs, phase] = process.argv.slice(2);
assert.ok(["start-red", "stop-red", "owner-red", "green", "bounded", "observer-red", "observer-green"].includes(phase));
const root = new URL("../../../", import.meta.url);
const read = (p) => readFileSync(rokuHarnessURL(p, root), "utf8");
const player = read("roku:/components/VideoPlayer/VideoPlayer.brs");
const blocks = ["TryStartVodViaBridge", "StopPcBridge"].map((name) => {
  const routine = player.match(new RegExp("^sub " + name + "\\([^\\n]*\\n[\\s\\S]*?^end sub", "m"))?.[0];
  assert.ok(routine, name);
  return routine.replace('CreateObject("roSGNode", "BridgeTask")', "CreateVideoBridgeTask()");
});
if (["owner-red", "green", "bounded", "observer-red", "observer-green"].includes(phase)) {
  assert.doesNotMatch(player, /CreateObject\("roSGNode", "BridgeTask"\)|PcBridge_LoadHost\(/);
  const factory = videoBridgeFactory({repo:root});
  assert.ok(read("roku:/components/VideoPlayer/VideoPlayer.xml").includes(`uri="pkg:/${factory.member}"`));
  const hostSource = readFileSync(factory.path, "utf8");
  const host = hostSource.match(/^function ReadVideoBridgeHost\(\)[^\n]*\n[\s\S]*?^end function/m)?.[0];
  assert.ok(host);
  blocks.push(host);
}
const lab = mkdtempSync(join(tmpdir(), "xpr-player-bridge-factory-"));
try {
  writeFileSync(join(lab, "manifest"), "title=Video bridge factory fixture\nmajor_version=1\n");
  const entry = join(lab, "Probe.brs");
  writeFileSync(entry, [...blocks, read("tests/roku/PlayerBridgeFactoryTests.brs").replace('"run-phase"', JSON.stringify(phase)),
    read("tests/roku/check_value.brs")].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", lab, entry], {encoding:"utf8",timeout:15000});
  assert.ifError(result.error);
  console.log(result.stdout.trim());
  const marks = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((row) => row[1]);
  if (["start-red", "stop-red"].includes(phase)) {
    assert.deepEqual(marks, ["PASS"]);
    assert.match(result.stderr, /non-iterable|invalid/i);
    assert.doesNotMatch(result.stdout, /^FAILURES=/m);
    console.log(result.stderr.trim().replaceAll(entry, "Probe.brs"));
  } else {
    assert.equal(result.status, 0, result.stderr);
    assert.equal(result.stderr, "");
    assert.deepEqual(marks, [
      ...Array(7).fill("PASS"),
      ...(phase === "owner-red" ? ["FAIL", "FAIL", "PASS"] : Array(3).fill("PASS")),
      ...(phase === "bounded" ? Array(3).fill("PASS") : []),
      ...(phase.startsWith("observer-") ? Array(2).fill(phase === "observer-red" ? "FAIL" : "PASS") : []),
    ]);
    assert.match(result.stdout, new RegExp("^FAILURES=\\s*" + (phase === "owner-red" || phase === "observer-red" ? 2 : 0) + "\\s*$", "m"));
  }
} finally {
  rmSync(lab, {recursive:true, force:true});
}
