/** Ejecuta la puntuación real sin resolver orígenes ni usar el complemento. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";

const [source, interpreter, phase = "green"] = process.argv.slice(2);
assert.ok(source && interpreter && ["red", "green", "hevc-conflict-red", "hevc-conflict-green", "hevc-level-red"].includes(phase));
function routine(path, name) {
  const text = readFileSync(join(source, path), "utf8");
  const match = text.match(new RegExp(`^function ${name}\\([^\\n]*\\n[\\s\\S]*?^end function\\r?$`, "m"));
  assert.ok(match, name);
  return match[0];
}
const tests = new URL("../../../tests/roku/", import.meta.url);
const temp = mkdtempSync(join(tmpdir(), "xpr-vod-capability-score-"));
try {
  const file = join(temp, "Probe.brs");
  const fixtures = ["VodScoreCapabilityTests.brs", "check_value.brs"].map(name =>
    readFileSync(new URL(name, tests), "utf8"));
  writeFileSync(file, [routine("components/VideoPlayer/VideoPlayer.brs", "VodVariantScore"),
    routine("source/HardwareCapabilities.brs", "Hardware_CodecSupported"),
    ...(readFileSync(join(source, "components/VideoPlayer/VideoPlayer.brs"), "utf8").includes("Hardware_VariantSupported(")
      ? [routine("source/HardwareCapabilities.brs", "Hardware_VariantSupported")] : []),
    routine("source/ChannelUtilities.brs", "SafeStr"), ...fixtures,
    `function CheckHevcConflict() as Boolean\nreturn ${phase.startsWith("hevc-conflict-")}\nend function`,
    `function CheckHevcLevelEvidence() as Boolean\nreturn ${phase === "hevc-conflict-green" || phase === "hevc-level-red"}\nend function`].join("\n"));
  const run = runDirectedBrs(interpreter, ["-r", temp, file], {encoding:"utf8", timeout:15000});
  assert.ifError(run.error);
  assert.equal(run.status, 0, run.stderr);
  assert.equal(run.stderr, "");
  process.stdout.write(run.stdout);
  const results = [...run.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]);
  assert.deepEqual(results, phase === "red"
    ? ["FAIL", "FAIL", "PASS", "FAIL", "FAIL", "FAIL"] : [...Array(10).fill("PASS"), ...(phase === "hevc-conflict-red" ? ["FAIL","FAIL","FAIL","PASS","PASS","PASS"] : phase === "hevc-conflict-green" ? Array(12).fill("PASS") : phase === "hevc-level-red" ? ["FAIL","FAIL","FAIL","FAIL","PASS","PASS"] : [])]);
} finally {
  rmSync(temp, {recursive:true, force:true});
}
