/** Verifica la proyección de consultas generales y específicas en Inicio/Live. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,writeFileSync,rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
const [source,brs,phase="green"] = process.argv.slice(2);
const read = path => readFileSync(join(source,path),"utf8");
const routine = (body,name) => {
  const match = body.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1","m"));
  assert.ok(match,name);
  return match[0];
};
const dir=mkdtempSync(join(tmpdir(),"xpr-home-hardware-"));
try {
  const script=join(dir,"Probe.brs");
  const parts=[routine(read("components/HomeScreen/HomeScreen.brs"),"RenderHardwareSummary"),routine(read("source/HardwareCapabilities.brs"),"HardwareSupportStatusText"),routine(read("source/ChannelUtilities.brs"),"SafeStr"),...["HomeHardwareSummaryFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))];
  writeFileSync(script,parts.join("\n"));
  const result=runDirectedBrs(brs,["-r",dir,script],{encoding:"utf8",timeout:15000});
  assert.ifError(result.error); assert.equal(result.status,0,result.stderr);
  assert.equal(result.stderr,""); process.stdout.write(result.stdout);
  const marks=[...result.stdout.matchAll(/^(PASS|FAIL) /gm)].map(row=>row[1]);
  assert.deepEqual(marks,phase==="red"?[...Array(7).fill("FAIL"),"PASS","FAIL","FAIL"]:Array(10).fill("PASS"));
} finally {rmSync(dir,{recursive:true,force:true});}
