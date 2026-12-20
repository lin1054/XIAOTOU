// Isolated tests. Only the loopback bridge listens; curl and Cloudflare are never contacted.
import assert from 'node:assert/strict';
import { randomBytes } from 'node:crypto';
import test from 'node:test';
import http from 'node:http';
import childProcess from 'node:child_process';
import { syncBuiltinESMExports } from 'node:module';
import { localProxy, postViaProxy, provisionBridge } from '../quick-network.mjs';

const api = 'https://api.trycloudflare.com/tunnel';
const url = 'https://fixture-only.trycloudflare.com/mcp';
const token = randomBytes(32).toString('base64url');
const userInfo = `user:${token}@`;
const proxy = 'http://127.0.0.1:7890';
const options = { proxy, env: {} };

test('Windows proxy entries select only a credential-free HTTP loopback endpoint', () => {
  for (const entry of ['localhost:7890', '127.0.0.1:7890\r\n', proxy, 'HTTP://LOCALHOST:7890',
    'http=proxy.invalid:8080; https=localhost:7890;ftp=proxy.invalid:8080']) {
    assert.equal(localProxy(entry), proxy);
  }
  assert.equal(localProxy('127.0.0.1:65535'), 'http://127.0.0.1:65535');
  for (const entry of [null, 7890, '', 'localhost:0', 'localhost:65536', '127.0.0.1:-1',
    `http://${userInfo}localhost:7890`, 'localhost:7890@outside.invalid', 'localhost.evil:7890',
    'socks5://127.0.0.1:7890', 'https://127.0.0.1:7890', 'http://127.0.0.1:7890/path',
    '127.0.0.2:7890', '0.0.0.0:7890', '192.168.1.2:7890', 'http=localhost:7890;https=outside.invalid:7890',
    `https=http://${userInfo}127.0.0.1:7890`, 'localhost:7890\r\nX-Header: secret']) {
    assert.equal(localProxy(entry), null);
  }
});

function send(bridge, { method = 'POST', suffix = '/tunnel', headers = {}, body = '' } = {}) {
  const target = new URL(bridge.url);
  assert.equal(target.hostname, '127.0.0.1');
  return new Promise((resolve, reject) => {
    const req = http.request({ hostname: '127.0.0.1', port: target.port, path: target.pathname + suffix,
      agent: false, method, headers, signal: AbortSignal.timeout(3000) }, res => {
      let text = '';
      res.setEncoding('utf8');
      res.on('data', chunk => { text += chunk; });
      res.on('end', () => resolve({ status: res.statusCode, headers: res.headers, text }));
      res.on('error', reject);
    });
    req.on('error', reject);
    req.end(body);
  });
}

test('only the one expected empty POST can obtain provisioning data, even concurrently', async t => {
  const calls = [];
  const bridge = await provisionBridge(options, async (address, params) => {
    calls.push([address, params]);
    return { status: 200, text: '{"success":true}' };
  });
  t.after(() => bridge.close());
  assert.match(bridge.url, /^http:\/\/127\.0\.0\.1:\d+\/[a-f0-9]{48}$/);
  for (const bad of [
    { method: 'GET' }, { method: 'PUT' }, { suffix: '' }, { suffix: '/tunnel/' },
    { suffix: '/tunnel?url=https://outside.invalid' }, { headers: { Host: 'outside.invalid' } },
    { headers: { Origin: 'https://outside.invalid' } }, { body: 'abc' },
    { headers: { 'Transfer-Encoding': 'chunked' } },
  ]) assert.equal((await send(bridge, bad)).status, 404);
  assert.equal(calls.length, 0);
  const headers = { Authorization: 'Bearer ' + token, 'User-Agent': 'cloudflared/2026.10.7', Cookie: 'fixture=private' };
  const results = await Promise.all([send(bridge, { headers }), send(bridge, { headers })]);
  assert.deepEqual(results.map(r => r.status).sort(), [200, 404]);
  const accepted = results.find(r => r.status === 200);
  assert.equal(accepted.headers['cache-control'], 'no-store');
  assert.equal(accepted.text, '{"success":true}');
  assert.equal((await send(bridge)).status, 404);
  assert.deepEqual(calls, [[api, { ...options, agent: headers['User-Agent'] }]]);
  assert.equal(bridge.failure(), undefined);
});

test('failed provisioning consumes the one request and hides transport error details', async t => {
  const bridge = await provisionBridge(options, async () => {
    throw Object.assign(new Error(url + ' Bearer ' + token), { code: 'ECONNREFUSED' });
  });
  t.after(() => bridge.close());
  const result = await send(bridge);
  assert.equal(result.status, 502);
  assert.equal(result.text, '');
  assert.equal(bridge.failure(), 'ECONNREFUSED');
  assert.equal((await send(bridge)).status, 404);
  const limited = await provisionBridge(options, async () => ({ status: 429, text: '{}' }));
  t.after(() => limited.close());
  assert.equal((await send(limited)).status, 429);
  assert.equal(limited.failure(), 429);
});

// Stub the child-process binding as a second safeguard even if URL validation regresses.
test('proxy allows only official URLs and keeps credentials off the command line', async t => {
  const calls = [];
  const stub = t.mock.method(childProcess, 'execFile', (_exe, args, config, done) => {
    const call = { args, config };
    calls.push(call);
    return { stdin: { on() {}, end(data) {
      call.data = data;
      if (call.args.includes(api)) done(Object.assign(new Error(token + url), { code: 28 }));
      else done(null, '{}\n200\napplication/json');
    } } };
  });
  syncBuiltinESMExports();
  t.after(() => { stub.mock.restore(); syncBuiltinESMExports(); });
  const request = { ...options, token, body: '{}' };
  for (const target of [api, api + '/extra', 'https://outside.invalid/mcp', url + '?redirect=1', url + '/',
    url.replace('https:', 'http:'), url.replace('fixture-only', 'evil.invalid@fixture-only'),
    url.replace('.com/', '.com.evil.invalid/'), url.replace('.com/', '.com:8443/')]) {
    assert.throws(() => postViaProxy(target, request), /不支持/);
  }
  for (const change of [{ proxy: 'http://outside.invalid:7890' }, { proxy: `http://${userInfo}localhost:7890` },
    { token: token + '\r\nX-Test: value' }, { token: 'short' }, { token: undefined }]) {
    assert.throws(() => postViaProxy(url, { ...request, ...change }), /不支持/);
  }
  assert.equal(calls.length, 0);
  assert.deepEqual(await postViaProxy(url, request), { status: 200, type: 'application/json', text: '{}' });
  assert.equal(calls[0].data, 'Authorization: Bearer ' + token + '\n');
  assert.ok(!JSON.stringify(calls[0].args).includes(token));
  assert.ok(!JSON.stringify(calls[0].config).includes(token));
  await assert.rejects(postViaProxy(api, options), err => {
    assert.equal(err.code, 'ETIMEDOUT');
    assert.ok(!err.message.includes(token) && !err.message.includes(url));
    return true;
  });
  assert.equal(calls[1].data, '');
});
