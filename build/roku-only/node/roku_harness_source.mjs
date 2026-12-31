/** Resuelve rutas pkg de arneses sin fusionar árboles de distintas procedencias. */
import {existsSync, statSync} from "node:fs";
import {join, resolve} from "node:path";
import {fileURLToPath, pathToFileURL} from "node:url";
const isDirectory = path => existsSync(path) && statSync(path).isDirectory();
const isFile = path => existsSync(path) && statSync(path).isFile();

function sourceRoots(repo, explicit = process.env.XPR_ROKU_SOURCE_ROOT) {
  if (explicit) {
    const source = resolve(explicit);
    if (!isFile(join(source, "manifest")) || !isFile(join(source, "source/Main.brs")) ||
        !isDirectory(join(source, "components"))) throw new Error("Explicit Roku source must be a composed tree");
    return [source];
  }
  const root = fileURLToPath(repo);
  const app = join(root, "xupertv-app");
  const lib = join(root, "xupertv-lib");
  const legacy = join(root, "xupertv-roku");
  const split = isDirectory(app) || isDirectory(lib);
  if (split && isDirectory(legacy)) throw new Error("Mixed Roku source layouts");
  if (split) {
    const roots = [join(app, "src"), join(lib, "src")];
    if (!roots.every(isDirectory)) throw new Error("Incomplete split Roku source layout");
    return roots;
  }
  if (!isDirectory(legacy)) throw new Error("Missing Roku source layout");
  return [legacy];
}

export function rokuHarnessURL(path, repo, {optional = false, explicit} = {}) {
  if (!path.startsWith("roku:/")) return new URL(path, repo);
  const relative = path.slice("roku:/".length);
  if (!relative || relative.split("/").some(part => !part || part === "." || part === "..") ||
      /[\\:\0]/.test(relative)) throw new Error("Invalid Roku package-relative path");
  const roots = sourceRoots(repo, explicit);
  let historical = /^components\/HomeScreen\/HomeScreen\.(brs|xml)$/.test(relative)
    ? [relative.replace("/HomeScreen/HomeScreen.", "/HomeScreen.")] : [];
  const debug = /^components\/DebugScreen\/DebugScreen\.(brs|xml)$/.exec(relative);
  if (debug) historical = [relative.replace("/DebugScreen/DebugScreen.", "/DebugScreen.")];
  const settings = /^(?:components\/SettingsScreen\/|components\/|source\/)(SettingsScreen\.(?:brs|xml)|Settings(?:CodecPresentation|OptionNavigation|StoragePresentation)\.brs)$/.exec(relative);
  if (settings) {
    const name = settings[1];
    const previous = name.startsWith("SettingsScreen.") ? "components/" : "source/";
    historical = ["components/SettingsScreen/" + name, previous + name].filter(candidate=>candidate!==relative);
  }
  const sceneAliases = {
    "MainScene.brs": "components/MainScene.brs",
    "MainScene.xml": "components/MainScene.xml",
    "PortalRetrySchedule.brs": "components/PortalRetrySchedule.brs",
    "SceneOverlayNavigation.brs": "source/SceneOverlayNavigation.brs"
  };
  for (const [name, prior] of Object.entries(sceneAliases)) {
    const current = "components/MainScene/" + name;
    if (relative === prior || relative === current) historical = [prior,current].filter(path=>path!==relative);
  }
  const candidates = relative === "manifest" && roots.length === 2 ? roots.slice(0, 1) : roots;
  const paths = candidates.flatMap(root => [relative, ...historical].map(name => join(root, name))).filter(isFile);
  if (paths.length === 1) return pathToFileURL(paths[0]);
  if (paths.length > 1) throw new Error("Ambiguous Roku source path: " + relative);
  if (optional) return undefined;
  throw new Error("Missing Roku source path: " + relative);
}

// Las pruebas de arranque del intérprete sólo consumen archivos de la biblioteca.
export function rokuHarnessLibraryPath(repo) {
  return sourceRoots(repo).at(-1);
}

// Los arneses conservan ambos cortes, sin preferir uno si están mezclados.
export function videoBridgeFactory({source, repo, explicit}) {
  const roots = source ? [resolve(source)] : sourceRoots(repo, explicit);
  const members = ["source/VideoBridgeFactory.brs", "components/VideoPlayer/bridge/VideoBridgeFactory.brs"];
  const found = roots.flatMap(root => members.map(member => ({member, path:join(root, member)})))
    .filter(({path}) => isFile(path));
  if (found.length === 0) throw new Error("Missing Roku Bridge factory");
  if (found.length !== 1) throw new Error("Ambiguous Roku Bridge factory");
  return found[0];
}
