import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { cpSync, mkdtempSync, mkdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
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
            '<component name="Probe" extends="Group"><script type="text/brightscript" uri="Probe.brs" /><script type="text/brightscript" uri="pkg:/components/ProbeHelper.brs" /></component>');
        writeFileSync(path.join(root, "components", "Probe.brs"), "sub init()\n print ProbeHelper()\nend sub\n");
        writeFileSync(path.join(root, "components", "ProbeHelper.brs"), 'function ProbeHelper()\n return "component_init"\nend function\n');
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

test("rejects unsupported processor bytes without changing the supplied copy", () => {
    const root = mkdtempSync(path.join(tmpdir(), "xpr-brs-drift-"));
    try {
        const modules = path.join(root, "node_modules");
        cpSync(path.resolve(path.dirname(entry), "..", ".."), modules, {
            recursive: true,
            filter: source => path.basename(source) !== ".bin",
        });
        const processor = path.join(modules, "brs", "lib", "componentprocessor", "index.js");
        const changed = readFileSync(processor, "utf8") + "\n// fixture drift\n";
        writeFileSync(processor, changed);
        const copiedEntry = path.join(modules, "brs", "bin", "cli.js");
        const result = spawnSync(process.execPath, [adapter, copiedEntry, "--version"],
            { encoding: "utf8", timeout: 30000 });
        assert.equal(result.status, 2);
        assert.match(result.stderr, /Unsupported brs component processor bytes/);
        assert.equal(result.stdout, "");
        const audit = spawnSync(process.execPath, [adapter, "--audit", copiedEntry],
            { encoding: "utf8", timeout: 30000 });
        assert.equal(audit.status, 2);
        assert.match(audit.stderr, /Unsupported brs component processor bytes/);
        assert.equal(audit.stdout, "");
        assert.equal(readFileSync(processor, "utf8"), changed);
    } finally {
        rmSync(root, {recursive: true, force: true});
    }
});

test("audits original inputs without starting or changing brs", () => {
    const result = spawnSync(process.execPath, [adapter, "--audit", entry], { encoding: "utf8", timeout: 30000 });
    assert.equal(result.status, 0, result.stderr);
    assert.equal(result.stderr, "");
    const record = JSON.parse(result.stdout);
    assert.equal(record.status, "VERIFIED_BYTES_ONLY");
    assert.equal(record.adapter_execution, "NOT_RUN");
    const processor = path.resolve(path.dirname(entry), "../lib/componentprocessor/index.js");
    assert.match(readFileSync(processor, "utf8"), /componentsPattern = path\.join/);
});
