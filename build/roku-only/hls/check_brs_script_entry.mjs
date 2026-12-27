/** Comprueba la entrada JS sin depender de un shim ejecutable. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const [cli, phase, ffmpeg = "ffmpeg", ffprobe = "ffprobe"] = process.argv.slice(2);
assert.ok(cli && ["red", "green"].includes(phase));
const lab = mkdtempSync(join(tmpdir(), "xpr-brs-script-entry-"));
try {
    const wrapper = join(lab, "brs-entry.mjs");
    writeFileSync(wrapper, "import " + JSON.stringify(pathToFileURL(resolve(cli)).href) + ";\n", {mode: 0o600});
    const runner = fileURLToPath(new URL("run_direct_media.mjs", import.meta.url));
    const result = spawnSync(process.execPath, [runner, wrapper, ffmpeg, ffprobe], {
        encoding: "utf8", timeout: 120000,
    });
    assert.ifError(result.error);
    if (phase === "red") {
        assert.notEqual(result.status, 0);
        assert.match(result.stderr, /EACCES/);
        console.log("RED: non-executable BRS script rejected with EACCES");
    } else {
        assert.equal(result.status, 0, result.stderr);
        const data = JSON.parse(result.stdout);
        assert.equal(data.cases.length, 4);
        assert.ok(data.requests.some(row => row.path.startsWith("/ts/seg") && row.status === 200));
        assert.ok(data.requests.some(row => row.path.startsWith("/fmp4/seg") && row.status === 200));
        assert.equal(data.physical, "NOT_RUN");
        assert.equal(data.native_video_node, "NOT_RUN");
        console.log("GREEN: non-executable BRS script; 4 media cases, " + data.requests.length + " loopback requests; physical NOT_RUN");
    }
} finally {
    rmSync(lab, {recursive: true, force: true});
}
