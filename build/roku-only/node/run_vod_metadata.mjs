import {rokuHarnessURL} from "./roku_harness_source.mjs";
/** Ejecuta proyección productiva de metadatos con registros sintéticos. */
import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";

const [interpreter, phase] = process.argv.slice(2);
assert.ok(["before", "after", "codec-badge"].includes(phase));
const root = new URL("../../../", import.meta.url);
const read = (name) => readFileSync(rokuHarnessURL(name, root), "utf8");
const home = "roku:/components/HomeScreen/HomeScreen";
const projection = "roku:/source/VodMetadataPresentation.brs";
function routine(path, name) {
  const found = read(path).match(new RegExp("^(sub|function) " + name
    + "\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1", "m"));
  assert.ok(found, name);
  return found[0];
}
const owner = phase === "before" ? home + ".brs" : projection;
const program = ["VodTextValue", "VodRawValue"].map((name) => routine(owner, name));
program.push(routine("roku:/source/ChannelUtilities.brs", "SafeStr"));
if (phase !== "before") {
  assert.match(read(home + ".xml"), /uri="pkg:\/source\/VodMetadataPresentation\.brs"/);
}
if (phase === "codec-badge") {
  program.push(routine(projection, "VodSecondaryLine"));
  program.push(routine(home + ".brs", "AddVodTechnicalTags"));
  program.push(routine("roku:/source/HardwareCapabilities.brs", "Hardware_CodecSupported"));
  program.push("function CheckCodecBadges() as Boolean\nreturn true\nend function");
} else {
  program.push("function CheckCodecBadges() as Boolean\nreturn false\nend function");
}
const lab = mkdtempSync(join(tmpdir(), "xpr-metadata-presentation-"));
try {
  writeFileSync(join(lab, "manifest"), "title=VOD metadata presentation\nmajor_version=1\n");
  const entry = join(lab, "Test.brs");
  writeFileSync(entry, [...program, read("tests/roku/VodMetadataTests.brs"),
    read("tests/roku/check_value.brs")].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", lab, entry], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((row) => row[1]), Array(phase === "codec-badge" ? 14 : 8).fill("PASS"));
} finally {
  rmSync(lab, {recursive: true, force: true});
}
