import assert from 'node:assert/strict';
import http from 'node:http';
import { randomBytes } from 'node:crypto';
import test from 'node:test';
import { Client, StreamableHTTPClientTransport } from '@modelcontextprotocol/client';
import { startHttpServer } from '../http-server.mjs';
import { createProject, DEFAULT_PROJECT } from '../project.mjs';

const expectedTools = ['project_status', 'check_paths', 'build_map', 'launch_game', 'list_tests', 'run_tests', 'read_runtime_log', 'read_project_doc'].sort();
const expectedResources = ['index', 'operations', 'gameplay'].map(name => `xiaotou://project/${name}`).sort();
const tokenForTest = () => randomBytes(32).toString('base64url');

function payload(result) {
  assert.notEqual(result.isError, true, JSON.stringify(result.content));
  return JSON.parse(result.content.filter(block => block.type === 'text').map(block => block.text).join(''));
}

// Raw node:http requests preserve duplicate Authorization headers and let the
// tests exercise Host validation and chunked bodies without fetch normalization.
function request(url, { method = 'POST', headers = {}, body = '', chunks } = {}) {
  return new Promise((resolve, reject) => {
    const req = http.request(url, { method, headers, agent: false }, res => {
      let text = '';
      res.setEncoding('utf8');
      res.on('data', chunk => { text += chunk; });
      res.once('error', reject);
      res.once('end', () => resolve({ status: res.statusCode, headers: res.headers, text }));
    });
    req.setTimeout(5000, () => req.destroy(new Error('HTTP test request timed out')));
    req.once('error', reject);
    if (chunks) for (const chunk of chunks) req.write(chunk);
    else if (body) req.write(body);
    req.end();
  });
}

