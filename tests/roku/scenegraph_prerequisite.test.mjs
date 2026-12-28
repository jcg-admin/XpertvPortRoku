import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const smoke = fileURLToPath(new URL("check_scenegraph_prerequisite.mjs", import.meta.url));

test("require XML discovery even when the simulator exits zero", () => {
    const root = mkdtempSync(join(tmpdir(), "xpr prerequisite "));
    try {
        const cli = join(root, "mock brs CLI.cjs");
        for (const found of [false, true]) {
            writeFileSync(cli, `
                const [flag, root, main] = process.argv.slice(2);
                const fs = require("node:fs");
                const path = require("node:path");
                if (flag !== "-r" || !fs.existsSync(path.join(root,"components","XprSmoke.xml")) ||
                    !fs.existsSync(main)) process.exit(3);
                process.stdout.write(${JSON.stringify(found
                    ? "PASS SCENEGRAPH_XML_DISCOVERY\r\n"
                    : "Unknown component XprSmoke\r\n")});
            `);
            const result = spawnSync(process.execPath, [smoke, cli], { encoding: "utf8", timeout: 5000 });
            assert.ifError(result.error);
            if (found) {
                assert.equal(result.status, 0, result.stderr);
                assert.match(result.stdout, /PASS SCENEGRAPH_XML_DISCOVERY/);
            } else {
                assert.equal(result.status, 1, result.stderr);
                assert.match(result.stderr, /NOT_RUN SCENEGRAPH_XML_DISCOVERY/);
                assert.match(result.stdout, /Unknown component XprSmoke/);
            }
        }
    } finally {
        rmSync(root, { recursive: true, force: true });
    }
});

test("use an adapter only when passed explicitly and preserve failures", () => {
    const root = mkdtempSync(join(tmpdir(), "xpr adapter path "));
    try {
        const cli = join(root, "brs stub.cjs");
        const adapter = join(root, "adapted runner.mjs");
        writeFileSync(cli, 'console.log("unknown XML");\n');
        writeFileSync(adapter, `
            import assert from "node:assert/strict";
            const [cli, flag, channel, script] = process.argv.slice(2);
            assert.equal(cli, ${JSON.stringify(cli)});
            assert.equal(flag, "-r");
            assert.ok(channel.includes("xpr scenegraph "));
            assert.ok(script.endsWith("probe.brs"));
            console.log("PASS SCENEGRAPH_XML_DISCOVERY");
        `);
        const run = (...args) => spawnSync(process.execPath, [smoke, cli, ...args],
            { encoding: "utf8", timeout: 5000 });
        assert.equal(run().status, 1);
        const adapted = run("--adapter", adapter);
        assert.equal(adapted.status, 0, adapted.stderr);
        writeFileSync(adapter, 'console.log("PASS SCENEGRAPH_XML_DISCOVERY"); process.exitCode = 7;\n');
        const failed = run("--adapter", adapter);
        assert.equal(failed.status, 1, failed.stderr);
        assert.match(failed.stderr, /Simulator exit: 7/);
    } finally {
        rmSync(root, { recursive: true, force: true });
    }
});
