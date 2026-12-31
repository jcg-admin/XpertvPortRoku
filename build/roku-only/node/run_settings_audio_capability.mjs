import {settingsMember} from "./settings_source_locator.mjs";
/** Verifica la consulta real de Ajustes con una salida de audio simulada. */
import assert from "node:assert/strict";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green"].includes(phase));
const read = path => readFileSync(join(source, path), "utf8");
function routines(text, names) {
  return names.map(name => text.match(new RegExp(
    "^(sub|function) " + name + "\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1", "m"))?.[0] ?? "");
}
const settings = readFileSync(settingsMember(source,"SettingsScreen.brs"),"utf8");
const hardware = read("source/HardwareCapabilities.brs");
const fixture = path => readFileSync(new URL("../../../tests/roku/" + path, import.meta.url), "utf8");
const work = mkdtempSync(join(tmpdir(), "xpr-audio-capability-"));
try {
  const program = join(work, "Probe.brs");
  writeFileSync(program, [
    ...routines(settings, ["ShowConnectionSnapshot"]),
    ...routines(hardware, ["Hardware_DecodeAudio", "HardwareSupportStatusText"]),
    read("source/SettingsConnectionPresentation.brs"),
    fixture("SettingsAudioCapabilityFixture.brs"),
    fixture("check_value.brs"),
  ].join("\n"));
  const r = runDirectedBrs(brs, ["-r", work, program], {encoding:"utf8", timeout:15000});
  assert.ifError(r.error);
  assert.equal(r.status, 0, r.stderr);
  assert.equal(r.stderr, "");
  process.stdout.write(r.stdout);
  assert.deepEqual([...r.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(m => m[1]),
    phase === "red" ? ["FAIL","FAIL","FAIL","FAIL","PASS"] : Array(5).fill("PASS"));
} finally {
  rmSync(work, {recursive:true, force:true});
}
