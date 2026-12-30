/** Ejecuta la selección de imágenes, sin abrir ninguna URL. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red","green","episode-art-red","episode-art-green","nested-art-red","nested-art-green"].includes(phase));
function extract(filename, names) {
  const text = readFileSync(join(source,filename),"utf8");
  return names.map(name => {
    const found = [...text.matchAll(new RegExp(
      "^(function|sub) " + name + "\\([^\\n]*\\)[\\s\\S]*?^end \\1\\b", "gmi"))];
    assert.equal(found.length,1,name);
    return found[0][0];
  });
}
const code = [
  `function IncludeEpisodeArtwork() as Boolean\nreturn ${phase.startsWith("episode-art-")}\nend function`,
  `function IncludeNestedArtwork() as Boolean\nreturn ${phase.startsWith("nested-art-")}\nend function`,
  ...extract("components/HomeScreen/CatalogPosterArtwork.brs", ["ImageUrlsForItem", "FirstImageUrl"]),
  ...extract("source/ChannelUtilities.brs", ["SafeStr"]),
  ...["CatalogPosterShapeFixture.brs","check_value.brs"].map(name =>
    readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8")),
];
const dir = mkdtempSync(join(tmpdir(),"xpr-poster-shape-"));
try {
  const program = join(dir,"Probe.brs");
  writeFileSync(program,code.join("\n"));
  const result = runDirectedBrs(brs,["-r",dir,program],{encoding:"utf8",timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status,0,result.stderr);
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) /gm)].map(row => row[1]);
  if (phase === "red") {
    process.stdout.write(result.stderr);
    assert.match(result.stderr,/Count.*not a function|non-iterable value/i);
    assert.deepEqual(outcomes,["PASS"]);
    assert.doesNotMatch(result.stdout,/^FAILURES=/m);
    console.log("SUMMARY red 1 PASS; malformed list aborts callback");
  } else if (phase === "nested-art-red") {
    assert.deepEqual(outcomes,[...Array(5).fill("PASS"),"FAIL"]);
    assert.match(result.stderr,/ToStr.*not a function/i);
    assert.doesNotMatch(result.stdout,/^FAILURES=/m);
  } else if (phase === "nested-art-green") {
    assert.equal(result.stderr,"");
    assert.deepEqual(outcomes,Array(7).fill("PASS"));
    assert.match(result.stdout,/^FAILURES= 0\s*$/m);
  } else {
    assert.equal(result.stderr,"");
    assert.deepEqual(outcomes, phase === "episode-art-red" ? [...Array(5).fill("PASS"),"FAIL","FAIL","FAIL","PASS"] : Array(phase === "episode-art-green" ? 9 : 5).fill("PASS"));
    assert.match(result.stdout, phase === "episode-art-red" ? /^FAILURES= 3\s*$/m : /^FAILURES= 0\s*$/m);
    console.log(`SUMMARY ${phase} ${outcomes.filter(x => x === "PASS").length} PASS ${outcomes.filter(x => x === "FAIL").length} FAIL`);
  }
} finally {
  rmSync(dir,{recursive:true,force:true});
}
