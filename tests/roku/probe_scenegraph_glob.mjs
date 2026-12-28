/** Contrasta patrones de descubrimiento XML sin modificar el intérprete. */
import assert from "node:assert/strict";
import { mkdtempSync, mkdirSync, readdirSync, realpathSync, rmSync, writeFileSync } from "node:fs";
import { createRequire } from "node:module";
import { tmpdir } from "node:os";
import path from "node:path";

const [brs] = process.argv.slice(2);
assert.ok(brs, "Usage: node probe_scenegraph_glob.mjs BRS_PACKAGE_ROOT");
const packageRoot = realpathSync(brs);
const load = createRequire(path.join(packageRoot, "lib/componentprocessor/index.js"));
const brsVersion = load("../../package.json").version;
const globVersion = load("fast-glob/package.json").version;
assert.equal(brsVersion, "0.45.0");
assert.equal(globVersion, "3.3.3");
const glob = load("fast-glob");
const root = realpathSync(mkdtempSync(path.join(tmpdir(), "xpr SceneGraph ")));
try {
    mkdirSync(path.join(root, "components"));
    writeFileSync(path.join(root, "components/VideoPlayer.xml"),
        '<component name="VideoPlayer" extends="Group" />\n');
    const parts = ["{components,}", "**", "*.xml"];
    const windowsPattern = path.win32.join(...parts);
    const portablePattern = path.posix.join(...parts);
    const guardedRead = (directory, options) => {
        const relative = path.relative(root, path.resolve(root, directory));
        if (path.isAbsolute(relative) || relative === ".." || relative.startsWith(".." + path.sep)) {
            return [];
        }
        return readdirSync(directory, options);
    };
    const options = { cwd: root, deep: 3, fs: { readdirSync: guardedRead } };
    const windowsMatches = glob.sync(windowsPattern, options);
    const portableMatches = glob.sync(portablePattern, options);
    assert.deepEqual(windowsMatches, []);
    assert.deepEqual(portableMatches, ["components/VideoPlayer.xml"]);
    const discovery = await probeComponentProcessor({
        packageRoot, load, glob, root, options,
    });
    assert.deepEqual(discovery.map(({ mode, components }) => [mode, components]), [
        ["native_windows_join_pattern", []],
        ["mixed_pattern", []],
        ["slash_pattern", ["videoplayer"]],
    ]);
    console.log(JSON.stringify({
        brs_version: brsVersion, fast_glob_version: globVersion,
        scenario: "synthetic_win32_pattern_on_local_host",
        windows_pattern: windowsPattern, windows_matches: windowsMatches,
        portable_pattern: portablePattern, portable_matches: portableMatches,
        discovery,
        native_windows: "NOT_RUN", historical_root_cause: "NOT_CONFIRMED",
    }, null, 2));
} finally {
    rmSync(root, { recursive: true, force: true });
}
