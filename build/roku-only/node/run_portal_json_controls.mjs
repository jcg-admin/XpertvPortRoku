import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,writeFileSync,rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
const [source,brs,phase]=process.argv.slice(2);
assert.ok(source && brs && ["red","green"].includes(phase));
const dir=mkdtempSync(join(tmpdir(),"xpr-json-controls-"));
try {
  const entry=join(dir,"Probe.brs");
  writeFileSync(entry,[readFileSync(join(source,"source/PortalValueFormatting.brs"),"utf8"),
    "function CheckJsonControls() as Boolean\nreturn true\nend function",
    `function CheckJsonRoundTrip() as Boolean\nreturn ${phase==="green"}\nend function`,
    ...["PortalValueFormattingTests.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));
  const result=runDirectedBrs(brs,["-r",dir,entry],{encoding:"utf8",timeout:15000});
  assert.ifError(result.error);assert.equal(result.status,0,result.stderr);assert.equal(result.stderr,"");
  process.stdout.write(result.stdout);
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) /gm)].map(row=>row[1]),phase==="red"?[...Array(6).fill("PASS"),"FAIL"]:Array(8).fill("PASS"));
} finally {rmSync(dir,{recursive:true,force:true});}
