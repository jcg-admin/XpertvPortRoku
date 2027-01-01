import {rokuHarnessURL} from "./roku_harness_source.mjs";
/** Ejecuta el constructor real sobre nodos SceneGraph sintéticos. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";

const [interpreter, phase] = process.argv.slice(2);
assert.ok(["before", "after", "bounded-red", "bounded-green"].includes(phase));
const root = new URL("../../../", import.meta.url);
const read = (path) => readFileSync(rokuHarnessURL(path, root), "utf8");
const home = "roku:/components/HomeScreen/HomeScreen";
const module = "roku:/source/VodBadgeLayout.brs";
const theme = "roku:/source/VisualTheme.brs";
function routine(path, name) {
  const found = read(path).match(new RegExp("^(function|sub) " + name
    + "\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1", "m"));
  assert.ok(found, name);
  return found[0];
}
const owner = phase === "before" ? home + ".brs" : module;
if (phase !== "before") {
  assert.match(read(home + ".xml"), /uri="pkg:\/source\/VodBadgeLayout\.brs"/);
  assert.doesNotMatch(read(home + ".brs"), /^function AddVodTag\(/m);
}
const bounded = phase.startsWith("bounded-");
const lab = mkdtempSync(join(tmpdir(), "xpr-vod-badge-layout-"));
try {
  writeFileSync(join(lab, "manifest"), "title=VOD badge layout\nmajor_version=1\n");
  const entry = join(lab, "Test.brs");
  writeFileSync(entry, [`function IncludeBoundedBadges() as Boolean\nreturn ${bounded}\nend function`, `function IncludeCurrentBoundedBadges() as Boolean\nreturn ${phase === "bounded-green"}\nend function`, ...(bounded ? [routine(home + ".brs", "AddVodTechnicalTags")] : []), routine(owner, "AddVodTag"), routine(theme, "TextW"),
    routine(theme, "ThemeScaledSize"), read("tests/roku/VodBadgeLayoutTests.brs"),
    read("tests/roku/check_value.brs")].join("\n"));
  const result = runDirectedBrs(interpreter, ["-r", lab, entry], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((row) => row[1]), [...Array(8).fill("PASS"), ...(bounded ? (phase === "bounded-red" ? ["PASS","FAIL","FAIL","PASS","FAIL","FAIL"] : Array(12).fill("PASS")) : [])]);
} finally {
  rmSync(lab, {recursive: true, force: true});
}