function rpcHeaders(token) {
  return { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json', Accept: 'application/json, text/event-stream' };
}

const listBody = JSON.stringify({ jsonrpc: '2.0', id: 1, method: 'tools/list', params: {} });

async function rejected(client, name, args) {
  let result;
  try {
    result = await client.callTool({ name, arguments: args }, { timeout: 5000 });
  } catch (error) {
    assert.equal(error.code, -32602, `Unexpected rejection: ${error.message}`);
    return;
  }
  assert.equal(result.isError, true, `Unsafe arguments were accepted for ${name}`);
  assert.ok(result.content.some(block => block.type === 'text' && block.text.length));
}

for (const mode of ['auto', 'legacy']) {
  test(`real HTTP ${mode}: tools, documents, resources and argument validation`, { timeout: 25_000 }, async t => {
    const token = tokenForTest();
    const forbiddenProcessCalls = [];
    const project = createProject({ projectRoot: DEFAULT_PROJECT, runner: async (...args) => {
      forbiddenProcessCalls.push(args);
      throw new Error('Process execution is forbidden in HTTP protocol tests');
    } });
    const instance = await startHttpServer({ port: 0, token, project });
    const client = new Client({ name: 'xiaotou-http-test', version: '1.0.0' }, mode === 'auto' ? { versionNegotiation: { mode: 'auto' } } : undefined);
    const errors = [];
    const exchanges = [];
    client.onerror = error => errors.push(error.message);
    try {
      assert.equal(instance.server.address().address, '127.0.0.1');
      await client.connect(new StreamableHTTPClientTransport(new URL(instance.url), {
        authProvider: { token: async () => token },
        async fetch(input, init) {
          const response = await fetch(input, init);
          const body = typeof init?.body === 'string' ? JSON.parse(init.body) : undefined;
          exchanges.push({ method: init?.method, rpcMethod: body?.method, status: response.status, contentType: response.headers.get('content-type') });
          return response;
        },
      }), { timeout: 5000 });
      assert.equal(client.getProtocolEra(), mode === 'auto' ? 'modern' : 'legacy');
      const version = client.getNegotiatedProtocolVersion();
      if (mode === 'auto') assert.equal(version, '2026-07-28');
      else assert.match(version, /^2025-/);
      const { tools } = await client.listTools({}, { timeout: 5000 });
      assert.deepEqual(tools.map(tool => tool.name).sort(), expectedTools);
      const index = payload(await client.callTool({ name: 'read_project_doc', arguments: { document: 'index' } }, { timeout: 5000 }));
      assert.equal(index.document, 'index');
      assert.match(index.text, /项目模块内容索引/);
      const { resources } = await client.listResources({}, { timeout: 5000 });
      assert.deepEqual(resources.map(resource => resource.uri).sort(), expectedResources);
      const read = await client.readResource({ uri: 'xiaotou://project/index' }, { timeout: 5000 });
      assert.equal(read.contents.length, 1);
      assert.equal(read.contents[0].uri, 'xiaotou://project/index');
      assert.equal(read.contents[0].mimeType, 'text/markdown');
      assert.equal(read.contents[0].text, index.text);

      await rejected(client, 'read_project_doc', { document: 'index', unexpected: true });
      await rejected(client, 'read_project_doc', { document: '../../tools/local-tools.json' });
      await rejected(client, 'read_project_doc', { document: 'handbook' });
      await rejected(client, 'read_project_doc', { document: 'handbook-01' });
      await rejected(client, 'run_tests', { tests: ['shop-empty-button; Write-Output MCP_INJECTION'] });
      await rejected(client, 'run_tests', { tests: ['shop-empty-button'], executable: 'cmd.exe' });
      assert.equal(payload(await client.callTool({ name: 'read_project_doc', arguments: {} }, { timeout: 5000 })).document, 'index');
      assert.deepEqual(forbiddenProcessCalls, [], 'No subprocess, build or game launch may run');
      assert.deepEqual(errors, []);
      const results = exchanges.filter(exchange => exchange.method === 'POST' && exchange.status === 200);
      assert.ok(results.some(exchange => exchange.rpcMethod === 'tools/call'));
      assert.ok(results.some(exchange => exchange.rpcMethod === (mode === 'legacy' ? 'initialize' : 'server/discover')));
      for (const exchange of results) assert.match(exchange.contentType || '', /^application\/json(?:\s*;|$)/i, `${mode} ${exchange.rpcMethod} must return JSON, not SSE`);
      t.diagnostic(`protocol=${version}; tools=${tools.length}; resources=${resources.length}; no process/build/launch calls`);
    } finally {
      await client.close();
      await instance.close();
    }
    assert.deepEqual(errors, [], 'No protocol errors during HTTP teardown');
  });
}

test('HTTP credentials: missing, wrong and duplicate Bearer headers are refused without disclosure', { timeout: 15_000 }, async () => {
  const token = tokenForTest();
  const wrong = tokenForTest();
  const instance = await startHttpServer({ port: 0, token });
  try {
    const attempts = [
      { 'Content-Type': 'application/json' },
      rpcHeaders(wrong),
      { ...rpcHeaders(token), Authorization: [`Bearer ${token}`, `Bearer ${token}`] },
      ['Host', new URL(instance.url).host, 'Content-Type', 'application/json', 'Authorization', `Bearer ${token}`, 'authorization', `Bearer ${token}`],
      { ...rpcHeaders(token), Authorization: `Basic ${token}` },
    ];
    for (const headers of attempts) {
      const response = await request(instance.url, { headers, body: listBody });
      assert.equal(response.status, 401);
      assert.match(response.headers['www-authenticate'], /^Bearer /);
      assert.equal(response.headers['cache-control'], 'no-store');
      const disclosure = JSON.stringify(response);
      assert.equal(disclosure.includes(token), false);
      assert.equal(disclosure.includes(wrong), false);
      assert.deepEqual(JSON.parse(response.text), { error: 'Unauthorized' });
    }
  } finally { await instance.close(); }
});

test('HTTP Host and Origin allowlists reject forged requests before MCP handling', { timeout: 15_000 }, async () => {
  const token = tokenForTest();
  const allowedOrigin = 'https://approved.example';
  const instance = await startHttpServer({ port: 0, token, allowedOrigins: [allowedOrigin] });
  try {
    const port = instance.server.address().port;
    for (const host of ['evil.example', `evil.example:${port}`, '127.0.0.1', `127.0.0.1:${port + 1}`]) {
      const response = await request(instance.url, { headers: { ...rpcHeaders(token), Host: host }, body: listBody });
      assert.equal(response.status, 403);
      assert.deepEqual(JSON.parse(response.text), { error: 'Invalid Host' });
    }
    const duplicateHost = await request(instance.url, {
      headers: ['Host', `127.0.0.1:${port}`, 'host', `127.0.0.1:${port}`, 'Authorization', `Bearer ${token}`, 'Content-Type', 'application/json'],
      body: listBody,
    });
    assert.equal(duplicateHost.status, 403);
    assert.deepEqual(JSON.parse(duplicateHost.text), { error: 'Invalid Host' });
    for (const origin of ['https://evil.example', 'null', 'not an origin', 'https://approved.example:444']) {
      const response = await request(instance.url, { headers: { ...rpcHeaders(token), Origin: origin }, body: listBody });
      assert.equal(response.status, 403);
      assert.deepEqual(JSON.parse(response.text), { error: 'Invalid Origin' });
    }
    const duplicateOrigin = await request(instance.url, {
      headers: ['Host', `127.0.0.1:${port}`, 'Origin', allowedOrigin, 'origin', allowedOrigin, 'Authorization', `Bearer ${token}`, 'Content-Type', 'application/json'],
      body: listBody,
    });
    assert.equal(duplicateOrigin.status, 403);
    assert.deepEqual(JSON.parse(duplicateOrigin.text), { error: 'Invalid Origin' });
    for (const extra of [{}, { Host: `localhost:${port}` }, { Origin: allowedOrigin }]) {
      const response = await request(instance.url, { headers: { ...rpcHeaders(token), ...extra }, body: listBody });
      assert.equal(response.status, 200, response.text);
      assert.match(response.text, /read_project_doc/);
    }
  } finally { await instance.close(); }

  const defaults = await startHttpServer({ port: 0, token });
  try {
    const response = await request(defaults.url, { headers: { ...rpcHeaders(token), Origin: allowedOrigin }, body: listBody });
    assert.equal(response.status, 403, 'Origin is denied by default even with valid credentials');
  } finally { await defaults.close(); }
});

test('HTTP routes, media types and declared/chunked body bounds fail closed', { timeout: 15_000 }, async () => {
  const token = tokenForTest();
  const instance = await startHttpServer({ port: 0, token });
  try {
    for (const pathname of ['/other', '/mcp?token=ignored', '/mcp/']) {
      const url = new URL(instance.url);
      url.pathname = pathname.split('?')[0];
      url.search = pathname.includes('?') ? pathname.slice(pathname.indexOf('?')) : '';
      const response = await request(url, { headers: rpcHeaders(token), body: listBody });
      assert.equal(response.status, 404);
    }
    for (const contentType of [undefined, 'text/plain', 'application/octet-stream']) {
      const headers = rpcHeaders(token);
      if (contentType === undefined) delete headers['Content-Type'];
      else headers['Content-Type'] = contentType;
      assert.equal((await request(instance.url, { headers, body: listBody })).status, 415);
    }
    assert.equal((await request(instance.url, { headers: { ...rpcHeaders(token), 'Content-Encoding': 'gzip' }, body: listBody })).status, 415);
    const method = await request(instance.url, { method: 'PATCH', headers: rpcHeaders(token) });
    assert.equal(method.status, 405);
    assert.match(method.headers.allow, /POST/);
    for (const method of ['GET', 'DELETE']) {
      assert.equal((await request(instance.url, { method, headers: rpcHeaders(token) })).status, 405, 'Stateless MCP does not expose session methods');
    }
    const declared = await request(instance.url, { headers: { ...rpcHeaders(token), 'Content-Length': String(64 * 1024 + 1) } });
    assert.equal(declared.status, 413);
    const chunked = await request(instance.url, {
      headers: { ...rpcHeaders(token), 'Transfer-Encoding': 'chunked' },
      chunks: [Buffer.alloc(32 * 1024, 0x20), Buffer.alloc(32 * 1024 + 1, 0x20)],
    });
    assert.equal(chunked.status, 413);
    assert.equal((await request(instance.url, { headers: rpcHeaders(token), body: listBody })).status, 200, 'Rejected bodies must release capacity');
  } finally { await instance.close(); }
});

test('HTTP concurrency: a delayed tool receives 429 competition, then capacity recovers', { timeout: 15_000 }, async () => {
  const token = tokenForTest();
  let release, entered;
  const gate = new Promise(resolve => { release = resolve; });
  const started = new Promise(resolve => { entered = resolve; });
  let reads = 0;
  const project = {
    async readDoc({ document = 'index' } = {}) {
      reads++;
      entered();
      await gate;
      return { document, text: 'delayed document' };
    },
  };
  const instance = await startHttpServer({ port: 0, token, project, maxInFlight: 1 });
  const client = new Client({ name: 'xiaotou-http-limit-test', version: '1.0.0' });
  let pending;
  try {
    await client.connect(new StreamableHTTPClientTransport(new URL(instance.url), { authProvider: { token: async () => token } }), { timeout: 5000 });
    pending = client.callTool({ name: 'read_project_doc', arguments: {} }, { timeout: 5000 });
    // Attach the failure handler immediately so a timeout cannot become an
    // unhandled rejection while the raw competing request is in flight.
    pending.catch(() => {});
    let timer;
    try {
      await Promise.race([started, new Promise((_, reject) => { timer = setTimeout(() => reject(new Error('Delayed tool did not start')), 5000); })]);
    } finally { clearTimeout(timer); }
    const busy = await request(instance.url, { headers: rpcHeaders(token), body: listBody });
    assert.equal(busy.status, 429);
    assert.equal(busy.headers['retry-after'], '1');
    assert.deepEqual(JSON.parse(busy.text), { error: 'Too many active requests' });
    assert.equal(reads, 1);
    release();
    assert.equal(payload(await pending).text, 'delayed document');
    assert.deepEqual((await client.listTools({}, { timeout: 5000 })).tools.map(tool => tool.name).sort(), expectedTools);
    const recovery = await request(instance.url, { headers: rpcHeaders(token), body: listBody });
    assert.equal(recovery.status, 200, recovery.text);
  } finally {
    release();
    if (pending) await pending.catch(() => {});
    await client.close();
    await instance.close();
  }
});
