import { readdir, readFile, realpath, stat } from 'node:fs/promises';
import path from 'node:path';
import { promisify } from 'node:util';
import { deflate } from 'node:zlib';

const deflateAsync = promisify(deflate);
const textures = new Set(['.tga', '.blp', '.png', '.jpg', '.jpeg', '.webp', '.gif']);
const nativeTypes = new Map([
  ['.png', 'image/png'],
  ['.jpg', 'image/jpeg'],
  ['.jpeg', 'image/jpeg'],
  ['.webp', 'image/webp'],
  ['.gif', 'image/gif'],
  ['.ttf', 'font/ttf'],
]);
const maxFileBytes = 24 * 1024 * 1024;
const maxPixels = 16 * 1024 * 1024;
const uiDirectories = new Set(['ui', 'uicustom', 'core', 'interface']);

export async function listAssets(projectRoot) {
  const root = path.join(projectRoot, 'resource');
  const assets = [];
  async function visit(directory, parent) {
    const entries = await readdir(directory, { withFileTypes: true });
    for (const entry of entries) {
      if (entry.name.startsWith('.')) continue;
      const relative = parent ? parent + '/' + entry.name : entry.name;
      if (entry.isDirectory()) {
        await visit(path.join(directory, entry.name), relative);
      } else if (entry.isFile() && textures.has(path.extname(entry.name).toLowerCase())) {
        assets.push(relative);
      }
    }
  }
  try {
    await visit(root, '');
  } catch (error) {
    if (error.code !== 'ENOENT') throw error;
  }
  const rank = (asset) => uiDirectories.has(asset.split('/')[0].toLowerCase()) ? 0 : 1;
  return assets.sort((left, right) => rank(left) - rank(right) || left.localeCompare(right, 'zh-CN'));
}

