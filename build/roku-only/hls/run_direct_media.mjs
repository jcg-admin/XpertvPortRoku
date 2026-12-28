/** Verifica transportes AVC/AAC sintéticos y la selección productiva de formato. */
import assert from "node:assert/strict";
import { execFile, execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import { mkdtempSync, mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from "node:fs";
import { createServer, get } from "node:http";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { promisify } from "node:util";
import { fileURLToPath } from "node:url";

const run = promisify(execFile);
const root = fileURLToPath(new URL("../../../", import.meta.url));
const toolArgs = process.argv.slice(2);
let sourceRoot = join(root, "xupertv-roku");
if (toolArgs[0] === "--source") {
  if (!toolArgs[1]?.trim()) throw Error("Expected a source root");
  sourceRoot = resolve(toolArgs[1]);
  toolArgs.splice(0, 2);
}
if (![1, 3].includes(toolArgs.length) || toolArgs.some(arg => !arg.trim())) {
  throw Error("Usage: run_direct_media.mjs [--source ROOT] BRS [FFMPEG FFPROBE]");
}
const [brs, ffmpeg = "ffmpeg", ffprobe = "ffprobe"] = toolArgs;
const work = mkdtempSync(join(tmpdir(), "xpr-avc-direct-"));
const requests = [];
const files = new Map();
const contentTypes = new Map();
const rangeReplies = new Map();
const server = createServer((req, res) => {
  const path = new URL(req.url, "http://127.0.0.1").pathname;
  const range = rangeReplies.get(path);
  if (req.method === "GET" && range) {
    assert.equal(req.headers.range, "bytes=0-31");
    requests.push({path, status: range.status, bytes: range.payload.length});
    return res.writeHead(range.status, range.headers).end(range.payload);
  }
  const data = files.get(path);
  const status = req.method === "GET" && data ? 200 : 404;
  requests.push({path, status, bytes: status === 200 ? data.length : 0});
  if (status !== 200) return res.writeHead(status).end();
  const headers = {"Content-Length": data.length};
  if (contentTypes.has(path)) headers["Content-Type"] = contentTypes.get(path);
  return res.writeHead(status, headers).end(data);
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
  const source = readFileSync(join(sourceRoot,"components/VideoPlayer/VideoPlayer.brs"),"utf8");
  const routine = source.match(/^function StreamFormatForUrl\([^\n]*\)[\s\S]*?^end function/im);
  assert.ok(routine);
  const probe = join(work,"probe");
  mkdirSync(probe);
  writeFileSync(join(probe,"manifest"),"title=Direct media probe\nmajor_version=1\n");
  const brsSource = join(probe,"probe.brs");
  writeFileSync(brsSource, routine[0] + "\nsub Main()\n" + cases
    .map(c=>"  print StreamFormatForUrl("+JSON.stringify(base+c.path+"?fixture=1")+")")
    .join("\n") + "\nend sub\n");
  const brsEntry = resolve(brs);
  const scriptEntry = /\.m?js$/i.test(brsEntry);
  const args = ["-r", probe, brsSource];
  const classification = await run(scriptEntry ? process.execPath : brsEntry,
    scriptEntry ? [brsEntry, ...args] : args, {timeout:15000});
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
  // Control de calibración separado: no altera los cuatro medios silenciosos.
  const sampleRateHz = 48000;
  const calibrationPath = "/calibration.m4a";
  execFileSync(ffmpeg, ["-nostdin", "-v", "error", "-f", "lavfi", "-i",
    "sine=frequency=997:sample_rate=48000:duration=0.5", "-c:a", "aac", "calibration.m4a"],
    {cwd: work, timeout: 10000});
  files.set(calibrationPath, readFileSync(join(work, "calibration.m4a")));
  const calibrationInfo = await run(ffprobe, ["-v", "error", "-select_streams", "a:0",
    "-show_entries", "stream=codec_name,channels,sample_rate", "-of", "json",
    base + calibrationPath], {timeout: 10000});
  assert.deepEqual(JSON.parse(calibrationInfo.stdout).streams,
    [{codec_name: "aac", sample_rate: String(sampleRateHz), channels: 1}]);
  const audioPcm = async (path) => {
    const {stdout} = await run(ffmpeg, ["-nostdin", "-v", "error", "-xerror", "-i",
      base + path, "-map", "0:a:0", "-t", "0.5", "-ac", "1", "-ar", String(sampleRateHz),
      "-f", "s16le", "-c:a", "pcm_s16le", "-"], {encoding: "buffer", timeout: 10000});
    assert.equal(stdout.length, sampleRateHz);
    let nonzeroSamples = 0;
    let peakAbs = 0;
    for (let offset = 0; offset < stdout.length; offset += 2) {
      const magnitude = Math.abs(stdout.readInt16LE(offset));
      if (magnitude > 0) nonzeroSamples++;
      peakAbs = Math.max(peakAbs, magnitude);
    }
    return {samples: stdout.length / 2, nonzeroSamples, peakAbs};
  };
  const silent = await audioPcm("/direct.MP4");
  const tone = await audioPcm(calibrationPath);
  assert.equal(silent.nonzeroSamples, 0);
  assert.ok(tone.nonzeroSamples > 0 && tone.peakAbs > 128);
  const audioCalibration = {scope: "ffmpeg_loopback_pcm_not_roku_audio",
    codec: "aac", sampleRateHz, silent, tone};
  assert.ok(!files.get("/ts/index.m3u8").toString().includes("#EXT-X-MAP:"));
  assert.ok(files.get("/fmp4/index.m3u8").toString().includes('#EXT-X-MAP:URI="init.mp4"'));
  assert.equal(files.get("/ts/seg00.ts")[0], 0x47);
  assert.equal(files.get("/fmp4/init.mp4").toString("ascii", 4, 8), "ftyp");
  assert.ok(files.get("/fmp4/seg00.m4s").includes(Buffer.from("moof", "ascii")));
  for (const path of ["/ts/seg00.ts","/ts/seg01.ts","/fmp4/init.mp4","/fmp4/seg00.m4s","/fmp4/seg01.m4s"]) {
    assert.ok(requests.some(row=>row.path===path && row.status===200 && row.bytes>0),path);
  }
  // Misma ventana y códec; se retira únicamente el último recurso HTTP.
  const playlistPath = "/ts/index.m3u8";
  const finalPath = "/ts/seg01.ts";
  const playlist = files.get(playlistPath);
  const finalBytes = files.get(finalPath);
  const frameTimes = async (path) => {
    const process = await run(ffprobe, ["-v", "error", "-select_streams", "v:0",
      "-show_frames", "-show_entries", "frame=best_effort_timestamp_time", "-of", "json",
      base + path], {timeout:20000});
    return JSON.parse(process.stdout).frames.map(frame => Number(frame.best_effort_timestamp_time));
  };
  const completeStart = requests.length;
  const fullPts = await frameTimes(playlistPath);
  const completeRequests = requests.slice(completeStart);
  const missingStart = requests.length;
  files.delete(finalPath);
  const missingPts = await frameTimes(playlistPath);
  const missingRequests = requests.slice(missingStart);
  assert.ok(files.get(playlistPath).equals(playlist));
  assert.ok(completeRequests.some(row => row.path === finalPath && row.status === 200 && row.bytes === finalBytes.length));
  assert.ok(missingRequests.some(row => row.path === finalPath && row.status === 404 && row.bytes === 0));
  for (const trace of [completeRequests, missingRequests]) {
    assert.ok(trace.some(row => row.path === playlistPath && row.status === 200 && row.bytes === playlist.length));
    assert.ok(trace.some(row => row.path === "/ts/seg00.ts" && row.status === 200));
  }
  assert.equal(fullPts.length, 48);
  assert.equal(missingPts.length, 24);
  assert.ok(fullPts.every((point, i) => Number.isFinite(point) && (i === 0 || point > fullPts[i - 1])));
  assert.deepEqual(missingPts, fullPts.slice(0, 24));
  files.set(finalPath, finalBytes);
  // Una sesión de análisis nueva debe recuperar todos los cuadros originales.
  const segmentSha256 = (bytes) => createHash("sha256").update(bytes).digest("hex");
  const restoredStart = requests.length;
  const restoredResponse = await fetch(base + finalPath);
  assert.equal(restoredResponse.status, 200);
  const restoredBytes = Buffer.from(await restoredResponse.arrayBuffer());
  assert.equal(segmentSha256(restoredBytes), segmentSha256(finalBytes));
  const restoredTsPts = await frameTimes(playlistPath);
  assert.deepEqual(restoredTsPts, fullPts);
  const restoredRequests = requests.slice(restoredStart);
  assert.ok(restoredRequests.some(row => row.path === finalPath && row.status === 200 && row.bytes === finalBytes.length));
  assert.ok(restoredRequests.every(row => row.status === 200));
  const finalSegmentLoss = {
    failure: "http_404", verifiedVideoCodec: "h264", playlistUnchanged: true,
    complete: {frames: fullPts.length, firstPts: fullPts[0], lastPts: fullPts.at(-1)},
    missing: {frames: missingPts.length, firstPts: missingPts[0], lastPts: missingPts.at(-1)},
    prefixPtsIdentical: true,
    restored: {frames: restoredTsPts.length, firstPts: restoredTsPts[0], lastPts: restoredTsPts.at(-1)},
    restoredPtsIdentical: true,
    restoredMemberSha256: segmentSha256(restoredBytes),
    analysisSession: "fresh_ffprobe",
  };
  // Mantener lista y segmentos; retirar sólo el init declarado por EXT-X-MAP.
  const fmp4Playlist = "/fmp4/index.m3u8";
  const fmp4Init = "/fmp4/init.mp4";
  const digest = (bytes) => createHash("sha256").update(bytes).digest("hex");
  const members = [fmp4Playlist, fmp4Init, "/fmp4/seg00.m4s", "/fmp4/seg01.m4s"];
  const fmp4Hashes = Object.fromEntries(members.map(path => [path, digest(files.get(path))]));
  const observeFmp4 = async () => {
    const start = requests.length;
    const pts = await frameTimes(fmp4Playlist);
    for (const path of members) {
      assert.ok(requests.slice(start).some(row =>
        row.path === path && row.status === 200 && row.bytes === files.get(path).length), path);
    }
    return pts;
  };
  const intactPts = await observeFmp4();
  assert.equal(intactPts.length, 48);
  assert.ok(intactPts.every((value, i) => Number.isFinite(value) && (i === 0 || value > intactPts[i - 1])));

  const initBytes = files.get(fmp4Init);
  const outageStart = requests.length;
  files.delete(fmp4Init);
  try {
    await assert.rejects(frameTimes(fmp4Playlist), error =>
      Number.isInteger(error.code) && error.code !== 0 && /404 Not Found/.test(error.stderr));
    const outage = requests.slice(outageStart);
    assert.ok(outage.some(row => row.path === fmp4Playlist && row.status === 200));
    assert.ok(outage.some(row => row.path === fmp4Init && row.status === 404 && row.bytes === 0));
    assert.ok(outage.every(row => row.path === fmp4Init || row.status === 200));
    for (const path of members.filter(path => path !== fmp4Init)) {
      assert.equal(digest(files.get(path)), fmp4Hashes[path]);
    }
  } finally {
    files.set(fmp4Init, initBytes);
  }

  const restoredPts = await observeFmp4();
  assert.equal(digest(files.get(fmp4Init)), fmp4Hashes[fmp4Init]);
  assert.deepEqual(restoredPts, intactPts);
  const ptsSummary = (pts) => ({frames: pts.length, firstPts: pts[0], lastPts: pts.at(-1)});
  // Un 200 no demuestra que el fragmento tenga sus cuadros: queda sólo styp.
  const finalFragment = members.at(-1);
  const fullFragment = files.get(finalFragment);
  assert.equal(fullFragment.toString("ascii", 4, 8), "styp");
  const prefixLength = fullFragment.readUInt32BE(0);
  assert.ok(prefixLength >= 8 && prefixLength < fullFragment.length);
  const truncated = fullFragment.subarray(0, prefixLength);
  const truncationStart = requests.length;
  files.set(finalFragment, truncated);
  let truncatedPts;
  try {
    truncatedPts = await frameTimes(fmp4Playlist);
    const trace = requests.slice(truncationStart);
    for (const path of members) {
      assert.ok(trace.some(row =>
        row.path === path && row.status === 200 && row.bytes === files.get(path).length), path);
      if (path !== finalFragment) assert.equal(digest(files.get(path)), fmp4Hashes[path]);
    }
    assert.ok(trace.every(row => row.status === 200));
    assert.equal(truncatedPts.length, 24);
    assert.deepEqual(truncatedPts, intactPts.slice(0, 24));
  } finally {
    files.set(finalFragment, fullFragment);
  }
  assert.equal(digest(files.get(finalFragment)), fmp4Hashes[finalFragment]);
  const afterTruncationPts = await observeFmp4();
  assert.deepEqual(afterTruncationPts, intactPts);
  const fmp4FragmentTruncation = {
    member: finalFragment, httpStatus: 200,
    completeBytes: fullFragment.length, truncatedBytes: truncated.length,
    truncatedSha256: digest(truncated),
    truncated: ptsSummary(truncatedPts), restored: ptsSummary(afterTruncationPts),
    prefixPtsIdentical: true,
  };
  const fmp4InitLoss = {
    memberSha256: fmp4Hashes,
    complete: ptsSummary(intactPts),
    missing: {member: fmp4Init, httpStatus: 404, ffprobe: "NONZERO_EXIT"},
    restored: ptsSummary(restoredPts),
    restoredPtsIdentical: true,
  };
  // Mantener URL y bytes, y variar sólo la declaración del servidor.
  const directPath = "/direct.MP4";
  const directBytes = files.get(directPath);
  const directHash = digest(directBytes);
  const inspectDirect = async (contentType) => {
    contentTypes.set(directPath, contentType);
    const response = await fetch(base + directPath);
    assert.equal(response.status, 200);
    assert.equal(response.headers.get("content-type"), contentType);
    assert.equal(digest(Buffer.from(await response.arrayBuffer())), directHash);
    return frameTimes(directPath);
  };
  const directPts = await inspectDirect("video/mp4");
  assert.equal(directPts.length, 48);
  assert.ok(directPts.every((value, i) => Number.isFinite(value) && (i === 0 || value > directPts[i - 1])));
  assert.deepEqual(await inspectDirect("application/octet-stream"), directPts);
  assert.deepEqual(await inspectDirect("video/mp2t"), directPts);

  const directOutageStart = requests.length;
  files.delete(directPath);
  try {
    await assert.rejects(frameTimes(directPath), error =>
      Number.isInteger(error.code) && error.code !== 0 && /404 Not Found/.test(error.stderr));
    assert.ok(requests.slice(directOutageStart).some(row =>
      row.path === directPath && row.status === 404 && row.bytes === 0));
  } finally {
    files.set(directPath, directBytes);
  }
  assert.deepEqual(await inspectDirect("video/mp4"), directPts);
  const directMp4Metadata = {
    bodySha256: directHash,
    correct: "video/mp4",
    generic: "application/octet-stream",
    contradictory: "video/mp2t",
    framesWithBody: directPts.length,
    ptsIdentical: true,
    absentBody: {httpStatus: 404, ffprobe: "NONZERO_EXIT"},
    restored: ptsSummary(directPts),
  };
  // El arnés cambia el contenedor de la misma entrada, sin recodificar.
  const tsInput = join(work, "progressive.ts");
  const fragmentedOutput = join(work, "copy-remux.mp4");
  await run(ffmpeg, ["-nostdin", "-v", "error", "-i", tsInput, "-map", "0:v:0",
    "-map", "0:a:0", "-c", "copy", "-bsf:a", "aac_adtstoasc",
    "-movflags", "+empty_moov+frag_keyframe+default_base_moof", fragmentedOutput],
    {timeout: 20000});
  const originalStreams = async (pathname) => {
    const {stdout} = await run(ffprobe, ["-v", "error", "-show_entries",
      "format=format_name:stream=codec_name,codec_type", "-of", "json", pathname],
      {timeout: 20000});
    const parsed = JSON.parse(stdout);
    return {
      formats: parsed.format.format_name.split(","),
      codecs: parsed.streams.map(item => [item.codec_type, item.codec_name]),
    };
  };
  const inputInfo = await originalStreams(tsInput);
  const outputInfo = await originalStreams(fragmentedOutput);
  assert.ok(inputInfo.formats.includes("mpegts"));
  assert.ok(outputInfo.formats.includes("mp4"));
  assert.deepEqual(inputInfo.codecs, [["video", "h264"], ["audio", "aac"]]);
  assert.deepEqual(outputInfo.codecs, inputInfo.codecs);
  const boxKinds = [];
  const remuxedBytes = readFileSync(fragmentedOutput);
  for (let offset = 0; offset < remuxedBytes.length;) {
    assert.ok(offset + 8 <= remuxedBytes.length);
    const size = remuxedBytes.readUInt32BE(offset);
    assert.ok(size >= 8 && size <= remuxedBytes.length - offset);
    boxKinds.push(remuxedBytes.toString("ascii", offset + 4, offset + 8));
    offset += size;
  }
  assert.deepEqual(boxKinds.slice(0, 2), ["ftyp", "moov"]);
  assert.ok(boxKinds.some((kind, index) => kind === "moof" && boxKinds[index + 1] === "mdat"));
  const videoHashes = async (pathname) => {
    const {stdout} = await run(ffmpeg, ["-nostdin", "-v", "error", "-i", pathname,
      "-map", "0:v:0", "-pix_fmt", "yuv420p", "-f", "framehash", "-hash", "sha256", "-"],
      {timeout: 20000});
    return stdout.split(/\r?\n/).filter(line => !line.startsWith("#") && line.trim())
      .map(line => line.split(",").at(-1).trim());
  };
  const originalHashes = await videoHashes(tsInput);
  assert.ok(originalHashes.every(hash => /^[a-f0-9]{64}$/i.test(hash)));
  assert.equal(originalHashes.length, 48);
  assert.deepEqual(await videoHashes(fragmentedOutput), originalHashes);
  const copyRemux = {
    from: "mpegts", to: "fragmented_mp4", video: "h264", audio: "aac",
    identical_decoded_video_frames: originalHashes.length,
    originals: "synthetic", scope: "ffmpeg_lab_stream_copy_only",
  };
  // Conserva los encabezados repetidos tal como HTTP los entrega.
  const rangeScopes = [
    ["exact", 206, ["Content-Range", "bytes 0-31/256"], 32, true],
    ["exact_unknown_total", 206, ["Content-Range", "bytes 0-31/*"], 32, true],
    ["short_eof", 206, ["Content-Range", "bytes 0-15/16"], 16, true],
    ["short_unknown_total", 206, ["Content-Range", "bytes 0-15/*"], 16, false],
    ["shifted", 206, ["Content-Range", "bytes 1-31/256"], 31, false],
    ["duplicate", 206, ["Content-Range", "bytes 0-31/256", "content-range", "bytes 0-31/256"], 32, false],
    ["body_size", 206, ["Content-Range", "bytes 0-31/256"], 31, false],
    ["encoding", 206, ["Content-Range", "bytes 0-31/256", "Content-Encoding", "gzip"], 32, false],
    ["whole_response", 200, ["Content-Range", "bytes 0-31/256"], 32, false],
    ["missing_range", 206, [], 32, false],
  ];
  const rangeRecords = [];
  for (const [key, status, headers, size, accepted] of rangeScopes) {
    const rangePath = "/codec-range/" + key;
    rangeReplies.set(rangePath, {
      status, payload: directBytes.subarray(0, size),
      headers: [...headers, "Content-Length", String(size), "Content-Type", "video/mp4"],
    });
    const response = await new Promise((ready, reject) => {
      const request = get(base + rangePath, {headers: {Range: "bytes=0-31"}}, (reply) => {
        let length = 0;
        reply.on("data", chunk => { length += chunk.length; });
        reply.on("aborted", () => reject(Error("Range fixture connection lost")));
        reply.on("error", reject);
        reply.on("end", () => {
          const fields = [];
          for (let i = 0; i < reply.rawHeaders.length; i += 2) {
            fields.push({[reply.rawHeaders[i]]: reply.rawHeaders[i + 1]});
          }
          ready({status: reply.statusCode, headers: fields, length});
        });
      });
      request.on("error", reject);
      request.setTimeout(5000, () => request.destroy(Error("Range fixture timed out")));
    });
    rangeRecords.push({key, ...response, accepted});
  }
  const rangeProduct = readFileSync(join(sourceRoot, "components/HomeScreen/CodecProbeTask/CodecProbeTask.brs"), "utf8");
  const rangeRoutines = [...rangeProduct.matchAll(/^function (?:ValidateCodecContentRange|ParseCodecRangeInteger)\([^\n]*\)[\s\S]*?^end function/gmi)];
  assert.equal(rangeRoutines.length, 2);
  const rangeProgram = join(probe, "ranges.brs");
  writeFileSync(rangeProgram, rangeRoutines.map(row => row[0]).join("\n") +
    "\nsub Main()\n    values = " + JSON.stringify(rangeRecords) + "\n" +
    "    for each item in values\n" +
    "        count = ValidateCodecContentRange(item.headers, 0, 31)\n" +
    "        valid = item.status = 206 and count > 0 and count = item.length\n" +
    '        if valid then print item.key + ":true" else print item.key + ":false"\n' +
    "    end for\nend sub\n");
  const rangeArgs = ["-r", probe, rangeProgram];
  const rangeResult = await run(scriptEntry ? process.execPath : brsEntry,
    scriptEntry ? [brsEntry, ...rangeArgs] : rangeArgs, {timeout: 15000});
  assert.equal(rangeResult.stderr, "");
  assert.deepEqual(rangeResult.stdout.trim().split(/\r?\n/),
    rangeRecords.map(item => item.key + ":" + item.accepted));
  const rangeValidation = rangeRecords.map(({key, status, length, accepted}) =>
    ({case: key, status, length, accepted}));
  const absent = await fetch(base+"/absent.ts");
  assert.equal(absent.status,404);
  await absent.arrayBuffer();
  console.log(JSON.stringify({cases,requests,finalSegmentLoss,fmp4InitLoss,fmp4FragmentTruncation,directMp4Metadata,copyRemux,rangeValidation,audioCalibration,scope:"format_selection_and_real_loopback_decode",
    physical:"NOT_RUN", native_video_node:"NOT_RUN"},null,2));
} finally {
  if (server.listening) await new Promise(done=>server.close(done));
  rmSync(work,{recursive:true,force:true});
}
