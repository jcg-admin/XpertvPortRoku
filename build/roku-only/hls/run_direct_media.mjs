/** Verifica transportes AVC/AAC sintéticos y la selección productiva de formato. */
import assert from "node:assert/strict";
import { execFile, execFileSync } from "node:child_process";
import { mkdtempSync, mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from "node:fs";
import { createServer } from "node:http";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { promisify } from "node:util";
import { fileURLToPath } from "node:url";

const run = promisify(execFile);
const root = fileURLToPath(new URL("../../../", import.meta.url));
const [brs, ffmpeg = "ffmpeg", ffprobe = "ffprobe"] = process.argv.slice(2);
if (!brs) throw Error("Usage: run_direct_media.mjs BRS [FFMPEG FFPROBE]");
const work = mkdtempSync(join(tmpdir(), "xpr-avc-direct-"));
const requests = [];
const files = new Map();
const server = createServer((req, res) => {
  const path = new URL(req.url, "http://127.0.0.1").pathname;
  const data = files.get(path);
  const status = req.method === "GET" && data ? 200 : 404;
  requests.push({path, status, bytes: status === 200 ? data.length : 0});
  if (status !== 200) return res.writeHead(status).end();
  return res.writeHead(status, {"Content-Length":data.length}).end(data);
});

function generate(destination, options) {
  execFileSync(ffmpeg, [
    "-nostdin", "-v", "error", "-f", "lavfi", "-i", "testsrc2=size=160x90:rate=24",
    "-f", "lavfi", "-i", "anullsrc=r=48000:cl=stereo", "-t", "2",
    "-c:v", "libx264", "-threads", "1", "-g", "24", "-sc_threshold", "0", "-c:a", "aac",
    ...options,
  ], {cwd:destination,timeout:20000,stdio:["ignore","ignore","pipe"]});
}

try {
  generate(work, ["-movflags","+faststart","direct.MP4"]);
  generate(work, ["-f","mpegts","progressive.ts"]);
  for (const [kind, format, suffix] of [["ts","mpegts","ts"],["fmp4","fmp4","m4s"]]) {
    const folder = join(work, kind);
    mkdirSync(folder);
    generate(folder, ["-f","hls","-hls_time","1","-hls_playlist_type","vod",
      "-hls_segment_type",format,"-hls_segment_filename","seg%02d."+suffix,"index.m3u8"]);
    for (const file of readdirSync(folder)) files.set("/"+kind+"/"+file,readFileSync(join(folder,file)));
  }
  for (const name of ["direct.MP4","progressive.ts"]) files.set("/"+name,readFileSync(join(work,name)));
  await new Promise((ready,reject)=>server.once("error",reject).listen(0,"127.0.0.1",ready));
  const base = "http://127.0.0.1:" + server.address().port;
  const cases = [
    {path:"/direct.MP4", format:"mp4", transport:"progressive_mp4"},
    {path:"/ts/index.m3u8", format:"hls", transport:"hls_mpegts"},
    {path:"/fmp4/index.m3u8", format:"hls", transport:"hls_fmp4"},
    {path:"/progressive.ts", format:"ts", transport:"progressive_mpegts"},
  ];
  const source = readFileSync(join(root,"xupertv-roku/components/VideoPlayer.brs"),"utf8");
  const routine = source.match(/^function StreamFormatForUrl\([^\n]*\)[\s\S]*?^end function/im);
  assert.ok(routine);
  const probe = join(work,"probe");
  mkdirSync(probe);
  writeFileSync(join(probe,"manifest"),"title=Direct media probe\nmajor_version=1\n");
  const brsSource = join(probe,"probe.brs");
  writeFileSync(brsSource, routine[0] + "\nsub Main()\n" + cases
    .map(c=>"  print StreamFormatForUrl("+JSON.stringify(base+c.path+"?fixture=1")+")")
    .join("\n") + "\nend sub\n");
  const classification = await run(resolve(brs),["-r",probe,brsSource],{timeout:15000});
  assert.equal(classification.stderr,"");
  assert.deepEqual(classification.stdout.trim().split(/\r?\n/),cases.map(c=>c.format));
  for (const entry of cases) {
    const {stdout} = await run(ffprobe,["-v","error","-show_entries",
      "format=format_name:stream=codec_name,codec_type,channels,sample_rate",
      "-of","json",base+entry.path+"?fixture=1"],{timeout:20000});
    const observed = JSON.parse(stdout);
    const audio = observed.streams.filter(stream => stream.codec_type === "audio");
    const video = observed.streams.filter(stream => stream.codec_type === "video");
    assert.deepEqual(video.map(stream => stream.codec_name), ["h264"]);
    assert.deepEqual(audio.map(stream => [stream.codec_name, stream.channels, stream.sample_rate]),
      [["aac", 2, "48000"]]);
    const container = entry.format === "ts" ? "mpegts" : entry.format;
    assert.ok(observed.format.format_name.split(",").includes(container), entry.transport);
    entry.observedContainer = container;
    await run(ffmpeg,["-nostdin","-v","error","-xerror","-i",base+entry.path+"?fixture=1",
      "-map","0:v:0","-map","0:a:0","-f","null","-"],{timeout:20000});
    entry.decode = "PASS";
  }
  assert.ok(!files.get("/ts/index.m3u8").toString().includes("#EXT-X-MAP:"));
  assert.ok(files.get("/fmp4/index.m3u8").toString().includes('#EXT-X-MAP:URI="init.mp4"'));
  assert.equal(files.get("/ts/seg00.ts")[0], 0x47);
  assert.equal(files.get("/fmp4/init.mp4").toString("ascii", 4, 8), "ftyp");
  assert.ok(files.get("/fmp4/seg00.m4s").includes(Buffer.from("moof", "ascii")));
  for (const path of ["/ts/seg00.ts","/ts/seg01.ts","/fmp4/init.mp4","/fmp4/seg00.m4s","/fmp4/seg01.m4s"]) {
    assert.ok(requests.some(row=>row.path===path && row.status===200 && row.bytes>0),path);
  }
  const absent = await fetch(base+"/absent.ts");
  assert.equal(absent.status,404);
  await absent.arrayBuffer();
  console.log(JSON.stringify({cases,requests,scope:"format_selection_and_real_loopback_decode",
    physical:"NOT_RUN", native_video_node:"NOT_RUN"},null,2));
} finally {
  if (server.listening) await new Promise(done=>server.close(done));
  rmSync(work,{recursive:true,force:true});
}
