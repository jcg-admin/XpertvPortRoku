/** Comprueba descubrimiento XML antes de ejecutar suites SceneGraph. */
import { spawnSync } from "node:child_process";
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [cli] = process.argv.slice(2);
if (!cli || process.argv.length !== 3) {
    console.error("Usage: node check_scenegraph_prerequisite.mjs BRS_CLI_JS");
    process.exitCode = 2;
} else {
    const root = mkdtempSync(join(tmpdir(), "xpr scenegraph "));
    try {
        mkdirSync(join(root, "components"));
        writeFileSync(join(root, "manifest"), "title=XPR SceneGraph smoke\nmajor_version=1\n");
        writeFileSync(join(root, "components/XprSmoke.xml"),
            '<component name="XprSmoke" extends="Group"><interface>' +
            '<field id="xprSmokeToken" type="string" value="xml-fixture" />' +
            '</interface></component>\n');
        const program = join(root, "probe.brs");
        writeFileSync(program, [
            "sub Main()",
            '    node = CreateObject("roSGNode", "XprSmoke")',
            "    if node = invalid then return",
            '    if node.xprSmokeToken = "xml-fixture" then print "PASS SCENEGRAPH_XML_DISCOVERY"',
            "end sub", "",
        ].join("\n"));
        const child = spawnSync(process.execPath, [resolve(cli), "-r", root, program], {
            encoding: "utf8", timeout: 15000,
        });
        process.stdout.write(child.stdout ?? "");
        process.stderr.write(child.stderr ?? "");
        const markers = (child.stdout ?? "").split(/\r?\n/)
            .filter(line => line === "PASS SCENEGRAPH_XML_DISCOVERY");
        if (child.error || child.status !== 0 || child.stderr || markers.length !== 1) {
            console.error("NOT_RUN SCENEGRAPH_XML_DISCOVERY: brs did not prove the custom XML component. " +
                "Keep this log; do not interpret missing suite cases as product failures.");
            console.error("Simulator exit: " + (child.status ?? "unknown"));
            if (child.error) console.error(child.error.message);
            process.exitCode = 1;
        }
    } finally {
        rmSync(root, { recursive: true, force: true });
    }
}
