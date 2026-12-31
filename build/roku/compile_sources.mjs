/** Compila BrightScript de producción sin staging, ZIP ni despliegue. */
import { spawnSync } from "node:child_process";
import { createHash } from "node:crypto";
import { lstatSync, mkdirSync, mkdtempSync, readdirSync, readFileSync, realpathSync, rmSync, writeFileSync } from "node:fs";
import { createRequire } from "node:module";
import { tmpdir } from "node:os";
import { dirname, join, relative, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { parseArgs } from "node:util";

const here = dirname(fileURLToPath(import.meta.url));
const root = resolve(here, "../..");
const profile = join(here, "compile-profile.json");
const publishedLock = join(root, "build/toolchain/bsc/package-lock.json");
// Conserva los mismos globs del BrighterScript fijado; ahora son explícitos.
const compileGlobs = ["source/**/*.*", "components/**/*.*", "images/**/*.*", "locale/**/*", "manifest"];
const sourceDirectories = ["source", "components", "images", "locale"];
const compileOptions = { files: compileGlobs, plugins: [], createPackage: false,
  copyToStaging: false, deploy: false };
const hash = (bytes) => createHash("sha256").update(bytes).digest("hex");
const expectedKeys = ["copyToStaging", "createPackage", "deploy", "node", "purpose", "schema"];

export function validatePolicy(policy) {
  if (!policy || Object.keys(policy).sort().join() !== expectedKeys.join()
      || policy.schema !== "xpr_roku_source_compile_v1" || policy.purpose !== "source_validation"
      || policy.node !== "22.16.0" || policy.createPackage !== false
      || policy.copyToStaging !== false || policy.deploy !== false) {
    throw new Error("Source validation requires package, staging and deployment to be disabled");
  }
}

export function compilerArgs(config) {
  // Sólo se usa una configuración escrita y controlada por este ejecutor.
  return ["--project", config, "--create-package=false", "--copy-to-staging=false",
    "--deploy=false", "--diagnostic-level=warn", "--noColor"];
}

export function verifyLock(expected, actual) {
  if (!expected.equals(actual)) throw new Error("Installed toolchain lock differs from the repository");
  const installed = JSON.parse(expected).packages["node_modules/brighterscript"];
  if (!installed?.integrity || installed.version !== "0.73.9") {
    throw new Error("Unexpected BrighterScript lock identity");
  }
  return installed.version;
}

export function flags(argv) {
  const { values } = parseArgs({
    args: argv,
    options: {
      source: { type: "string" },
      "independent-revision": { type: "string" },
      "bootstrap-revision": { type: "string" },
      "bootstrap-entry-identity": { type: "boolean" },
      "library-revision": { type: "string" },
      toolchain: { type: "string" },
    },
    strict: true,
  });
  if (!values.toolchain) throw new Error("Pass --toolchain with the locked BSC installation directory");
  const revision = values["independent-revision"];
  if (revision !== undefined) {
    if (!/^[a-f0-9]{40}$/.test(revision)) throw new Error("Expected an exact Git commit");
    if (values.source !== undefined) throw new Error("Independent and composed inputs are separate");
  }
  const bootstrapRevision = values["bootstrap-revision"];
  const bootstrapIdentity = values["bootstrap-entry-identity"] === true;
  if (bootstrapIdentity && bootstrapRevision === undefined) {
    throw new Error("Bootstrap identity requires --bootstrap-revision");
  }
  if (bootstrapRevision !== undefined) {
    if (!/^[a-f0-9]{40}$/.test(bootstrapRevision)) throw new Error("Expected an exact Git commit");
    if (values.source !== undefined || revision !== undefined) {
      throw new Error("Bootstrap validation requires its own exact Git input");
    }
  }
  const libraryRevision = values["library-revision"];
  if (libraryRevision !== undefined) {
    if (!/^[a-f0-9]{40}$/.test(libraryRevision)) throw new Error("Expected an exact Git commit");
    if ([values.source, revision, bootstrapRevision].some(value => value !== undefined)) {
      throw new Error("Library validation requires its own exact Git input");
    }
  }
  return { ...values, source: values.source ?? join(root, "xupertv-roku"),
    revision, bootstrapRevision, libraryRevision, bootstrapIdentity };
}

function invoke(compiler, args, cwd) {
  const result = spawnSync(process.execPath, [compiler, ...args], {
    cwd,
    encoding: "utf8",
    timeout: 120_000,
    maxBuffer: 8 * 1024 * 1024,
    env: { ...process.env, NODE_OPTIONS: "", NODE_PATH: "" },
  });
  if (result.error) throw result.error;
  if (result.status !== 0 || result.stderr || /\b(?:warning|error) BS\d+/i.test(result.stdout)) {
    throw new Error(`BrighterScript rejected source validation:\n${result.stdout}\n${result.stderr}`);
  }
  return result.stdout.trim();
}

function inspectSourceRoot(path) {
  const source = realpathSync(path);
  const manifest = lstatSync(join(source, "manifest"));
  if (manifest.isSymbolicLink()) {
    throw new Error("Symbolic links are not admitted in the Roku source tree");
  }
  if (!manifest.isFile()) throw new Error("Expected a complete Roku source root");
  const paths = ["manifest"];
  const pending = [];
  for (const name of sourceDirectories) {
    const entry = lstatSync(join(source, name), { throwIfNoEntry: false });
    if (!entry && (name === "images" || name === "locale")) continue;
    if (entry?.isSymbolicLink()) {
      throw new Error("Symbolic links are not admitted in the Roku source tree");
    }
    if (!entry?.isDirectory()) throw new Error("Expected a complete Roku source root");
    pending.push(name);
  }
  while (pending.length) {
    const current = pending.pop();
    for (const entry of readdirSync(join(source, current), { withFileTypes: true })) {
      const name = `${current}/${entry.name}`;
      if (entry.isSymbolicLink()) {
        throw new Error("Symbolic links are not admitted in the Roku source tree");
      }
      if (entry.isDirectory()) pending.push(name);
      else if (entry.isFile()) paths.push(name);
      else throw new Error("Unexpected Roku source file type");
    }
  }
  return { source, paths: paths.sort() };
}

export function validateSourceRoot(path) {
  return inspectSourceRoot(path).source;
}

function snapshot(path, profileDigest) {
  const { source, paths } = inspectSourceRoot(path);
  // Cubre las entradas de los globs y todos los archivos regulares en sus raíces.
  const members = paths.map((name) => [name, hash(readFileSync(join(source, name)))]);
  const settings = [profileDigest, compileOptions, compilerArgs("<generated-config>")];
  return { source, files: members.length, digest: hash(JSON.stringify([settings, members])) };
}

function git(...args) {
  const env = Object.fromEntries(Object.entries(process.env).filter(([key]) => !/^GIT_/i.test(key)));
  const result = spawnSync("git", ["-c", "protocol.allow=never", ...args], {
    cwd: root, env: { ...env, GIT_NO_REPLACE_OBJECTS: "1", GIT_NO_LAZY_FETCH: "1",
      GIT_TERMINAL_PROMPT: "0" }, timeout: 30_000, maxBuffer: 64 * 1024 * 1024,
  });
  if (result.error || result.status !== 0) throw new Error("Cannot read exact local Git inputs");
  return result.stdout;
}

export function validateProjectConfig(bytes) {
  const text = bytes.toString();
  const config = JSON.parse(text);
  // Los cuatro campos son planos y sus valores no contienen comillas ni dos puntos.
  // Rechaza claves repetidas antes de entregar los bytes originales al compilador.
  const fields = text.match(/"(?:[^"\\]|\\.)*"\s*:/g);
  if (fields?.length !== 4 || !config || Object.keys(config).sort().join() !== "copyToStaging,createPackage,deploy,rootDir"
      || config.rootDir !== "src" || config.copyToStaging !== false
      || config.createPackage !== false || config.deploy !== false) {
    throw new Error("Expected a source-only Roku project config with rootDir src");
  }
}

