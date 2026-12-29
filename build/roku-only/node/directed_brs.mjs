/** Ejecuta el CLI brs fijado sin depender de shims npm ejecutables. */
import {spawnSync} from "node:child_process";
import {resolve} from "node:path";

export function runDirectedBrs(brs, args, options) {
  const entry = resolve(brs);
  // CI pasa bin/cli.js. Los arneses históricos aún admiten un ejecutable.
  if (entry.endsWith(".js")) return spawnSync(process.execPath, [entry, ...args], options);
  return spawnSync(entry, args, options);
}
