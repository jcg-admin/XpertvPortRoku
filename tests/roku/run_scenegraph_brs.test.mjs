import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, mkdirSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { test } from "node:test";

const entry = process.env.XPR_TEST_BRS_ENTRY;
assert.ok(entry && path.isAbsolute(entry), "Set XPR_TEST_BRS_ENTRY to the pinned brs CLI JavaScript entry");
const adapter = fileURLToPath(new URL("./run_scenegraph_brs.mjs", import.meta.url));

test("discovers custom XML and runs its relative BrightScript in a literal root", () => {
    const root = mkdtempSync(path.join(tmpdir(), "xpr [literal] package "));
    try {
        mkdirSync(path.join(root, "components"));
        writeFileSync(path.join(root, "manifest"), "title=Test\nmajor_version=1\n");
        writeFileSync(path.join(root, "components", "Probe.xml"),
            '<component name="Probe" extends="Group"><script type="text/brightscript" uri="Probe.brs" /></component>');
        writeFileSync(path.join(root, "components", "Probe.brs"), "sub init()\n print \"component_init\"\nend sub\n");
        const script = path.join(root, "Main.brs");
        writeFileSync(script, 'sub Main()\n node = CreateObject("roSGNode", "Probe")\n print node.subtype()\nend sub\n');
        const observed = spawnSync(process.execPath, [adapter, entry, "-r", root, script],
            {encoding: "utf8", timeout: 30000});
        assert.equal(observed.status, 0, observed.stderr);
        assert.equal(observed.stderr, "");
        assert.deepEqual(observed.stdout.trim().split(/\r?\n/).map(line => line.trim()), ["component_init", "Probe"]);
    } finally {
        rmSync(root, {recursive: true, force: true});
    }
});

test("rejects a relative interpreter before launching it", () => {
    const observed = spawnSync(process.execPath, [adapter, "brs/bin/cli.js", "--version"],
        {encoding: "utf8", timeout: 30000});
    assert.equal(observed.status, 2);
    assert.match(observed.stderr, /absolute brs CLI/);
    assert.equal(observed.stdout, "");
});