const bootstrapPrefix = "src/components/BootstrapScene/BootstrapScene";
const bootstrapMembers = new Set([
  "bsconfig.json", "src/manifest", "src/source/Main.brs", bootstrapPrefix + ".brs", bootstrapPrefix + ".xml",
  "src/images/icon_focus_hd.png", "src/images/icon_side_hd.png",
  "src/images/splash_fhd.jpg", "src/images/splash_hd.jpg",
]);

export function checkBootstrapMembers(paths) {
  const members = paths.filter(path => path !== "src/NOTICE.txt");
  if (members.length !== bootstrapMembers.size || new Set(members).size !== bootstrapMembers.size
      || members.some(path => !bootstrapMembers.has(path))) {
    throw new Error("Expected only the exact bootstrap host source members");
  }
}

export function bootstrapEntry(bytes, identity = false) {
  const text = bytes.toString("utf8");
  const site = identity
    ? /^([ \t]*scene = screen\.CreateScene\()"BootstrapScene"(\)[ \t]*)(?=\r?$)/gm
    : /^([ \t]*scene = screen\.CreateScene\()"MainScene"(\)[ \t]*)(?=\r?$)/gm;
  if (!Buffer.from(text).equals(bytes)
      || [...text.matchAll(site)].length !== 1
      || [...text.matchAll(/\bCreateScene\b/gi)].length !== 1) {
    throw new Error(identity ? "Expected one exact canonical BootstrapScene creation site"
      : "Expected one exact legacy MainScene creation site");
  }
  if (identity) return bytes;
  return Buffer.from(text.replace(site, '$1"BootstrapScene"$2'));
}