function resourceParts(resourcePath) {
  if (typeof resourcePath !== 'string' || resourcePath.length > 512) return null;
  const parts = resourcePath.replaceAll('\\', '/').split('/');
  if (parts[0].toLowerCase() === 'resource') parts.shift();
  if (!parts.length || parts.some((part) => (
    !part || part.startsWith('.') || part !== part.trim() || /[:*?"<>|\x00-\x1f]/u.test(part)
  ))) return null;
  return parts;
}

async function resolveResource(root, parts) {
  const target = path.join(root, ...parts);
  try {
    return await realpath(target);
  } catch (error) {
    if (error.code !== 'ENOENT' || process.platform === 'win32') throw error;
  }
  // Warcraft paths are case-insensitive even when the project is edited on Linux.
  let directory = root;
  for (const part of parts) {
    const entries = await readdir(directory, { withFileTypes: true });
    const entry = entries.find((candidate) => candidate.name.toLowerCase() === part.toLowerCase());
    if (!entry || entry.isSymbolicLink()) return null;
    directory = path.join(directory, entry.name);
  }
  return realpath(directory);
}

export async function readAsset(projectRoot, resourcePath) {
  const parts = resourceParts(resourcePath);
  if (!parts) return null;
  const extension = path.extname(parts.at(-1)).toLowerCase();
  if (!textures.has(extension) && !nativeTypes.has(extension)) return null;
  let source;
  try {
    const root = await realpath(path.join(projectRoot, 'resource'));
    const filename = await resolveResource(root, parts);
    if (!filename) return null;
    const relative = path.relative(root, filename);
    if (!relative || relative === '..' || relative.startsWith('..' + path.sep) || path.isAbsolute(relative)) {
      return null;
    }
    const info = await stat(filename);
    if (!info.isFile() || info.size > maxFileBytes) return null;
    source = await readFile(filename);
  } catch (error) {
    if (['ENOENT', 'ENOTDIR', 'EACCES', 'EPERM', 'ELOOP', 'EINVAL'].includes(error.code)) return null;
    throw error;
  }
  if (nativeTypes.has(extension)) return { body: source, type: nativeTypes.get(extension) };
  const pixels = extension === '.tga' ? decodeTga(source) : decodeBlp(source);
  return pixels && { body: await encodePng(pixels), type: 'image/png' };
}

function validSize(width, height) {
  return width > 0 && height > 0 && width * height <= maxPixels;
}

function decodeTga(source) {
  if (source.length < 18) return null;
  const type = source[2];
  const width = source.readUInt16LE(12);
  const height = source.readUInt16LE(14);
  const pixelBytes = source[16] / 8;
  const descriptor = source[17];
  if (source[1] !== 0 || ![2, 10].includes(type) || ![3, 4].includes(pixelBytes) ||
      descriptor & 0xc0 || !validSize(width, height)) return null;

  const count = width * height;
  const fromTop = Boolean(descriptor & 0x20);
  const fromRight = Boolean(descriptor & 0x10);
  const hasAlpha = pixelBytes === 4 && Boolean(descriptor & 0x0f);
  const rgba = Buffer.allocUnsafe(count * 4);
  let offset = 18 + source[0];
  let pixel = 0;
  while (pixel < count) {
    if (offset >= source.length) return null;
    let repeat = false;
    let run = count - pixel;
    if (type === 10) {
      const packet = source[offset++];
      repeat = Boolean(packet & 0x80);
      run = (packet & 0x7f) + 1;
    }
    const bytes = (repeat ? 1 : run) * pixelBytes;
    if (run > count - pixel || offset + bytes > source.length) return null;
    for (let index = 0; index < run; index++, pixel++) {
      const sourceIndex = offset + (repeat ? 0 : index * pixelBytes);
      const x = pixel % width;
      const y = Math.floor(pixel / width);
      const column = fromRight ? width - 1 - x : x;
      const row = fromTop ? y : height - 1 - y;
      const destination = (row * width + column) * 4;
      rgba[destination] = source[sourceIndex + 2];
      rgba[destination + 1] = source[sourceIndex + 1];
      rgba[destination + 2] = source[sourceIndex];
      rgba[destination + 3] = hasAlpha ? source[sourceIndex + 3] : 255;
    }
    offset += bytes;
  }
  return { rgba, width, height };
}

function decodeBlp(source) {
  const paletteStart = 156;
  const paletteEnd = paletteStart + 256 * 4;
  if (source.length < paletteEnd || source.toString('ascii', 0, 4) !== 'BLP1' ||
      source.readUInt32LE(4) !== 1) return null;
  const alphaBits = source.readUInt32LE(8);
  const width = source.readUInt32LE(12);
  const height = source.readUInt32LE(16);
  const offset = source.readUInt32LE(28);
  const mipSize = source.readUInt32LE(92);
  if (!validSize(width, height) || ![0, 1, 4, 8].includes(alphaBits) ||
      offset < paletteEnd || offset + mipSize > source.length) return null;
  const count = width * height;
  if (mipSize < count) return null;
  const alphaStart = offset + count;
  const hasAlphaPlane = alphaBits > 0 && mipSize >= count + Math.ceil(count * alphaBits / 8);
  const alphaMask = (1 << alphaBits) - 1;
  const rgba = Buffer.allocUnsafe(count * 4);
  for (let index = 0; index < count; index++) {
    const color = paletteStart + source[offset + index] * 4;
    const pixel = index * 4;
    rgba[pixel] = source[color + 2];
    rgba[pixel + 1] = source[color + 1];
    rgba[pixel + 2] = source[color];
    if (hasAlphaPlane) {
      const bit = index * alphaBits;
      const alpha = (source[alphaStart + Math.floor(bit / 8)] >>> (bit % 8)) & alphaMask;
      rgba[pixel + 3] = alpha * 255 / alphaMask;
    } else {
      rgba[pixel + 3] = alphaBits ? source[color + 3] : 255;
    }
  }
  return { rgba, width, height };
}

const pngSignature = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);
const crcTable = Uint32Array.from({ length: 256 }, (_, byte) => {
  let state = byte;
  for (let index = 0; index < 8; index++) {
    state = (state >>> 1) ^ ((state & 1) ? 0xedb88320 : 0);
  }
  return state;
});

function pngChunk(type, body) {
  const chunk = Buffer.allocUnsafe(12 + body.length);
  chunk.writeUInt32BE(body.length, 0);
  chunk.write(type, 4, 'ascii');
  body.copy(chunk, 8);
  let crc = 0xffffffff;
  for (let index = 4; index < chunk.length - 4; index++) {
    crc = (crc >>> 8) ^ crcTable[(crc ^ chunk[index]) & 0xff];
  }
  chunk.writeUInt32BE((crc ^ 0xffffffff) >>> 0, chunk.length - 4);
  return chunk;
}

async function encodePng({ rgba, width, height }) {
  const header = Buffer.alloc(13);
  header.writeUInt32BE(width, 0);
  header.writeUInt32BE(height, 4);
  header[8] = 8;
  header[9] = 6;
  const stride = width * 4;
  const scanlines = Buffer.alloc((stride + 1) * height);
  for (let y = 0; y < height; y++) {
    rgba.copy(scanlines, y * (stride + 1) + 1, y * stride, (y + 1) * stride);
  }
  const compressed = await deflateAsync(scanlines, { level: 3 });
  return Buffer.concat([
    pngSignature, pngChunk('IHDR', header), pngChunk('IDAT', compressed), pngChunk('IEND', Buffer.alloc(0)),
  ]);
}
