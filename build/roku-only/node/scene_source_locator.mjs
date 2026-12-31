/** Resuelve el ciclo de vida de MainScene en layouts históricos o actuales. */
import {existsSync, statSync} from "node:fs";
import {join, dirname, basename} from "node:path";
const prior = {
  "MainScene.brs":"components/MainScene.brs",
  "MainScene.xml":"components/MainScene.xml",
  "PortalRetrySchedule.brs":"components/PortalRetrySchedule.brs",
  "SceneOverlayNavigation.brs":"source/SceneOverlayNavigation.brs"
};
export function sceneMember(root,name) {
  if (!Object.hasOwn(prior,name)) throw new Error("Unknown MainScene member: " + name);
  const paths=[prior[name],"components/MainScene/"+name].map(path=>join(root,path))
    .filter(path=>existsSync(path)&&statSync(path).isFile());
  if(paths.length!==1) throw new Error("Missing or ambiguous MainScene member: " + name);
  return paths[0];
}
export function sceneSourceRoot(file) {
  const parent=dirname(file);
  return basename(parent)==="MainScene" ? dirname(dirname(parent)) : dirname(parent);
}