export function validateBootstrapXml(bytes, createParser) {
  const issue = "Expected the exact BootstrapScene declaration and script";
  const xml = bytes.toString("utf8");
  if (!Buffer.from(xml).equals(bytes)) throw new Error(issue);
  const parser = createParser(true, { strictEntities: true, xmlns: true });
  let depth = 0;
  let roots = 0;
  let scripts = 0;
  const reject = () => { throw new Error(issue); };
  parser.onerror = reject;
  parser.ondoctype = reject;
  const attributeNames = new Set();
  parser.onopentagstart = () => { attributeNames.clear(); };
  parser.onattribute = ({ name }) => {
    if (attributeNames.has(name) || name === "xmlns" || name.includes(":")) reject();
    attributeNames.add(name);
  };
  parser.onopentag = ({ name, attributes }) => {
    if (depth === 0) {
      roots++;
      if (name !== "component" || attributes.name?.value !== "BootstrapScene"
          || attributes.extends?.value !== "Scene") reject();
    }
    if (name.toLowerCase() === "script") {
      scripts++;
      if (depth !== 1 || name !== "script" || attributes.type?.value !== "text/brightscript"
          || attributes.uri?.value !== "pkg:/components/BootstrapScene/BootstrapScene.brs") reject();
    }
    depth++;
  };
  parser.onclosetag = () => { depth--; };
  parser.write(xml).close();
  if (roots !== 1 || scripts !== 1 || depth !== 0) reject();
}

function pinnedXmlParser(toolchain, lock) {
  const expected = JSON.parse(lock).packages["node_modules/sax"];
  const pkg = join(toolchain, "node_modules/sax");
  const entry = realpathSync(join(pkg, "lib/sax.js"));
  const meta = JSON.parse(readFileSync(join(pkg, "package.json"), "utf8"));
  if (meta.name !== "sax" || !expected?.integrity || meta.version !== expected.version
      || relative(pkg, entry) !== join("lib", "sax.js")) {
    throw new Error("Installed XML parser does not match the pinned profile");
  }
  return createRequire(import.meta.url)(entry).parser;
}

