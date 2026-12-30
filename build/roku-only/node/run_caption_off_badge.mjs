import assert from "node:assert/strict";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";
const [source,brs,phase] = process.argv.slice(2);
assert.ok(["red","green"].includes(phase));
const read = path => readFileSync(join(source,path),"utf8");
const player = read("components/VideoPlayer/VideoPlayer.brs");
const render = player.match(/^sub RenderTrackPanel\([^\n]*\n[\s\S]*?^end sub/m)?.[0];
assert.ok(render);
const work = mkdtempSync(join(tmpdir(),"xpr-caption-badge-"));
try {
    const script = join(work,"Probe.brs");
    writeFileSync(script,[render,read("components/VideoPlayer/PlaybackMenuRows.brs"),read("components/VideoPlayer/subtitles/CaptionTrackSelection.brs"),
        read("source/ChannelUtilities.brs"),...["CaptionOffBadgeTests.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));
    const result = runDirectedBrs(brs,["-r",work,script],{encoding:"utf8",timeout:15000});
    assert.ifError(result.error);
    assert.equal(result.status,0,result.stderr);
    assert.equal(result.stderr,"");
    process.stdout.write(result.stdout);
    const outcomes=[...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(x=>x[1]);
    assert.deepEqual(outcomes,phase==="red"?["FAIL","FAIL","PASS","PASS","PASS"]:Array(5).fill("PASS"));
} finally {rmSync(work,{recursive:true,force:true});}
