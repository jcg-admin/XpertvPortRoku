import {rokuHarnessURL} from "./roku_harness_source.mjs";
/** Ejecuta texto productivo de ficha VOD con registros sintéticos. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";

const [interpreter, phase] = process.argv.slice(2);
assert.ok(["before", "after", "provider-synopsis"].includes(phase));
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
const program = [routine(home + ".brs", "VodSynopsis"), routine(owner, "VodSecondaryLine")];
program.push(...["VodRawValue", "VodTextValue"].map((name) => routine(projection, name)));
program.push(routine("roku:/source/ChannelUtilities.brs", "SafeStr"));
if (phase !== "before") {
  assert.match(read(home + ".xml"), /uri="pkg:\/source\/VodMetadataPresentation\.brs"/);
  program.push(routine(projection, "BuildVodSynopsis"));
}
program.push("function CheckProviderSynopsis() as Boolean\nreturn " + (phase === "provider-synopsis") + "\nend function");
for (const name of ["ChooseVodSynopsis", "VodSynopsisText", "LocalizeVodGenre", "JoinVodGenres", "VodDisplayGenres"]) {
  if (read(projection).includes("function " + name + "(")) program.push(routine(projection, name));
}
const lab = mkdtempSync(join(tmpdir(), "xpr-vod-display-copy-"));
try {
  writeFileSync(join(lab, "manifest"), "title=VOD display copy\nmajor_version=1\n");
  const entry = join(lab, "Test.brs");
  let fixture = read("tests/roku/VodDisplayCopyTests.brs");
  if (phase === "before") fixture = fixture.replace("2025  ·  Drama", "2025  ·  Drama  ·  60 min");
  writeFileSync(entry, [...program, fixture,
    read("tests/roku/check_value.brs")].join("\n"));
  const result = runDirectedBrs(interpreter, ["-r", lab, entry], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((row) => row[1]), Array(phase === "provider-synopsis" ? 20 : 9).fill("PASS"));
} finally {
  rmSync(lab, {recursive: true, force: true});
}
