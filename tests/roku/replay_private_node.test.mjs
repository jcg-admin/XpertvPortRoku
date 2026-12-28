import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { copyFileSync, mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const source = dirname(fileURLToPath(import.meta.url));
const bash = spawnSync("bash", ["--version"], { encoding: "utf8" });

test("private Node drives the replay without npm shell shims",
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
            const result = spawnSync("bash", [join(localTests, "replay_sessions.sh")], {
                cwd: work, env: { ...process.env, tools: toolRoot, results,
                    XPR_NODE_EXE: process.execPath, XPR_SCENEGRAPH_ADAPTER: "off", coverage: "off" },
                encoding: "utf8", timeout: 15000,
            });
            assert.ifError(result.error);
            assert.equal(result.status, 73, result.stderr);
            assert.match(result.stdout, /0\.45\.0\s+0\.73\.9\s+PASS SCENEGRAPH_XML_DISCOVERY/);
        } finally {
            rmSync(root, { recursive: true, force: true });
        }
    });
