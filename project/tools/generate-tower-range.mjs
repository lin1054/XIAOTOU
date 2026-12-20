// Deterministic, unanimated range boundary. Regenerate with node tools/generate-tower-range.mjs.
// --check verifies the checked-in asset without changing it.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const segments = 128;
const outerRadius = 100;
const innerRadius = 98.5;
// Runtime adds a fixed terrain offset; scaling the range must not scale height.
const height = 0;
const texture = 'ReplaceableTextures\\TeamColor\\TeamColor00.blp';
const output = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../resource/UI/thief/tower-range.mdx');
const uint32 = value => { const b = Buffer.alloc(4); b.writeUInt32LE(value); return b; };
const uint16 = value => { const b = Buffer.alloc(2); b.writeUInt16LE(value); return b; };
const float = value => { const b = Buffer.alloc(4); b.writeFloatLE(value); return b; };
const text = (value, size) => { const b = Buffer.alloc(size); b.write(value, 'utf8'); return b; };
const concat = (...parts) => Buffer.concat(parts.flat());
const vector = values => concat(values.map(float));
const towardZero = value => {
  const b = float(value);
  b.writeUInt32LE(b.readUInt32LE() - 1);
  return b.readFloatLE();
};
const pointInside = (x, y, radius) => {
  x = Math.fround(x * radius); y = Math.fround(y * radius);
  // Float32 rounding must not put a boundary vertex beyond the declared radius.
  while (Math.hypot(x, y) > radius) {
    if (Math.abs(x) >= Math.abs(y)) x = towardZero(x); else y = towardZero(y);
  }
  return [x, y, height];
};
const chunk = (tag, data) => concat(Buffer.from(tag, 'ascii'), uint32(data.length), data);
const inclusive = data => concat(uint32(data.length + 4), data);
const array = (tag, values, encode) => concat(Buffer.from(tag, 'ascii'), uint32(values.length), values.map(encode));
const extent = concat(float(Math.hypot(outerRadius, height)), vector([-100, -100, height]), vector([100, 100, height]));

const vertices = [];
const normals = [];
const uv = [];
for (let i = 0; i < segments; i++) {
  const angle = i * Math.PI * 2 / segments;
  // Exact orthogonal points survive the map's MDX optimizer and bound the radius.
  const x = Math.abs(Math.cos(angle)) < 1e-12 ? 0 : Math.cos(angle);
  const y = Math.abs(Math.sin(angle)) < 1e-12 ? 0 : Math.sin(angle);
  for (const radius of [outerRadius, innerRadius]) {
    vertices.push(pointInside(x, y, radius));
    normals.push([0, 0, 1]);
    uv.push([0.5 + x * radius / 200, 0.5 + y * radius / 200]);
  }
}
const indices = [];
for (let i = 0; i < segments; i++) {
  const outer = i * 2;
  const inner = outer + 1;
  const next = (i + 1) % segments * 2;
  indices.push(outer, next, inner, inner, next, next + 1);
}
const geoset = inclusive(concat(
  array('VRTX', vertices, vector),
  array('NRMS', normals, vector),
  array('PTYP', [4], uint32),
  array('PCNT', [indices.length], uint32),
  array('PVTX', indices, uint16),
  array('GNDX', vertices.map(() => 0), value => Buffer.from([value])),
  array('MTGC', [1], uint32),
  array('MATS', [0], uint32),
  uint32(0), uint32(0), uint32(0), // Material, selection group and selection flags.
  extent, uint32(1), extent,
  Buffer.from('UVAS'), uint32(1), array('UVBS', uv, vector),
));
const layer = inclusive(concat(
  uint32(2), uint32(0x31), // Blend, unshaded, two-sided and unfogged.
  uint32(0), uint32(0xffffffff), uint32(0), float(0.88),
));
const material = inclusive(concat(uint32(0), uint32(0), Buffer.from('LAYS'), uint32(1), layer));
const bone = concat(
  inclusive(concat(text('RangeBoundary', 80), uint32(0), uint32(0xffffffff), uint32(0x100))),
  uint32(0xffffffff), uint32(0xffffffff),
);
const model = concat(
  Buffer.from('MDLX'),
  chunk('VERS', uint32(800)),
  chunk('MODL', concat(text('TowerRangeBoundary', 80), text('', 260), extent, uint32(0))),
  chunk('SEQS', concat(text('Stand', 80), uint32(0), uint32(1000), float(0), uint32(0), float(0), uint32(0), extent)),
  chunk('MTLS', material),
  chunk('TEXS', concat(uint32(0), text(texture, 260), uint32(0))),
  chunk('GEOS', geoset),
  chunk('BONE', bone),
  chunk('PIVT', vector([0, 0, 0])),
);
if (process.argv.includes('--check')) {
  if (!fs.existsSync(output) || !fs.readFileSync(output).equals(model)) throw new Error('tower-range.mdx differs from the deterministic generator');
} else {
  fs.mkdirSync(path.dirname(output), { recursive: true });
  fs.writeFileSync(output, model);
}
console.log(JSON.stringify({ asset: output, bytes: model.length, segments, outerRadius, innerRadius, height, animated: false, texture, checked: process.argv.includes('--check') }));
