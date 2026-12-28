/** Ejecuta brs fijado con descubrimiento XML portable, sólo para pruebas. */
import { spawnSync } from "node:child_process";
import { createHash } from "node:crypto";
import { cpSync, lstatSync, mkdtempSync, readFileSync, realpathSync, rmSync, writeFileSync } from "node:fs";
import { createRequire } from "node:module";
import { tmpdir } from "node:os";
import path from "node:path";

const processor = path.join("brs", "lib", "componentprocessor", "index.js");
const originalDigest = "c4ec4c070d07d89b2cefc4834917e525b8d4fc87978ea29cbc04315b1bc81858";
const originalGlob = '    const componentsPattern = path.join(rootDir, searchString, "**", "*.xml");\n'
    + '    const xmlFiles = fg.sync(componentsPattern, {});';
const portableGlob = '    const componentsPattern = ["components", ...additionalDirs]\n'
    + '        .map(directory => path.posix.join(directory.split(path.sep).join("/"), "**", "*.xml"));\n'
    + '    const xmlFiles = fg.sync(componentsPattern, { cwd: rootDir || ".", absolute: true });';
const originalRelative = "path.posix.relative(rootDir, xmlPath)";
const portableRelative = `path.posix.relative(
                path.resolve(rootDir).split(path.sep).join("/"),
                path.resolve(xmlPath).split(path.sep).join("/"))`;

function verifyAndAdapt(file) {
    const bytes = readFileSync(file);
    if (createHash("sha256").update(bytes).digest("hex") !== originalDigest) {
        throw Error("Unsupported brs component processor bytes");
    }
    const code = bytes.toString("utf8");
    for (const fragment of [originalGlob, originalRelative]) {
        if (code.split(fragment).length !== 2) throw Error("Unexpected brs component processor structure");
    }
    writeFileSync(file, code.replace(originalGlob, portableGlob).replace(originalRelative, portableRelative));
}

function run(entry, argumentsForBrs) {
    if (!entry || !path.isAbsolute(entry)) throw Error("Expected an absolute brs CLI entry");
    const canonical = realpathSync(entry);
    const modules = path.resolve(path.dirname(canonical), "..", "..");
    if (canonical !== path.join(modules, "brs", "bin", "cli.js")
            || path.basename(modules) !== "node_modules" || !argumentsForBrs.length) {
        throw Error("Expected node_modules/brs/bin/cli.js and explicit brs arguments");
    }
    const temporary = mkdtempSync(path.join(tmpdir(), "xpr-brs-xml-"));
    try {
        const copiedModules = path.join(temporary, "node_modules");
        cpSync(modules, copiedModules, { recursive: true, filter: source => {
            if (path.basename(source) === ".bin") return false;
            if (lstatSync(source).isSymbolicLink()) throw Error("Unsupported symlink in brs dependency tree");
            return true;
        }});
        const file = path.join(copiedModules, processor);
        const load = createRequire(file);
        if (load("../../package.json").version !== "0.45.0"
                || load("fast-glob/package.json").version !== "3.3.3") {
            throw Error("Unsupported brs or fast-glob version");
        }
        verifyAndAdapt(file);
        const env = Object.fromEntries(Object.entries(process.env)
            .filter(([key]) => !["NODE_PATH", "NODE_OPTIONS"].includes(key.toUpperCase())));
        const result = spawnSync(process.execPath,
            [path.join(copiedModules, "brs", "bin", "cli.js"), ...argumentsForBrs],
            { env, stdio: "inherit", timeout: 120_000 });
        if (result.error) throw result.error;
        if (result.signal || result.status === null) throw Error("brs did not return an exit code");
        return result.status;
    } finally {
        rmSync(temporary, { recursive: true, force: true, maxRetries: 3, retryDelay: 50 });
    }
}

try {
    const [entry, ...args] = process.argv.slice(2);
    process.exitCode = run(entry, args);
} catch (error) {
    console.error("SceneGraph adapter: " + error.message);
    process.exitCode = 2;
}