function compileIndependent(revision, compiler, common, { bootstrapParser, libraryOnly = false, bootstrapIdentity = false } = {}) {
  if (!/^[a-f0-9]{40}$/.test(revision) || git("cat-file", "-t", revision).toString().trim() !== "commit") {
    throw new Error("Expected an exact Git commit");
  }
  const bootstrap = bootstrapParser !== undefined;
  const workspace = mkdtempSync(join(tmpdir(), "xpr-independent-roku-"));
  try {
    const roles = bootstrap ? ["xupertv-app"] : libraryOnly ? ["xupertv-lib"] : ["xupertv-app", "xupertv-lib"];
    const projects = roles.map((project) => {
      const entries = git("ls-tree", "-rz", revision, "--", project).toString("utf8").split("\0");
      if (bootstrap) checkBootstrapMembers(entries.filter(Boolean).map(entry => {
        const separator = entry.indexOf("\t");
        return separator < 0 ? "" : entry.slice(separator + 1 + project.length + 1);
      }));
      const projectDir = join(workspace, project);
      const identities = new Map();
      const members = [];
      let configDigest;
      let originalMainDigest;
      for (const entry of entries.filter(Boolean)) {
        const match = /^(\d+) (\w+) ([a-f0-9]{40})\t([^\n]+)$/.exec(entry);
        if (!match) throw new Error("Invalid Git project entry");
        const [, mode, type, oid, path] = match;
        const name = path.slice(project.length + 1);
        if (name !== "bsconfig.json" && name !== "src/manifest"
            && !sourceDirectories.some((dir) => name.startsWith(`src/${dir}/`))) continue;
        const parts = name.split("/");
        if (mode !== "100644" || type !== "blob"
            || parts.some((part) => !/^[a-z0-9_.-]+$/i.test(part) || part.endsWith(".")
              || /^(?:con|prn|aux|nul|com[1-9]|lpt[1-9])(?:\.|$)/i.test(part))) {
          throw new Error("Unsafe independent project member");
        }
        for (let i = 1; i <= parts.length; i++) {
          const prefix = parts.slice(0, i).join("/");
          const key = prefix.toLowerCase();
          const identity = JSON.stringify([prefix, i === parts.length]);
          if (identities.has(key) && identities.get(key) !== identity) {
            throw new Error("Ambiguous independent project member");
          }
          identities.set(key, identity);
        }
        let bytes = git("cat-file", "blob", oid);
        if (bootstrap && name === "src/source/Main.brs") {
          originalMainDigest = hash(bytes);
          bytes = bootstrapEntry(bytes, bootstrapIdentity);
        }
        if (bootstrap && name === bootstrapPrefix + ".xml") {
          validateBootstrapXml(bytes, bootstrapParser);
        }
        const digest = hash(bytes);
        if (name === "bsconfig.json") {
          validateProjectConfig(bytes);
          configDigest = digest;
        }
        const destination = join(projectDir, ...parts);
        mkdirSync(dirname(destination), { recursive: true });
        writeFileSync(destination, bytes, { flag: "wx" });
        members.push([name, digest]);
      }
      const names = new Set(members.map(([name]) => name));
      const ownsApp = project === "xupertv-app";
      const sceneCount = ["src/components/MainScene.xml","src/components/MainScene/MainScene.xml"].filter(name=>names.has(name)).length;
      if (!configDigest || !names.has("src/manifest")
          || names.has("src/source/Main.brs") !== ownsApp
          || sceneCount !== (ownsApp ? 0 : 1)
          || (libraryOnly && !names.has("src/components/LibraryRoot.xml"))) {
        throw new Error("Missing or misplaced independent project inputs");
      }
      invoke(compiler, compilerArgs(join(projectDir, "bsconfig.json")), projectDir);
      return { ...common, project, source_revision: revision, config_sha256: configDigest,
        ...(bootstrap ? { entry_scene: "BootstrapScene", tracked_main_sha256: originalMainDigest,
          compiled_main_sha256: members.find(([name]) => name === "src/source/Main.brs")[1],
          runtime: "NOT_RUN", library_archive_present: false,
          ...(bootstrapIdentity ? { entry_transform: "identity" } : {}) } : {}),
        ...(libraryOnly ? { runtime: "NOT_RUN", library_root_sha256:
          members.find(([name]) => name === "src/components/LibraryRoot.xml")[1] } : {}),
        manifest_sha256: members.find(([name]) => name === "src/manifest")[1],
        compile_input_files: members.length,
        compile_input_sha256: hash(JSON.stringify([common.compile_profile_sha256,
          compilerArgs("<tracked-config>"), members])),
      };
    });
    if (bootstrap) {
      return { scope: "roku_bootstrap_host_source_compile", ...projects[0] };
    }
    if (libraryOnly) {
      return { scope: "roku_library_project_source_compile", ...projects[0] };
    }
    return { scope: "independent_roku_project_source_compile", source_revision: revision, projects };
  } finally {
    rmSync(workspace, { recursive: true, force: true });
  }
}

