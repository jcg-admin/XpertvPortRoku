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
