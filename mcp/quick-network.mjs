import http from 'node:http';
import path from 'node:path';
import { randomBytes } from 'node:crypto';
import { execFile } from 'node:child_process';
import { once } from 'node:events';

const api = 'https://api.trycloudflare.com/tunnel';
export const tunnelBase = /^https:\/\/[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.trycloudflare\.com$/;

export function localProxy(value) {
  if (typeof value !== 'string') return null;
  const https = value.split(';').find(item => /^\s*https=/i.test(item));
  const address = (https ? https.split('=').slice(1).join('=') : value).trim();
  const match = /^(?:http:\/\/)?(?:localhost|127\.0\.0\.1):([1-9]\d{0,4})$/i.exec(address);
  return match && Number(match[1]) <= 65535 ? 'http://127.0.0.1:' + match[1] : null;
}

export function windowsProxy(env, signal) {
  if (process.platform !== 'win32') return null;
  const root = process.env.SystemRoot;
  return new Promise(resolve => {
    execFile(path.join(root, 'System32/WindowsPowerShell/v1.0/powershell.exe'),
      ['-NoProfile', '-NonInteractive', '-Command',
        "$p=Get-ItemProperty -LiteralPath 'HKCU:\\Software\\Microsoft\\Windows\\CurrentVersion\\Internet Settings'; if ($p.ProxyEnable -eq 1) { $p.ProxyServer }"],
      { env, windowsHide: true, signal, timeout: 4000, maxBuffer: 4096 },
      (error, stdout) => resolve(error ? null : localProxy(stdout)));
  });
}

// Keep credentials out of the process command line and all error messages.
// Only the official provisioning endpoint and a validated HTTPS MCP origin are allowed.
export function postViaProxy(url, { proxy, env, signal, token, body, agent }) {
  const provisioning = url === api;
  if (!proxy || proxy !== localProxy(proxy) || (provisioning ? token !== undefined :
      !url.endsWith('/mcp') || !tunnelBase.test(url.slice(0, -4)) || !/^[A-Za-z0-9_-]{32,128}$/.test(token || ''))) {
    throw Error('不支持的分享请求。');
  }
  const args = ['--disable', '--silent', '--proto', '=https', '--proxy', proxy, '--connect-timeout', '5',
    '--max-time', provisioning ? '13' : '6', '--max-filesize', '1048576', '--header', 'Content-Type: application/json',
    '--data-binary', provisioning ? '' : body, '--write-out', '\n%{http_code}\n%{content_type}', url];
  if (provisioning) args.push('--user-agent', /^cloudflared\/[\d.]+$/.test(agent) ? agent : 'cloudflared');
  else args.push('--header', 'Accept: application/json, text/event-stream', '--header', '@-');
  return new Promise((resolve, reject) => {
    const proc = execFile(path.join(process.env.SystemRoot, 'System32/curl.exe'), args,
      { env, windowsHide: true, signal, maxBuffer: 1100000, timeout: 14500 },
      (error, output) => {
        if (error) {
          const code = ({ 5:'ENOTFOUND', 6:'ENOTFOUND', 7:'ECONNREFUSED', 28:'ETIMEDOUT', 35:'TLS', 60:'TLS', ENOENT:'ENOENT' })[error.code] || 'PROXY_ERROR';
          reject(Object.assign(Error('系统代理连接失败。'), { code }));
          return;
        }
        const meta = /\n(\d{3})\n([^\r\n]*)$/.exec(output);
        if (!meta) return reject(Error('系统代理返回格式异常。'));
        resolve({ status: Number(meta[1]), type: meta[2], text: output.slice(0, meta.index) });
      });
    proc.stdin.on('error', () => {}); // execFile handles early exit.
    proc.stdin.end(provisioning ? '' : 'Authorization: Bearer ' + token + '\n');
  });
}

// cloudflared 2026.10.7 builds its own Go transport without ProxyFromEnvironment.
// Forward only one empty POST from the child, never arbitrary destinations or headers.
export async function provisionBridge(options, post = postViaProxy) {
  const prefix = '/' + randomBytes(24).toString('hex');
  let used = false, failure;
  const server = http.createServer({ requestTimeout: 5000, headersTimeout: 4000 }, async (req, res) => {
    const authority = '127.0.0.1:' + server.address()?.port;
    res.setHeader('Connection', 'close');
    res.setHeader('Cache-Control', 'no-store');
    if (used || req.method !== 'POST' || req.url !== prefix + '/tunnel' || req.headers.host !== authority ||
        req.headers.origin || req.headers['transfer-encoding'] || Number(req.headers['content-length'] || 0) !== 0) {
      res.writeHead(404).end();
      return;
    }
    used = true;
    try {
      const { status, text } = await post(api, { ...options, agent: req.headers['user-agent'] });
      if (status !== 200) failure = status;
      res.writeHead(status, { 'Content-Type': 'application/json' }).end(text);
    } catch (error) {
      failure = error.code || 'PROXY_ERROR';
      res.writeHead(502).end();
    }
  });
  server.listen(0, '127.0.0.1');
  await once(server, 'listening');
  return {
    url: 'http://127.0.0.1:' + server.address().port + prefix,
    failure: () => failure,
    close() { server.close(); server.closeAllConnections(); },
  };
}
