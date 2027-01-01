import {rokuHarnessURL} from "./roku_harness_source.mjs";
/** Ejecuta proyección productiva de metadatos con registros sintéticos. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";

const [interpreter, phase] = process.argv.slice(2);
assert.ok(["before", "after", "codec-badge", "genre-red", "genre-green", "genre-malformed-red", "genre-malformed-fallback-red", "genre-malformed-green"].includes(phase));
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
const genre = ["genre-red", "genre-green"].includes(phase);
const malformed = phase.startsWith("genre-malformed-");
if (genre || malformed || phase === "codec-badge") {
  program.push(routine(projection, "VodSecondaryLine"));
  for (const name of ["LocalizeVodGenre", "JoinVodGenres", "VodDisplayGenres"]) {
    if (read(projection).includes("function " + name + "(")) program.push(routine(projection, name));
  }
}
program.push(`function CheckGenreLabels() as Boolean\nreturn ${genre}\nend function`, `function CheckMalformedGenre() as Boolean\nreturn ${malformed}\nend function`);
if (phase === "codec-badge") {
  program.push(routine(home + ".brs", "AddVodTechnicalTags"));
  program.push(routine(projection, "VodExplicitDurationLabel"));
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
  const result = runDirectedBrs(interpreter, ["-r", lab, entry], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  console.log(result.stdout.trim());
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((row) => row[1]);
  if (phase === "genre-malformed-red") {
    console.log(result.stderr.trim());
    assert.match(result.stderr + result.stdout, /ToStr.*not a function/i);
    assert.deepEqual(outcomes, Array(8).fill("PASS"));
    assert.doesNotMatch(result.stdout, /FAILURES=/);
  } else {
    assert.equal(result.status, 0, result.stderr);
    assert.equal(result.stderr, "");
    assert.deepEqual(outcomes, phase === "genre-red" ? [...Array(8).fill("PASS"),"FAIL","FAIL","FAIL","PASS","PASS","FAIL"] : phase === "genre-malformed-fallback-red" ? [...Array(11).fill("PASS"), "FAIL"] : Array(phase === "codec-badge" ? 20 : genre ? 14 : malformed ? 12 : 8).fill("PASS"));
  }
} finally {
  rmSync(lab, {recursive: true, force: true});
}
