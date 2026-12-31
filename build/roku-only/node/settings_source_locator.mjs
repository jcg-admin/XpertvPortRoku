/** Selecciona fuentes exclusivas de Ajustes sin mezclar layouts. */
import {existsSync, statSync} from "node:fs";
import {join, dirname, basename} from "node:path";

const owner = "components/SettingsScreen/";
const members = ["SettingsScreen.brs", "SettingsScreen.xml",
  "SettingsCodecPresentation.brs", "SettingsOptionNavigation.brs", "SettingsStoragePresentation.brs"];

export function settingsMember(root, name) {
  if (!members.includes(name)) throw new Error("Unknown Settings member: " + name);
  const historical = name.startsWith("SettingsScreen.") ? "components/" : "source/";
  const found = [owner + name, historical + name].map(path=>join(root,path))
    .filter(path=>existsSync(path) && statSync(path).isFile());
  if (found.length !== 1) throw new Error("Missing or ambiguous Settings member: " + name);
  return found[0];
}

export function settingsSourceRoot(file) {
  const parent = dirname(file);
  if (basename(parent) === "SettingsScreen") return dirname(dirname(parent));
  return dirname(parent);
}
