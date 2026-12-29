/** Contrasta patrones de descubrimiento XML sin modificar el intérprete. */
import assert from "node:assert/strict";
import { mkdtempSync, mkdirSync, readFileSync, readdirSync, realpathSync, rmSync, writeFileSync } from "node:fs";
import { createRequire } from "node:module";
import { tmpdir } from "node:os";
import path from "node:path";
import vm from "node:vm";

async function probeComponentProcessor({ packageRoot, load, glob, root, options }) {
    const filename = path.join(packageRoot, "lib/componentprocessor/index.js");
    const source = readFileSync(filename, "utf8");
    const winRoot = "X:/synthetic package";
    const windowsPrefix = path.win32.normalize(winRoot);
    const modes = new Map([
        ["native_windows_join_pattern", (...parts) => path.win32.join(...parts)],
        ["mixed_pattern", (...[base, ...rest]) =>
            path.win32.normalize(base) + "/" + path.win32.join(...rest)],
        ["slash_pattern", (...parts) => path.posix.join(...parts)],
    ]);
    const outcome = [];
    if (path.sep === "/") {
        const actual = await load(filename).getComponentDefinitionMap(root);
        assert.deepEqual([...actual.keys()], ["videoplayer"]);
    }
    for (const [mode, join] of modes) {
        let observedPattern;
        const projectFixturePattern = (absolutePattern, globOptions) => {
            observedPattern = absolutePattern;
            assert.deepEqual(globOptions, {});
            const prefix = [windowsPrefix, winRoot].find(base => absolutePattern.startsWith(base));
            assert.ok(prefix, "Expected the explicitly simulated Windows drive");
            const suffix = absolutePattern.slice(prefix.length);
            assert.match(suffix, /^[/\\]/);
            assert.ok(!suffix.includes(".."));
            // Proyecta sólo la raíz simulada al fixture local. Conserva los
            // separadores de los segmentos del patrón después de esa raíz.
            return glob.sync(suffix.slice(1), { ...options, absolute: true });
        };
        const exports = {};
        const wrapper = vm.runInThisContext("(function(exports, require) {" + source + "\n})", { filename });
        wrapper(exports, (name) => {
            if (name === "path") return { ...path, join };
            if (name === "fast-glob") return { ...glob, sync: projectFixturePattern };
            return load(name);
        });
        const definitions = await exports.getComponentDefinitionMap(winRoot);
        outcome.push({ mode, pattern: observedPattern, components: [...definitions.keys()] });
    }
    return outcome;
}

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
    mkdirSync(path.join(root, "components/VideoPlayer"), { recursive: true });
    writeFileSync(path.join(root, "components/VideoPlayer/VideoPlayer.xml"),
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
    assert.deepEqual(portableMatches, ["components/VideoPlayer/VideoPlayer.xml"]);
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
        unmodified_local_processor: path.sep === "/" ? "PASS" : "NOT_RUN",
        discovery_projection: "simulated_drive_mapped_to_guarded_local_fixture",
        native_windows: "NOT_RUN", historical_root_cause: "NOT_CONFIRMED",
    }, null, 2));
} finally {
    rmSync(root, { recursive: true, force: true });
}
