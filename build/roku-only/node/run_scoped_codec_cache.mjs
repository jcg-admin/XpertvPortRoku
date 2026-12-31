/** Comprueba aislamiento de evidencia de códec por contexto técnico. */
import assert from "node:assert/strict";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";
const [source,brs,phase="green"] = process.argv.slice(2);
assert.ok(source && brs && ["red","green"].includes(phase));
const read = path => readFileSync(join(source,path),"utf8");
function routine(code,name) {
    const match=code.match(new RegExp(`^(sub|function) ${name}\\([^\\n]*\\n[\\s\\S]*?^end \\1`,"mi"));
    assert.ok(match,name);
    return match[0];
}
const home=read("components/HomeScreen/HomeScreen.brs");
const hardware=read("source/HardwareCapabilities.brs");
const parts=[...["VodCodecKey","VodContentVersion","VodCodecForItem","VodCodecForPreflight","SaveVodCodec"].map(name=>routine(home,name)),
    ...["Hardware_CodecLabel","Hardware_CodecFromMetadata"].map(name=>routine(hardware,name)),
    routine(read("source/ChannelUtilities.brs"),"SafeStr"),
    ...["ScopedCodecCacheTests.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))];
for (const name of ["VodCodecScopePrefix","EnsureVodCodecCache"]) if (home.includes(`function ${name}(`) || home.includes(`sub ${name}(`)) parts.push(routine(home,name));
parts.push(routine(read("source/WatchPersistence/WatchPersistenceContext.brs"),"IsWatchScope"), readFileSync(new URL("codec_scope_fixture.brs",import.meta.url),"utf8"));
const work=mkdtempSync(join(tmpdir(),"xpr-scoped-codec-"));
try {
    const entry=join(work,"Probe.brs");
    writeFileSync(entry,parts.join("\n"));
    const result=runDirectedBrs(brs,["-r",work,entry],{encoding:"utf8",timeout:15000});
    assert.ifError(result.error);
    assert.equal(result.status,0,result.stderr);
    assert.equal(result.stderr,"");
    process.stdout.write(result.stdout);
    const outcomes=[...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]);
    assert.deepEqual(outcomes,phase === "red" ? ["PASS","FAIL","FAIL","FAIL","FAIL","PASS","FAIL","FAIL","FAIL","FAIL","FAIL","PASS",...Array(6).fill("FAIL")] : Array(18).fill("PASS"));
} finally {rmSync(work,{recursive:true,force:true});}
