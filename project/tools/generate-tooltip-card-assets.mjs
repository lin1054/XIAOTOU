// Deterministic UI textures for the compact gold tooltip card.
// node tools/generate-tooltip-card-assets.mjs [--check]
// TGA matches the existing UI/thief/quality-*.tga contract: raw BGRA32,
// top-left origin, eight alpha bits. Every pixel is opaque; gradients resolve
// to the card's own dark body color instead of blending with the game world.
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { fileURLToPath } from 'node:url';

const project = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const output = path.join(project, 'resource/UI/thief');
const check = process.argv.includes('--check');
const body = [0x20, 0x1f, 0x17];
const header = [0xfd, 0xeb, 0x36];
const section = [0xd1, 0xba, 0x2e];
const mix = (base, top, amount) => base.map((n, i) => Math.round(n + (top[i] - n) * amount));
const assets = [
  {
    name: 'tooltip-gold-header.tga', width: 256, height: 128,
    pixel: (x, y) => mix(body, header, Math.pow(1 - y, 1.05) * (.72 + .28 * x)),
  },
  {
    name: 'tooltip-gold-section.tga', width: 256, height: 16,
    pixel: (x, y) => mix(body, section, Math.pow(1 - x, 1.6) * (1 - .02 * y)),
  },
  { name: 'tooltip-gold-body.tga', width: 8, height: 8, pixel: () => body },
];

function tga(asset) {
  const bytes = Buffer.alloc(18 + asset.width * asset.height * 4);
  bytes[2] = 2; // True-color, uncompressed.
  bytes.writeUInt16LE(asset.width, 12);
  bytes.writeUInt16LE(asset.height, 14);
  bytes[16] = 32;
  bytes[17] = 0x28; // Top-left origin and eight attribute bits.
  for (let y = 0; y < asset.height; y++) {
    for (let x = 0; x < asset.width; x++) {
      const [r, g, b] = asset.pixel(x / (asset.width - 1), y / (asset.height - 1));
      const offset = 18 + (y * asset.width + x) * 4;
      bytes[offset] = b;
      bytes[offset + 1] = g;
      bytes[offset + 2] = r;
      bytes[offset + 3] = 255;
    }
  }
  return bytes;
}

function sample(bytes, width, x, y) {
  const offset = 18 + (y * width + x) * 4;
  return [bytes[offset + 2], bytes[offset + 1], bytes[offset], bytes[offset + 3]];
}
const hex = color => '#' + color.slice(0, 3).map(n => n.toString(16).padStart(2, '0')).join('').toUpperCase();
const manifest = [];
fs.mkdirSync(output, { recursive: true });
for (const asset of assets) {
  const expected = tga(asset);
  const filename = path.join(output, asset.name);
  if (check) {
    if (!fs.existsSync(filename) || !fs.readFileSync(filename).equals(expected)) {
      throw new Error(`Generated texture drifted: ${filename}`);
    }
  } else fs.writeFileSync(filename, expected);
  if (expected[2] !== 2 || expected[16] !== 32 || expected[17] !== 0x28) throw new Error('Invalid TGA header');
  for (let offset = 21; offset < expected.length; offset += 4) {
    if (expected[offset] !== 255) throw new Error(`Unexpected transparent pixel: ${asset.name}`);
  }
  manifest.push({
    path: `UI/thief/${asset.name}`, width: asset.width, height: asset.height,
    bytes: expected.length, bitDepth: 32, imageType: 2, origin: 'top-left', alpha: 255,
    topLeft: hex(sample(expected, asset.width, 0, 0)),
    topRight: hex(sample(expected, asset.width, asset.width - 1, 0)),
    bottomLeft: hex(sample(expected, asset.width, 0, asset.height - 1)),
    bottomRight: hex(sample(expected, asset.width, asset.width - 1, asset.height - 1)),
    sha256: crypto.createHash('sha256').update(expected).digest('hex'),
  });
}
const logs = path.join(project, '.vscode/logs');
fs.mkdirSync(logs, { recursive: true });
fs.writeFileSync(path.join(logs, 'tooltip-card-assets.json'), JSON.stringify({
  generator: 'tools/generate-tooltip-card-assets.mjs', format: 'uncompressed BGRA32 TGA',
  checked: check, assets: manifest,
}, null, 2) + '\n');
for (const asset of manifest) {
  process.stdout.write(`PASS: ${asset.path}, ${asset.width}x${asset.height}, opaque BGRA32/top-left, ${asset.topLeft} -> ${asset.bottomRight}, ${asset.bytes} bytes\n`);
}
