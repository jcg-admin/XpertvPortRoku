import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { copyFileSync, mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const source = dirname(fileURLToPath(import.meta.url));
const bash = spawnSync("bash", ["--version"], { encoding: "utf8" });

for (const mode of ["legacy", "composed", "relative", "split-without-root"]) test(`private Node replay: ${mode}`,
    { skip: (bash.status !== 0 || process.versions.node !== "22.16.0") && "Use Bash and Node 22.16.0" },
    () => {
        const root = mkdtempSync(join(tmpdir(), "xpr private Node "));
        const put = (file, contents) => {
            mkdirSync(dirname(file), { recursive: true });
            writeFileSync(file, contents);
        };
        try {
            const work = join(root, "worktree");
            const toolRoot = join(root, "toolchain with spaces");
            const localTests = join(work, "tests/roku");
            mkdirSync(localTests, { recursive: true });
            for (const name of ["replay_sessions.sh", "check_scenegraph_prerequisite.mjs"]) {
                copyFileSync(join(source, name), join(localTests, name));
            }
            put(join(toolRoot, "brs/node_modules/brs/bin/cli.js"),
                'if (process.argv.includes("--version")) console.log("0.45.0");' +
                'else console.log("PASS SCENEGRAPH_XML_DISCOVERY");');
            put(join(toolRoot, "bsc/node_modules/brighterscript/dist/cli.js"), 'console.log("0.73.9");');
            put(join(work, ".agents/workspace/product-characterization/runs/" +
                "w01-characterization-execution/receipts/replay.sh"), `
set -eu
brs="$tools/brs/node_modules/.bin/brs"
bsc="$tools/bsc/node_modules/.bin/bsc"
"$brs" --version
"$bsc" --version
"$brs" -r "synthetic fixture" "historical.brs"
exit 73
`);
            const results = join(root, "new results");
            const composed = join(root, "composed source");
            let override = "";
            if (mode === "composed" || mode === "relative") {
                put(join(composed, "manifest"), "title=Source fixture");
                put(join(composed, "source/main.brs"), "");
                put(join(composed, "components/VideoPlayer/VideoPlayer.xml"), "<component/>");
                override = mode === "composed" ? composed : "relative-source";
                const recipe = join(work, ".agents/workspace/product-characterization/runs/" +
                    "w01-characterization-execution/receipts/replay.sh");
                writeFileSync(recipe, [
                    "set -eu",
                    'channel="$PWD/XuperTV Roku vmanguangua fixed"',
                    '[[ -f "$channel/manifest" ]] || exit 74',
                    'printf "%s\n" "$channel"',
                    "exit 73",
                ].join("\n") + "\n");
            }
            if (mode === "split-without-root") mkdirSync(join(work, "xupertv-app/src"), { recursive: true });
            const result = spawnSync("bash", [join(localTests, "replay_sessions.sh")], {
                cwd: work, env: { ...process.env, tools: toolRoot, results,
                    XPR_ROKU_SOURCE_ROOT: override, XPR_NODE_EXE: process.execPath, XPR_SCENEGRAPH_ADAPTER: "off", coverage: "off" },
                encoding: "utf8", timeout: 15000,
            });
            assert.ifError(result.error);
            if (mode === "relative" || mode === "split-without-root") {
                assert.equal(result.status, 1, result.stderr);
                assert.match(result.stderr, /NOT_RUN.*absolute composed source/);
                return;
            }
            assert.equal(result.status, 73, result.stderr);
            if (mode === "composed") {
                assert.ok(result.stdout.includes(composed));
                return;
            }
            assert.match(result.stdout, /0\.45\.0\s+0\.73\.9\s+PASS SCENEGRAPH_XML_DISCOVERY/);
        } finally {
            rmSync(root, { recursive: true, force: true });
        }
    });
