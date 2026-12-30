import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "geometry-red", "geometry-green"].includes(phase));
const read = path => readFileSync(join(source, "components/VideoPlayer", path), "utf8");
function extract(code, name) {
    const match = code.match(new RegExp(`^(sub|function) ${name}\\([^\\n]*\\n[\\s\\S]*?^end \\1`, "mi"));
    assert.ok(match, name);
    return match[0];
}
const transport = read("PlaybackTransportControls.brs");
const progress = read("vod/VodProgressPresentation.brs");
const player = read("VideoPlayer.brs");
const parts = [extract(transport, "SeekBy"), extract(progress, "UpdateVodProgress"),
    extract(progress, "SyncVodDurationFromVideo"), extract(player, "FmtTime")];
if (phase !== "red") {
    for (const name of ["StartVodSeekIntent", "ClearVodSeekIntent", "OnVodSeekIntentExpiry"])
        parts.push(extract(transport, name).replace('CreateObject("roSGNode", "Timer")', "CreateSeekTimerFixture()"));
} else parts.push("sub OnVodSeekIntentExpiry(event as Object)\nend sub");
parts.push(readFileSync(join(source, "source/ChannelUtilities.brs"), "utf8"));
const geometry = phase.startsWith("geometry-");
if (geometry) {
    const xml = read("VideoPlayer.xml");
    function attributes(id) {
        const tag = xml.match(new RegExp(`<[^<>]+\\bid="${id}"[^<>]*>`))?.[0];
        assert.ok(tag,id);
        return Object.fromEntries([...tag.matchAll(/(\w+)="([^"]*)"/g)].map(row=>[row[1],row[2]]));
    }
    function box(id) {
        const attr=attributes(id);
        return [...JSON.parse(attr.translation ?? "[0,0]"),Number(attr.width),Number(attr.height)];
    }
    const bubble=box("vodSeekLbl"), origin=JSON.parse(attributes("vodSeekBubble").translation);
    assert.ok(bubble[2] > 0 && bubble[3] > 0);
    // Límites de todos los textos y controles VOD que se muestran a la vez.
    const occupied=["vodTopQualBorder","vodClockBorder","vodCoverFrame","osdTitle",
        "osdProgram","vodAudioPillBorder","vodElapsedLbl","vodTotalLbl","progressBg","vodPlayRing","vodOptionsHint","backHint","avInfo"].map(box);
    // La cápsula decorativa es fondo; el halo ocupa todo el recorrido.
    const progress=box("progressBg"), halo=box("progressKnobHalo");
    occupied.push([halo[0],halo[1],progress[2]+halo[2],halo[3]]);
    // Posición de subtítulos externos con el OSD visible, tomada del colaborador.
    const caption=box("subLabel");
    const captionShift=read("subtitles/ApplicationSubtitles.brs").match(/m\.subGroup\.translation = \[0, (-?\d+)\]/);
    assert.ok(captionShift);
    caption[1]+=Number(captionShift[1]);
    occupied.push(caption);
    const [statusX,statusY]=JSON.parse(attributes("playbackStatus").translation);
    const overlay=read("PlaybackStatusOverlay.xml").match(/<Rectangle width="(\d+)" height="(\d+)"/);
    assert.ok(overlay);
    occupied.push([statusX,statusY,Number(overlay[1]),Number(overlay[2])]);
    function fits(x,y) {
        return [1,2/3].every(scale=>{
            const [a,b,w,h]=[x,y,bubble[2],bubble[3]].map(v=>v*scale);
            return a>=0 && b>=0 && a+w<=1920*scale && b+h<=1080*scale &&
                occupied.every(rect=>{
                    const [c,d,v,z]=rect.map(n=>n*scale);
                    return !(a<c+v && c<a+w && b<d+z && d<b+h);
                });
        });
    }
    assert.equal(fits(...origin),phase==="geometry-green","Default XML seek bubble must not obscure simultaneous regions");
    parts.push(`function FixtureSeekGeometryFits(x as Integer, y as Integer) as Boolean
        for each scale in [1.0, 2.0/3.0]
            a = x * scale : b = y * scale
            w = ${bubble[2]} * scale : h = ${bubble[3]} * scale
            if a < 0 or b < 0 or a+w > 1920*scale or b+h > 1080*scale then return false
            for each rect in ${JSON.stringify(occupied)}
                c = rect[0]*scale : d = rect[1]*scale
                v = rect[2]*scale : z = rect[3]*scale
                if a<c+v and c<a+w and b<d+z and d<b+h then return false
            end for
        end for
        return true
    end function`);
}
for (const name of ["VodSeekIntentFixture.brs","check_value.brs"]) {
    let code=readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8");
    if (geometry && name === "VodSeekIntentFixture.brs") {
        code=code.replace('    print "FAILURES=";',`    for each target in [0,50,100]
        StartVodSeekIntent(10,target)
        bubblePosition = m.vodSeekBubble.translation
        check_value("Seek destination geometry " + target.ToStr(), true, m.vodSeekBubble.visible and FixtureSeekGeometryFits(bubblePosition[0],bubblePosition[1]))
    end for
    print "FAILURES=";`);
    }
    parts.push(code);
}
const dir = mkdtempSync(join(tmpdir(), "xpr-seek-intent-"));
try {
    const program = join(dir, "Probe.brs");
    writeFileSync(program, parts.join("\n"));
    const run = runDirectedBrs(brs, ["-r", dir, program], {encoding:"utf8", timeout:15000});
    assert.ifError(run.error);
    assert.equal(run.status, 0, run.stderr);
    assert.equal(run.stderr, "");
    process.stdout.write(run.stdout);
    const outcomes = [...run.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]);
    assert.deepEqual(outcomes, phase === "red" ? ["FAIL","FAIL","PASS","PASS","PASS","FAIL","PASS"] : phase === "geometry-red" ? [...Array(7).fill("PASS"),...Array(3).fill("FAIL")] : Array(geometry ? 10 : 7).fill("PASS"));
} finally { rmSync(dir, {recursive:true, force:true}); }
