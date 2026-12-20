import { createHash, randomUUID } from 'node:crypto';
import { createServer } from 'node:http';
import { lstat, mkdir, readFile, readdir, realpath, rename, rm, writeFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { listAssets, readAsset } from './assets.mjs';
import { patchLua, scanLua } from './lua-source.mjs';

const here = path.dirname(fileURLToPath(import.meta.url));
const generatedPrefix = 'ui_editor/screens/';
const generatedHeader = '-- 由网页 UI 制作器维护。';
const nodeKeys = ['id', 'name', 'type', 'parentId', 'x', 'y', 'w', 'h', 'text', 'normal_image', 'font_size', 'align', 'is_show'];
const editable = nodeKeys.slice(1).filter(key => key !== 'type' && key !== 'parentId');
const screenIdPattern = /^[a-z][a-z0-9_]{0,59}$/;
const types = new Set(['panel', 'button', 'text', 'texture']);
const alignments = new Set(['topleft', 'top', 'topright', 'left', 'center', 'right', 'bottomleft', 'bottom', 'bottomright', 'auto_newline']);
const scalar = '"(?:[^"\\\\]|\\\\.)*"|nil|true|false|-?\\d+(?:\\.\\d+)?';
const rowPattern = new RegExp(`^\\s*\\{\\s*${nodeKeys.map(key => `${key}\\s*=\\s*(${scalar})`).join(',\\s*')},?\\s*\\},\\s*$`);
const namePattern = new RegExp(`^\\s*name\\s*=\\s*(${scalar}),\\s*$`);
const reserved = new Set(['index', 'init', 'con', 'prn', 'aux', 'nul', ...Array.from({ length: 9 }, (_, i) => `com${i + 1}`), ...Array.from({ length: 9 }, (_, i) => `lpt${i + 1}`)]);
const staticFiles = new Map([
  ['/', ['index.html', 'text/html; charset=utf-8']],
  ['/app.js', ['app.js', 'text/javascript; charset=utf-8']],
  ['/style.css', ['style.css', 'text/css; charset=utf-8']],
]);

class ApiError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

function revision(source) {
  return createHash('sha256').update(source).digest('hex');
}

function checkedString(value, limit, label, multiline = false) {
  const controls = multiline ? /[\x00-\x08\x0b\x0c\x0e-\x1f]/ : /[\x00-\x1f]/;
  if (typeof value !== 'string' || value.length > limit || controls.test(value) || /[\uD800-\uDFFF]/u.test(value)) {
    throw new ApiError(400, `${label}的格式无效。`);
  }
  return value;
}

function checkedNumber(value, min, max, label) {
  if (!Number.isFinite(value) || value < min || value > max) throw new ApiError(400, `${label}必须在 ${min} 到 ${max} 之间。`);
  return Math.round(value * 10000) / 10000;
}

function normalizeNodes(nodes) {
  if (!Array.isArray(nodes) || nodes.length > 250) throw new ApiError(400, '一个界面最多包含 250 个控件。');
  const seen = new Set();
  return nodes.map(node => {
    if (!node || typeof node !== 'object' || typeof node.id !== 'string' || !screenIdPattern.test(node.id) || seen.has(node.id) || !types.has(node.type)) {
      throw new ApiError(400, '控件 ID 或类型无效。');
    }
    const parentId = node.parentId ?? null;
    if (parentId !== null && !seen.has(parentId)) throw new ApiError(400, '父控件必须排在子控件之前。');
    seen.add(node.id);
    const align = node.align ?? 'center';
    const isShow = node.is_show ?? true;
    if (!alignments.has(align) || typeof isShow !== 'boolean') throw new ApiError(400, '对齐或可见性无效。');
    return {
      id: node.id, name: checkedString(node.name, 80, '控件名称').trim() || node.id, type: node.type, parentId,
      x: checkedNumber(node.x, -19200, 19200, 'X'), y: checkedNumber(node.y, -19200, 19200, 'Y'),
      w: checkedNumber(node.w, 1, 19200, '宽度'), h: checkedNumber(node.h, 1, 19200, '高度'),
      text: checkedString(node.text ?? '', 3000, '文字', true), normal_image: checkedString(node.normal_image ?? '', 400, '贴图路径'),
      font_size: checkedNumber(node.font_size ?? 18, 1, 200, '字号'), align, is_show: isShow,
    };
  });
}

function luaValue(value) {
  return value === null ? 'nil' : JSON.stringify(value);
}

function renderGenerated(name, nodes) {
  const rows = nodes.map(node => `    { ${nodeKeys.map(key => `${key} = ${luaValue(node[key])}`).join(', ')} },`);
  return [generatedHeader, 'return {', `  name = ${luaValue(name)},`, '  nodes = {', ...rows, '  },', '}', ''].join('\n');
}

function parseGenerated(source) {
  const lines = source.replace(/^\uFEFF/, '').trimEnd().split(/\r?\n/);
  const name = lines[2]?.match(namePattern)?.[1];
  if (lines[0] !== generatedHeader || lines[1]?.trim() !== 'return {' || !name || lines[3]?.trim() !== 'nodes = {' || lines.at(-2)?.trim() !== '},' || lines.at(-1)?.trim() !== '}') {
    throw new ApiError(409, '生成文件的结构已改变，请恢复制作器生成的 Lua 格式后再读取。');
  }
  const nodes = lines.slice(4, -2).map(line => {
    const match = line.match(rowPattern);
    if (!match) throw new ApiError(409, '生成文件中的控件格式已改变。');
    return Object.fromEntries(nodeKeys.map((key, index) => [key, match[index + 1] === 'nil' ? null : JSON.parse(match[index + 1])]));
  });
  return { name: checkedString(JSON.parse(name), 80, '界面名称'), nodes: normalizeNodes(nodes) };
}

function starterNodes(template) {
  if (template !== 'dialog') return [];
  return normalizeNodes([
    { id: 'dialog', name: '弹窗背景', type: 'panel', x: 636, y: 331, w: 648, h: 418, normal_image: 'UI\\thief\\tooltip-gold-body.tga' },
    { id: 'title', name: '标题', type: 'text', parentId: 'dialog', x: 40, y: 34, w: 568, h: 66, text: '界面标题', font_size: 30 },
    { id: 'body', name: '说明', type: 'text', parentId: 'dialog', x: 48, y: 120, w: 552, h: 125, text: '在属性检查器里编辑这段文字。', font_size: 21 },
    { id: 'button', name: '确认按钮', type: 'button', parentId: 'dialog', x: 214, y: 297, w: 220, h: 64, text: '确认', font_size: 22, normal_image: 'uicustom\\通用按钮6.tga' },
  ]);
}

async function atomicWrite(file, text) {
  const temporary = `${file}.${randomUUID()}.tmp`;
  try {
    await writeFile(temporary, text, { flag: 'wx' });
    await rename(temporary, file);
  } finally {
    await rm(temporary, { force: true });
  }
}

async function walkLua(directory, prefix = '') {
  const entries = await readdir(directory, { withFileTypes: true });
  const results = await Promise.all(entries.map(async entry => {
    if (entry.name === 'ui_editor' || entry.name.startsWith('.')) return [];
    const relative = `${prefix}${entry.name}`;
    if (entry.isDirectory()) return walkLua(path.join(directory, entry.name), `${relative}/`);
    return entry.isFile() && entry.name.endsWith('.lua') ? [relative] : [];
  }));
  return results.flat().sort((a, b) => a.localeCompare(b, 'zh-CN'));
}

async function bodyJson(request) {
  if (!/^application\/json(?:\s*;|$)/i.test(request.headers['content-type'] ?? '')) throw new ApiError(415, '请提交 JSON 数据。');
  const chunks = [];
  let bytes = 0;
  for await (const chunk of request) {
    bytes += chunk.length;
    if (bytes > 1024 * 1024) {
      chunks.length = 0;
      continue;
    }
    chunks.push(chunk);
  }
  if (bytes > 1024 * 1024) throw new ApiError(413, '保存内容过大。');
  try {
    const data = JSON.parse(Buffer.concat(chunks).toString('utf8'));
    if (!data || typeof data !== 'object' || Array.isArray(data)) throw new Error();
    return data;
  } catch {
    throw new ApiError(400, 'JSON 数据格式无效。');
  }
}

export async function createEditorServer({ projectRoot = path.resolve(here, '../..'), port = 4175 } = {}) {
  projectRoot = await realpath(projectRoot);
  const uiRoot = path.join(projectRoot, 'map', 'script', '界面');
  const stageRoot = await realpath(uiRoot);
  if (uiRoot !== stageRoot) throw new Error('界面目录必须在地图工程内。');
  const screensDir = path.join(stageRoot, generatedPrefix);
  const indexPath = path.join(screensDir, 'index.lua');
  let writeQueue = Promise.resolve();

  async function serializeWrite(operation) {
    const task = writeQueue.then(operation);
    writeQueue = task.catch(() => {});
    return task;
  }

  async function resolveUiPath(id) {
    if (!id || id.includes('\\') || id.includes(':') || id.split('/').some(segment => !segment || segment.startsWith('.')) || !id.endsWith('.lua')) {
      throw new ApiError(404, '界面文件不存在。');
    }
    const generated = id.startsWith(generatedPrefix);
    const slug = generated ? id.slice(generatedPrefix.length, -4) : null;
    if (generated ? !screenIdPattern.test(slug) || reserved.has(slug) : id.startsWith('ui_editor/')) throw new ApiError(404, '界面文件不存在。');
    const file = path.join(stageRoot, id);
    const resolved = await realpath(file).catch(error => {
      if (error.code === 'ENOENT') throw new ApiError(404, '界面文件不存在。');
      throw error;
    });
    if (resolved !== file || !(await lstat(resolved)).isFile()) throw new ApiError(404, '界面文件不存在。');
    return { file, generated };
  }

  async function readUi(id) {
    const { file, generated } = await resolveUiPath(id);
    const source = await readFile(file, 'utf8');
    const data = generated ? parseGenerated(source) : { name: path.posix.basename(id, '.lua'), ...scanLua(source) };
    if (generated) data.nodes = data.nodes.map(node => ({ ...node, fields: Object.fromEntries(editable.map(key => [key, true])) }));
    return { id, generated, revision: revision(source), ...data };
  }

  async function readIndex() {
    const safePath = await realpath(indexPath);
    if (safePath !== indexPath) throw new ApiError(409, '生成目录的位置已改变。');
    const source = await readFile(indexPath, 'utf8');
    const content = source.replace(/^\s*--[^\n]*\n/gm, '').trim().match(/^return\s*\{([\s\S]*)\}$/)?.[1]?.trim();
    if (content === undefined || (content && !/^(?:"[a-z][a-z0-9_]{0,59}"\s*,\s*)*"[a-z][a-z0-9_]{0,59}"\s*,?$/.test(content))) {
      throw new ApiError(409, '界面索引 Lua 的格式已改变。');
    }
    return { source, ids: [...content.matchAll(/"([a-z][a-z0-9_]{0,59})"/g)].map(match => match[1]) };
  }

  async function listUi() {
    const paths = await walkLua(stageRoot);
    const indexed = (await readIndex()).ids;
    const responses = await Promise.all([...indexed.map(slug => `${generatedPrefix}${slug}.lua`), ...paths].map(async id => {
      try {
        const doc = await readUi(id);
        return doc.nodes.length || doc.generated ? { id, name: doc.name, generated: doc.generated, count: doc.nodes.length } : null;
      } catch (error) {
        if (!id.startsWith(generatedPrefix)) throw error;
        return { id, name: path.posix.basename(id, '.lua'), generated: true, count: 0 };
      }
    }));
    return responses.filter(Boolean);
  }

  async function createUi(data) {
    const name = checkedString(data.name, 80, '界面名称').trim();
    const slug = data.id || `ui_${randomUUID().slice(0, 8)}`;
    if (!name || typeof slug !== 'string' || !screenIdPattern.test(slug) || reserved.has(slug)) throw new ApiError(400, '请输入界面名称和有效文件 ID。');
    const { ids, source } = await readIndex();
    if (ids.includes(slug)) throw new ApiError(409, '已有同名界面文件。');
    const id = `${generatedPrefix}${slug}.lua`;
    const file = path.join(stageRoot, id);
    try {
      await writeFile(file, renderGenerated(name, starterNodes(data.template)), { flag: 'wx' });
    } catch (error) {
      if (error.code === 'EEXIST') throw new ApiError(409, '已有同名界面文件。');
      throw error;
    }
    try {
      if (await readFile(indexPath, 'utf8') !== source) throw new ApiError(409, '界面索引在创建期间发生变化，请重试。');
      await atomicWrite(indexPath, `${generatedHeader}\nreturn {\n${[...ids, slug].map(value => `  ${luaValue(value)},\n`).join('')}}\n`);
    } catch (error) {
      await rm(file, { force: true });
      throw error;
    }
    return readUi(id);
  }

  async function saveUi(id, data) {
    const { file, generated } = await resolveUiPath(id);
    const source = await readFile(file, 'utf8');
    if (data.revision !== revision(source)) throw new ApiError(409, 'Lua 文件已在网页外修改。请重新读取当前文件后再编辑。');
    let updated;
    if (generated) {
      updated = renderGenerated(parseGenerated(source).name, normalizeNodes(data.nodes));
    } else {
      try {
        if (!data.changes || typeof data.changes !== 'object' || Array.isArray(data.changes)) throw new Error('没有可保存的控件修改。');
        updated = patchLua(source, data.changes);
      } catch (error) {
        throw new ApiError(400, error.message);
      }
    }
    if (updated !== source) {
      if (!generated) {
        const backups = path.join(projectRoot, '.vscode', 'backups', 'ui-editor', path.dirname(id));
        await mkdir(backups, { recursive: true });
        await writeFile(path.join(backups, `${path.basename(id)}.${revision(source).slice(0, 12)}.bak`), source);
      }
      if (await readFile(file, 'utf8') !== source) throw new ApiError(409, 'Lua 文件在保存期间发生变化，请重新读取。');
      await atomicWrite(file, updated);
    }
    return readUi(id);
  }

  const server = createServer(async (request, response) => {
    const origin = `http://127.0.0.1:${server.address().port}`;
    const send = (status, body, type = 'application/json; charset=utf-8', cache = 'no-store') => {
      response.writeHead(status, { 'Content-Type': type, 'Cache-Control': cache, 'X-Content-Type-Options': 'nosniff', 'Cross-Origin-Resource-Policy': 'same-origin' });
      response.end(type.startsWith('application/json') ? JSON.stringify(body) : body);
    };
    try {
      if (request.headers.host !== new URL(origin).host || (request.headers.origin && request.headers.origin !== origin) || request.headers['sec-fetch-site'] === 'cross-site') throw new ApiError(403, '请在本机打开制作器。');
      const url = new URL(request.url, origin);
      const id = url.searchParams.get('id');
      if (request.method === 'GET') {
        const asset = staticFiles.get(url.pathname);
        if (asset) return send(200, await readFile(path.join(here, 'public', asset[0])), asset[1]);
        if (url.pathname === '/api/screens') return send(200, await listUi());
        if (url.pathname === '/api/screen') return send(200, await readUi(id));
        if (url.pathname === '/api/assets') return send(200, await listAssets(projectRoot));
        if (url.pathname === '/api/asset') {
          const result = await readAsset(projectRoot, url.searchParams.get('path'));
          if (result) return send(200, result.body, result.type, 'private, max-age=60');
        }
      } else if ((request.method === 'POST' && url.pathname === '/api/screens') || (request.method === 'PUT' && url.pathname === '/api/screen')) {
        if (request.headers.origin !== origin) throw new ApiError(403, '请从制作器网页保存。');
        const data = await bodyJson(request);
        if (request.method === 'POST') return send(201, await serializeWrite(() => createUi(data)));
        return send(200, await serializeWrite(() => saveUi(id, data)));
      }
      throw new ApiError(404, '内容不存在。');
    } catch (error) {
      if (!(error instanceof ApiError)) console.error(error);
      send(error.status ?? 500, { error: error.status ? error.message : '读取工程失败，请检查制作器控制台。' });
    }
  });
  await new Promise((resolve, reject) => {
    server.once('error', reject);
    server.listen(port, '127.0.0.1', resolve);
  });
  return server;
}

export function editorPort() {
  const port = Number(process.env.XIAOTOU_UI_PORT ?? 4175);
  if (!Number.isInteger(port) || port < 0 || port > 65535) throw new Error('XIAOTOU_UI_PORT 无效。');
  return port;
}

if (process.argv[1] && pathToFileURL(process.argv[1]).href === import.meta.url) {
  try {
    const server = await createEditorServer({ port: editorPort() });
    console.log(`UI 制作器： http://127.0.0.1:${server.address().port}`);
  } catch (error) {
    console.error(error.code === 'EADDRINUSE' ? '端口已被占用。请打开已运行的制作器，或设置 XIAOTOU_UI_PORT 后重试。' : error);
    process.exitCode = 1;
  }
}
