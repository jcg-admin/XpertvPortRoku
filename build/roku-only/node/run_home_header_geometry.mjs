/** Coteja las regiones simultáneas del encabezado FHD y su proyección HD. */
import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import {join} from "node:path";
const [source] = process.argv.slice(2);
const xml = readFileSync(join(source, "components/HomeScreen/HomeScreen.xml"), "utf8");
function attributes(id) {
  const tag = xml.match(new RegExp(`<[^<>]+\\bid="${id}"[^<>]*>`))?.[0];
  assert.ok(tag, id);
  return Object.fromEntries([...tag.matchAll(/(\w+)="([^"]*)"/g)].map(m => [m[1], m[2]]));
}
function bounds(id, origin=[0, 0]) {
  const attr = attributes(id);
  const [x, y] = JSON.parse(attr.translation ?? "[0,0]");
  return [origin[0]+x, origin[1]+y, Number(attr.width), Number(attr.height)];
}
function origin(id) { return JSON.parse(attributes(id).translation ?? "[0,0]"); }
function overlaps(a,b) {
  return a[0] < b[0]+b[2] && b[0] < a[0]+a[2] &&
    a[1] < b[1]+b[3] && b[1] < a[1]+a[3];
}
const hardware = origin("hardwareSummary");
const first = ["hardwareModel", "hardwareAvcLabel", "hardwareHevcLabel", "hardwareResolution"]
  .map(id => bounds(id, hardware));
for (const id of ["avcIndicator", "hevcIndicator"]) {
  const [x,y] = origin(id);
  first.push([hardware[0]+x, hardware[1]+y, 20,20]);
}
const clock = bounds("clockPillBorder"), eyebrow = bounds("eyebrow");
const compat = ["hardwareCompat1", "hardwareCompat2"].map(id => bounds(id, hardware));
// RenderHeader in Live mode fixes sectionSub to [0,88], 1044x26.
const liveStatus = [0,88,1044,26];
for (const scale of [1,2/3]) {
  const scaled = rectangle => rectangle.map(x => x*scale);
  const simultaneous = [eyebrow, ...first, clock, ...compat, liveStatus].map(scaled);
  for (let i=0; i<simultaneous.length; i++) for (let j=i+1; j<simultaneous.length; j++)
    assert.equal(overlaps(simultaneous[i],simultaneous[j]), false,
      `Simultaneous header regions ${i}/${j} overlap at scale ${scale}`);
  const headerOrigin = [340,26].map(x => x*scale);
  for (const region of simultaneous)
    assert.ok(region[0]+headerOrigin[0] >= 0 && region[0]+region[2]+headerOrigin[0] <= 1920*scale);
}
for (let i=0; i<10; i++) {
  const bg=attributes("navBg"+i), frame=attributes("navFrame"+i);
  assert.equal(frame.frameWidth,bg.width);
  assert.equal(frame.frameHeight,bg.height);
  assert.equal(frame.visible,"false");
  assert.equal(frame.translation ?? "[0,0]",bg.translation ?? "[0,0]");
}
console.log("PASS FHD/HD header and bounded rail frames");