export function compileSources(options) {
  const profileBytes = readFileSync(profile);
  const policy = JSON.parse(profileBytes);
  const profileDigest = hash(profileBytes);
  validatePolicy(policy);
  if (process.versions.node !== policy.node) {
    throw new Error(`Expected Node ${policy.node}; found ${process.versions.node}`);
  }
  const toolchain = realpathSync(options.toolchain);
  const lock = readFileSync(publishedLock);
  const compilerVersion = verifyLock(lock, readFileSync(join(toolchain, "package-lock.json")));
  const pkg = join(toolchain, "node_modules/brighterscript");
  const pkgInfo = JSON.parse(readFileSync(join(pkg, "package.json"), "utf8"));
  const compiler = realpathSync(join(pkg, "dist/cli.js"));
  if (pkgInfo.name !== "brighterscript" || pkgInfo.version !== compilerVersion
      || relative(pkg, compiler) !== join("dist", "cli.js")
      || invoke(compiler, ["--version"], here) !== compilerVersion) {
    throw new Error("Installed compiler does not match the pinned profile");
  }
  const result = {
    compile_profile_sha256: profileDigest, compile: "PASS", node: policy.node,
    brighterscript: compilerVersion, lock_sha256: hash(lock),
    package_generated: false, staging_written: false, deploy: false, physical: "NOT_RUN",
  };
  if (options.bootstrapRevision !== undefined) {
    return compileIndependent(options.bootstrapRevision, compiler, result,
      { bootstrapParser: pinnedXmlParser(toolchain, lock), bootstrapIdentity: options.bootstrapIdentity });
  }
  if (options.libraryRevision !== undefined) {
    return compileIndependent(options.libraryRevision, compiler, result, { libraryOnly: true });
  }
  if (options.revision !== undefined) {
    return compileIndependent(options.revision, compiler, result);
  }
  const inputs = snapshot(options.source, profileDigest);
  const { source } = inputs;
  const workspace = mkdtempSync(join(tmpdir(), "xpr-brighterscript-source-validation-"));
  try {
    const config = join(workspace, "bsconfig.json");
    writeFileSync(config, JSON.stringify({
      rootDir: source, ...compileOptions,
    }), { flag: "wx" });
    invoke(compiler, compilerArgs(config), workspace);
  } finally {
    rmSync(workspace, { recursive: true, force: true });
  }
  const after = snapshot(options.source, profileDigest);
  if (after.source !== source || inputs.digest !== after.digest) {
    throw new Error("Roku compile inputs changed during source validation");
  }
  return {
    compile_input_sha256: inputs.digest, compile_input_files: inputs.files,
    compile_input_globs: compileGlobs, compile_profile_sha256: profileDigest,
    scope: "bright_script_source_compile", compile: "PASS", node: policy.node,
    brighterscript: compilerVersion, lock_sha256: hash(lock),
    package_generated: false, staging_written: false, deploy: false, physical: "NOT_RUN",
  };
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  try {
    console.log(JSON.stringify(compileSources(flags(process.argv.slice(2))), null, 2));
  } catch (error) {
    console.error(error.message);
    process.exitCode = 2;
  }
}
