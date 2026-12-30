import {runDirectedBrs} from "./directed_brs.mjs";
/** Ejecuta la composición real de categorías con nodos SceneGraph sintéticos. */
import assert from "node:assert/strict";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
const [source, interpreter, phase] = process.argv.slice(2);
assert.ok(["before", "after", "rectangular-red", "rectangular-green"].includes(phase));
const root = new URL("../../../", import.meta.url);
const read = (path) => readFileSync(path.startsWith("roku:/") ? join(source,path.slice(6)) : new URL(path,root), "utf8");
const home = "roku:/components/HomeScreen/HomeScreen";
const theme = "roku:/source/VisualTheme.brs";
const program = [];
function append(path, names) {
  for (const name of names) {
    const routine = read(path).match(new RegExp("^(sub|function) " + name
      + "\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1", "m"));
    assert.ok(routine, name);
    program.push(routine[0]);
  }
}
append(home + ".brs", ["RenderCategories", "CategoryDisplayName"]);
append(theme, ["TextW", "ThemeScaledSize", "Tern"]);
append("roku:/source/ChannelUtilities.brs", ["SafeStr"]);
if (phase !== "before") {
  assert.match(read(home + ".xml"), /uri="pkg:\/source\/CategoryRailLayout\.brs"/);
  append("roku:/source/CategoryRailLayout.brs", ["BuildCategoryRailLayout"]);
}
const lab = mkdtempSync(join(tmpdir(), "xpr-category-rail-"));
try {
  writeFileSync(join(lab, "manifest"), "title=Category rail layout\nmajor_version=1\n");
  const entry = join(lab, "Test.brs");
  writeFileSync(entry, [...program, `function CheckRectangularCategoryFocus() as Boolean\nreturn ${phase.startsWith("rectangular-")}\nend function`, read("tests/roku/CategoryRailLayoutTests.brs"),
    read("tests/roku/check_value.brs")].join("\n"));
  const result = runDirectedBrs(interpreter, ["-r", lab, entry], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  const marks=[...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((row) => row[1]);
  assert.deepEqual(marks,phase==="rectangular-red"?["PASS","PASS","FAIL","FAIL","FAIL","PASS","PASS","FAIL","PASS","PASS","PASS"]:Array(phase==="rectangular-green"?11:9).fill("PASS"));
  if (phase.startsWith("rectangular-")) assert.match(result.stdout,phase==="rectangular-red"?/FAILURES= 4\s*$/:/FAILURES= 0\s*$/);
} finally {
  rmSync(lab, {recursive: true, force: true});
}
