import * as fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { randomBytes, createHash } from 'node:crypto';
import { spawn } from 'node:child_process';
import { once } from 'node:events';
import { startHttpServer } from './http-server.mjs';
import { postViaProxy, provisionBridge, tunnelBase, windowsProxy } from './quick-network.mjs';
import { handshakeFailure, tunnelFailure } from './share-errors.mjs';

const directory = path.dirname(fileURLToPath(import.meta.url));
const BINARY_SHA256 = '2493dbc168923bb3e59e5e7716f71deced92992eea9acd6e9d74f84ac7751343';

export function extractTunnelUrl(text) {
  if (typeof text !== 'string') return null;
  for (const match of text.matchAll(/(?:^|[\s"'|([])(https?:\/\/[^\s"'<>|()\[\]]+)/g)) {
    if (tunnelBase.test(match[1])) return match[1];
  }
  return null;
}

export function tunnelEnvironment(sourceEnv) {
  const allowed = new Set(['SYSTEMROOT', 'WINDIR', 'PATH', 'PATHEXT', 'TEMP', 'TMP', 'USERPROFILE', 'APPDATA', 'LOCALAPPDATA', 'PROGRAMDATA']);
  return Object.fromEntries(Object.entries(sourceEnv).filter(([name]) => allowed.has(name.toUpperCase())));
}

export function shareConfig(url, token) {
  if (typeof url !== 'string' || !tunnelBase.test(url)) throw new Error('Invalid sharing URL');
  if (typeof token !== 'string' || !/^[A-Za-z0-9_-]{32,128}$/.test(token)) throw new Error('Invalid sharing credential');
  return `[mcp_servers.xiaotou_share]\nurl = "${url}/mcp"\nhttp_headers = { Authorization = "Bearer ${token}" }\nstartup_timeout_sec = 20\ntool_timeout_sec = 120\n`;
}

const delay = ms => new Promise(resolve => setTimeout(resolve, ms));

async function binaryPath(signal) {
  signal.throwIfAborted();
  const executable = path.join(directory, 'bin/cloudflared.exe');
  try { await fs.access(executable); } catch {
    console.log('首次使用：正在下载分享组件……');
    const installer = spawn('powershell.exe', ['-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File', path.join(directory, 'install-share-helper.ps1')],
      { windowsHide: true, shell: false, signal, stdio: ['ignore', 'ignore', 'ignore'], env: tunnelEnvironment(process.env) });
    const [code] = await once(installer, 'close');
    if (code !== 0) throw new Error('分享组件下载失败，请稍后重试。');
  }
  const digest = createHash('sha256').update(await fs.readFile(executable)).digest('hex');
  if (digest !== BINARY_SHA256) throw new Error('分享组件校验失败，请重新运行 install-share-helper.ps1。');
  return executable;
}

async function acquireLock(file) {
  try { return await fs.open(file, 'wx'); } catch (error) {
    if (error.code !== 'EEXIST') throw error;
    let previous;
    try { previous = JSON.parse(await fs.readFile(file, 'utf8')); } catch { throw new Error('分享锁无法读取，请检查原分享窗口。'); }
    if (!Number.isInteger(previous.pid) || previous.pid <= 0) throw new Error('分享锁无效，请检查原分享窗口。');
    try { process.kill(previous.pid, 0); } catch (probeError) {
      if (probeError.code === 'ESRCH') { await fs.unlink(file); return fs.open(file, 'wx'); }
      throw new Error('原分享窗口可能仍在运行。');
    }
    throw new Error('分享窗口已经打开，请使用原来的窗口。');
  }
}

async function confirmPublicConnection(url, token, state, signal, network) {
  const deadline = Date.now() + 60_000;
  const body = JSON.stringify({ jsonrpc: '2.0', id: 1, method: 'initialize', params: {
    protocolVersion: '2025-11-25', capabilities: {}, clientInfo: { name: 'xiaotou-share-check', version: '1.0.0' },
  } });
  let reason;
  while (Date.now() < deadline) {
    signal.throwIfAborted();
    if (state.ended()) throw state.error();
    try {
      let response;
      if (network.proxy) {
        response = await postViaProxy(url + '/mcp', { ...network, body, token });
      } else {
        const res = await fetch(url + '/mcp', {
          method: 'POST', body, redirect: 'error', signal: AbortSignal.any([signal, AbortSignal.timeout(6000)]),
          headers: { 'Content-Type': 'application/json', Accept: 'application/json, text/event-stream', Authorization: `Bearer ${token}` },
        });
        response = { status: res.status, type: res.headers.get('content-type'), text: await res.text() };
      }
      reason = response.status;
      if ([401, 403, 429].includes(reason)) break;
      if (reason === 200 && response.type?.startsWith('application/json') &&
          JSON.parse(response.text).result?.serverInfo?.name === 'xiaotou-project') return;
    } catch (error) {
      signal.throwIfAborted();
      reason = error.cause?.code || error.code || error.name;
    }
    await delay(1500);
  }
  throw handshakeFailure(reason);
}

export function observeTunnel(child) {
  let ended = child.exitCode !== null || child.signalCode != null;
  let last = '';
  const remember = chunk => { last = (last + chunk.toString('utf8')).slice(-8192); };
  child.stdout.on('data', remember); child.stderr.on('data', remember);
  const done = ended ? Promise.resolve() : new Promise(resolve => {
    const finish = error => { if (error?.code) remember(error.code); ended = true; resolve(); };
    child.once('close', finish); child.once('error', finish);
  });
  return { done, ended: () => ended || child.exitCode !== null || child.signalCode != null,
    error: () => tunnelFailure(last, child.exitCode) };
}

export function waitForTunnelUrl(child, state, signal, timeoutMs = 45_000) {
  return new Promise((resolve, reject) => {
    let text = '', settled = false;
    const finish = (error, url) => {
      if (settled) return;
      settled = true; clearTimeout(timer); signal.removeEventListener('abort', stop);
      child.stdout.off('data', read); child.stderr.off('data', read);
      error ? reject(error) : resolve(url);
    };
    const stop = () => finish(signal.reason);
    const timer = setTimeout(() => finish(new Error('创建临时地址超时，请检查网络后重试。')), timeoutMs);
    const read = chunk => {
      text = (text + chunk.toString('utf8')).slice(-64 * 1024);
      const candidate = extractTunnelUrl(text);
      if (candidate) finish(null, candidate);
    };
    child.stdout.on('data', read); child.stderr.on('data', read);
    state.done.then(() => finish(state.error()));
    signal.addEventListener('abort', stop, { once: true });
    if (signal.aborted) stop();
  });
}

export async function connectTunnel(localAddress, token, tunnelConfig, signal) {
  const localUrl = new URL(localAddress);
  if (localUrl.protocol !== 'http:' || localUrl.hostname !== '127.0.0.1' || !localUrl.port) throw Error('仅允许本机分享服务。');
  const executable = await binaryPath(signal);
  const env = tunnelEnvironment(process.env);
  const proxy = await windowsProxy(env, signal);
  const network = { env, proxy, signal };
  signal.throwIfAborted();
  console.log(proxy ? '已检测到本机系统代理，将用于地址申请和外网验证。' : '使用直连网络申请地址和验证连接。');
  const bridge = proxy ? await provisionBridge(network) : null;
  let child, state;
  const close = async () => {
    if (child && !state.ended()) {
      child.kill();
      await Promise.race([state.done, delay(3000)]);
    }
  };
  try {
    signal.throwIfAborted();
    const args = ['tunnel', '--config', tunnelConfig, '--url', localUrl.origin,
      '--http-host-header', localUrl.host, '--protocol', 'http2', '--no-autoupdate', '--loglevel', 'info'];
    if (bridge) args.push('--quick-service', bridge.url);
    child = spawn(executable, args, { windowsHide: true, shell: false, env, stdio: ['ignore', 'pipe', 'pipe'] });
    state = observeTunnel(child);
    let url;
    try {
      url = await waitForTunnelUrl(child, state, signal);
    } catch (error) {
      signal.throwIfAborted();
      const reason = bridge?.failure();
      if (reason) throw tunnelFailure(typeof reason === 'number' ? 'HTTP ' + reason : reason, child.exitCode);
      throw error;
    } finally { bridge?.close(); }
    console.log('已取得临时地址，正在验证外网 MCP 连接……');
    await confirmPublicConnection(url, token, state, signal, network);
    signal.throwIfAborted();
    if (state.ended()) throw state.error();
    return { url, state, close };
  } catch (error) {
    await close();
    throw error;
  } finally {
    if (!state) bridge?.close();
  }
}

async function main() {
  console.log('小偷项目 · 一键分享');
  console.log('通过 Cloudflare 临时 HTTPS 中转；需要访问密码，无需 VPN 或注册账号。');
  const secrets = path.join(directory, '.secrets');
  await fs.mkdir(secrets, { recursive: true, mode: 0o700 });
  const lockFile = path.join(secrets, 'quick-share.lock');
  const lock = await acquireLock(lockFile);
  const controller = new AbortController();
  const cancelError = Object.assign(new Error('分享已取消。'), { code: 'SHARE_STOPPED' });
  const stop = () => controller.abort(cancelError);
  const stopped = new Promise(resolve => controller.signal.addEventListener('abort', resolve, { once: true }));
  process.once('SIGINT', stop); process.once('SIGTERM', stop);
  process.stdin.resume(); process.stdin.once('data', stop);
  const configFile = path.join(secrets, '发给对方的配置.toml');
  const tunnelConfig = path.join(secrets, 'quick-tunnel.yml');
  let local, tunnel;
  try {
    await lock.writeFile(JSON.stringify({ pid: process.pid }));
    await fs.writeFile(configFile, '# 尚未建立有效分享，请等待分享窗口提示成功。\n', { mode: 0o600 });
    controller.signal.throwIfAborted();
    const token = randomBytes(32).toString('base64url');
    // Translate the SDK's expected JSON transport notice in this CLI only.
    const warn = console.warn;
    try {
      console.warn = (...args) => {
        if (args[0]?.startsWith?.("responseMode: 'json' drops mid-call notifications.")) {
          console.log('使用 JSON 响应模式，返回最终结果，不推送中途进度。');
        } else warn(...args);
      };
      local = await startHttpServer({ host: '127.0.0.1', port: 0, token });
    } finally { console.warn = warn; }
    await fs.writeFile(tunnelConfig, '{}\n'); // Isolate any user-level cloudflared ingress configuration.
    console.log('正在建立 HTTPS 分享连接……');
    controller.signal.throwIfAborted();
    tunnel = await connectTunnel(local.url, token, tunnelConfig, controller.signal);
    const { url, state } = tunnel;
    controller.signal.throwIfAborted();
    if (state.ended()) throw new Error('隧道已断开，分享未完成。');
    const pending = `${configFile}.pending`;
    await fs.writeFile(pending, shareConfig(url, token), { mode: 0o600 });
    await fs.rename(pending, configFile);
    controller.signal.throwIfAborted();
    if (state.ended()) throw new Error('隧道已断开，请重新分享。');
    console.log(`\n分享已开启：${url}/mcp`);
    console.log(`\n把这个文件私下发给对方：\n${configFile}`);
    console.log('对方把文件内容粘贴到自己的 .codex/config.toml，重新打开 Codex 即可。');
    console.log('\n保持这个窗口打开。结束分享时按 Enter；重新分享后需重新发送配置。');
    await Promise.race([state.done, stopped]);
    if (!controller.signal.aborted && state.ended()) throw new Error('分享连接已断开，请重新运行一键分享。');
  } finally {
    try {
      await tunnel?.close();
    } finally {
      try { if (local) await local.close(); } finally {
        try {
          await lock.close();
          const owner = await fs.readFile(lockFile, 'utf8').then(JSON.parse).catch(() => null);
          if (owner?.pid === process.pid) await fs.unlink(lockFile);
        } finally {
          process.removeListener('SIGINT', stop); process.removeListener('SIGTERM', stop);
          process.stdin.removeListener('data', stop); process.stdin.pause();
        }
      }
    }
  }
  console.log('分享已结束。');
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main().catch(error => { console.error(error.message); process.exitCode = error.code === 'SHARE_STOPPED' ? 0 : 1; });
}
