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

function inspectProcessor(file) {
    const load = createRequire(file);
    const brsVersion = load("../../package.json").version;
    const globVersion = load("fast-glob/package.json").version;
    if (brsVersion !== "0.45.0" || globVersion !== "3.3.3") {
        throw Error("Unsupported brs or fast-glob version");
    }
    const bytes = readFileSync(file);
    const digest = createHash("sha256").update(bytes).digest("hex");
    if (digest !== originalDigest) {
        throw Error("Unsupported brs component processor bytes");
    }
    const code = bytes.toString("utf8");
    for (const fragment of [originalGlob, originalRelative]) {
        if (code.split(fragment).length !== 2) throw Error("Unexpected brs component processor structure");
    }
    return { code, record: {
        status: "VERIFIED_BYTES_ONLY", brs_version: brsVersion, fast_glob_version: globVersion,
        component_processor_sha256: digest, adapter_execution: "NOT_RUN",
    }};
}

function modulesFor(entry) {
    if (!entry || !path.isAbsolute(entry)) throw Error("Expected an absolute brs CLI entry");
    const canonical = realpathSync(entry);
    const modules = path.resolve(path.dirname(canonical), "..", "..");
    if (canonical !== path.join(modules, "brs", "bin", "cli.js")
            || path.basename(modules) !== "node_modules") {
        throw Error("Expected node_modules/brs/bin/cli.js");
    }
    return modules;
}

function run(entry, argumentsForBrs) {
    const modules = modulesFor(entry);
    if (!argumentsForBrs.length) throw Error("Expected explicit brs arguments");
    const temporary = mkdtempSync(path.join(tmpdir(), "xpr-brs-xml-"));
    try {
        const copiedModules = path.join(temporary, "node_modules");
        cpSync(modules, copiedModules, { recursive: true, filter: source => {
            if (path.basename(source) === ".bin") return false;
            if (lstatSync(source).isSymbolicLink()) throw Error("Unsupported symlink in brs dependency tree");
            return true;
        }});
        const file = path.join(copiedModules, processor);
        const { code } = inspectProcessor(file);
        writeFileSync(file, code.replace(originalGlob, portableGlob).replace(originalRelative, portableRelative));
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
    if (entry === "--audit") {
        if (args.length !== 1) throw Error("Usage: --audit ABSOLUTE_BRS_JS_ENTRY");
        console.log(JSON.stringify(inspectProcessor(path.join(modulesFor(args[0]), processor)).record));
    } else {
        process.exitCode = run(entry, args);
    }
} catch (error) {
    console.error("SceneGraph adapter: " + error.message);
    process.exitCode = 2;
}
