import { spawn } from 'node:child_process';
import { readFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

try {
  const scripts = path.dirname(fileURLToPath(import.meta.url));
  const config = JSON.parse((await readFile(path.join(scripts, 'local-tools.json'), 'utf8')).replace(/^\uFEFF/, ''));
  const projectRoot = path.resolve(scripts, '..', config.project);
  const entry = path.join(projectRoot, 'tools', 'ui-editor', 'server.mjs');
  const { createEditorServer, editorPort } = await import(pathToFileURL(entry).href);
  const port = editorPort();
  let address;
  try {
    const server = await createEditorServer({ projectRoot, port });
    address = server.address().port;
  } catch (error) {
    if (error.code !== 'EADDRINUSE' || !process.argv.includes('--open')) throw error;
    const response = await fetch(`http://127.0.0.1:${port}/api/screens`, { signal: AbortSignal.timeout(2500) });
    if (!response.ok || !Array.isArray(await response.json())) throw error;
    address = port;
  }
  const url = `http://127.0.0.1:${address}`;
  console.log(`UI 制作器： ${url}`);
  if (process.argv.includes('--open')) {
    const child = spawn('cmd.exe', ['/d', '/c', 'start', '', url], { stdio: 'ignore', windowsHide: true });
    child.on('error', () => console.log(`请在浏览器打开 ${url}`));
  }
} catch (error) {
  console.error(error.code === 'EADDRINUSE' ? '端口已占用。可设置 XIAOTOU_UI_PORT 后重试。' : error);
  process.exitCode = 1;
}
