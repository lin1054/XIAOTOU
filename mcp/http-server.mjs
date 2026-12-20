import http from 'node:http';
import { isIP } from 'node:net';
import { createHash, timingSafeEqual } from 'node:crypto';
import * as fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { parseArgs } from 'node:util';
import { createMcpHandler, isLegacyRequest, WebStandardStreamableHTTPServerTransport } from '@modelcontextprotocol/server';
import { toNodeHandler } from '@modelcontextprotocol/node';
import { createServer } from './factory.mjs';
import { createProject } from './project.mjs';

const directory = path.dirname(fileURLToPath(import.meta.url));
const MAX_BODY_BYTES = 64 * 1024;

export function validateBindAddress(host) {
  if (typeof host !== 'string' || isIP(host) !== 4) throw new Error('Bind address must be an explicit private/VPN IPv4 address');
  const [a, b] = host.split('.').map(Number);
  if (!(host === '127.0.0.1' || a === 10 || (a === 172 && b >= 16 && b <= 31)
    || (a === 192 && b === 168) || (a === 100 && b >= 64 && b <= 127))) {
    throw new Error('Only loopback, private LAN or VPN IPv4 addresses may be bound');
  }
  return host;
}

function tokenDigest(token) {
  return createHash('sha256').update(token).digest();
}

function answer(res, status, message, headers = {}) {
  res.writeHead(status, { 'Content-Type': 'application/json', 'Cache-Control': 'no-store', 'X-Content-Type-Options': 'nosniff', 'Connection': 'close', ...headers });
  res.end(JSON.stringify({ error: message }));
}

export async function startHttpServer({ host = '127.0.0.1', port = 8765, token,
  project = createProject(), allowedOrigins = [], maxInFlight = 8 } = {}) {
  validateBindAddress(host);
  if (!Number.isInteger(port) || port < 0 || port > 65535) throw new Error('Invalid HTTP port');
  if (typeof token !== 'string' || !/^[A-Za-z0-9_-]{32,128}$/.test(token)) throw new Error('A random token of at least 32 URL-safe characters is required');
  if (!Number.isInteger(maxInFlight) || maxInFlight < 1 || maxInFlight > 64) throw new Error('Invalid request concurrency limit');
  if (!Array.isArray(allowedOrigins) || allowedOrigins.some(origin => {
    try { const url = new URL(origin); return !['http:', 'https:'].includes(url.protocol) || url.origin !== origin; } catch { return true; }
  })) throw new Error('Origins must be exact HTTP(S) origins');
  const origins = new Set(allowedOrigins);
  const digest = tokenDigest(token);
  const handler = createMcpHandler(() => createServer(project), { legacy: 'reject', responseMode: 'json', maxRequestBodySize: MAX_BODY_BYTES });
  const nodeHandler = toNodeHandler({
    async fetch(request, options) {
      if (!await isLegacyRequest(request, options?.parsedBody, { maxRequestBodySize: MAX_BODY_BYTES })) return handler.fetch(request, options);
      if (request.method !== 'POST') return Response.json({ jsonrpc: '2.0', error: { code: -32000, message: 'Method not allowed.' }, id: null }, { status: 405, headers: { Allow: 'POST' } });
      const legacyServer = createServer(project);
      const transport = new WebStandardStreamableHTTPServerTransport({ sessionIdGenerator: undefined, enableJsonResponse: true, maxRequestBodySize: MAX_BODY_BYTES });
      try {
        await legacyServer.connect(transport);
        return await transport.handleRequest(request, options);
      } finally {
        // Unlike SSE, JSON resolves only after the final result is buffered.
        // Closing early would discard the resolver; let active tools finish,
        // then release both per-request instances before delivering the JSON.
        await Promise.allSettled([transport.close(), legacyServer.close()]);
      }
    },
  }, { maxRequestBodySize: MAX_BODY_BYTES,
    onerror: () => console.error('MCP HTTP request failed') });
  let active = 0, closing = false;

  const server = http.createServer({ maxHeaderSize: 8192, headersTimeout: 5000, requestTimeout: 15_000, keepAliveTimeout: 5000 }, (req, res) => {
    void (async () => {
      const boundPort = server.address()?.port;
      const authorities = new Set([`${host}:${boundPort}`]);
      if (host === '127.0.0.1') authorities.add(`localhost:${boundPort}`);
      const headerNames = req.rawHeaders.filter((_, index) => index % 2 === 0).map(name => name.toLowerCase());
      if (headerNames.filter(name => name === 'host').length !== 1 || !authorities.has(req.headers.host?.toLowerCase())) return answer(res, 403, 'Invalid Host');
      if (headerNames.filter(name => name === 'origin').length > 1 || (req.headers.origin !== undefined && !origins.has(req.headers.origin))) return answer(res, 403, 'Invalid Origin');
      if (req.url !== '/mcp') return answer(res, 404, 'Not found');
      const authHeaders = headerNames.filter(name => name === 'authorization');
      const credential = typeof req.headers.authorization === 'string' ? req.headers.authorization.match(/^Bearer ([A-Za-z0-9_-]{1,128})$/i)?.[1] : undefined;
      const validToken = timingSafeEqual(digest, tokenDigest(credential || ''));
      if (authHeaders.length !== 1 || !validToken) return answer(res, 401, 'Unauthorized', { 'WWW-Authenticate': 'Bearer realm="xiaotou-project"' });
      if (!['POST', 'GET', 'DELETE'].includes(req.method)) return answer(res, 405, 'Method not allowed', { Allow: 'POST, GET, DELETE' });
      if (req.headers['content-encoding'] && req.headers['content-encoding'] !== 'identity') return answer(res, 415, 'Content encoding is not supported');
      if (req.method === 'POST' && !/^application\/json(?:\s*;|$)/i.test(req.headers['content-type'] || '')) return answer(res, 415, 'JSON content type is required');
      if (req.headers['content-length'] && Number(req.headers['content-length']) > MAX_BODY_BYTES) return answer(res, 413, 'Request body is too large');
      if (closing) return answer(res, 503, 'Server is stopping');
      if (active >= maxInFlight) return answer(res, 429, 'Too many active requests', { 'Retry-After': '1' });
      active++;
      try {
        res.setHeader('Cache-Control', 'no-store');
        res.setHeader('X-Content-Type-Options', 'nosniff');
        await nodeHandler(req, res);
      } finally { active--; }
    })().catch(() => {
      if (!res.headersSent) answer(res, 500, 'Internal server error');
      else res.destroy();
    });
  });
  server.timeout = 0; // A completed request body may initiate a five-minute build.
  server.maxConnections = 64;
  try {
    await new Promise((resolve, reject) => {
      server.once('error', reject);
      server.listen(port, host, () => { server.removeListener('error', reject); resolve(); });
    });
  } catch (error) { await handler.close(); throw error; }
  const url = `http://${host}:${server.address().port}/mcp`;
  return {
    server, url,
    async close() {
      if (closing) return;
      closing = true;
      // Wait for active tools. Closing HTTP never terminates the game or clears an active project lock.
      await new Promise((resolve, reject) => server.close(error => error ? reject(error) : resolve()));
      await handler.close();
    },
  };
}

async function main() {
  const { values } = parseArgs({ options: { host: { type: 'string' }, port: { type: 'string' } } });
  const settings = JSON.parse((await fs.readFile(path.join(directory, 'remote-settings.json'), 'utf8')).replace(/^\uFEFF/, ''));
  const tokenFile = path.join(directory, '.secrets/remote-token.txt');
  const token = process.env.XIAOTOU_MCP_TOKEN || (await fs.readFile(tokenFile, 'utf8')).trim();
  const port = values.port === undefined ? settings.port : Number(values.port);
  if (!Number.isInteger(port) || port < 1 || port > 65535) throw new Error('Choose a port from 1 to 65535');
  const instance = await startHttpServer({ host: values.host || settings.host, port, token, allowedOrigins: settings.allowedOrigins || [] });
  console.error(`Xiaotou MCP listening at ${instance.url}`);
  console.error(`Bearer token required. Credential file: ${tokenFile}`);
  for (const signal of ['SIGINT', 'SIGTERM']) process.once(signal, () => {
    instance.close().catch(() => { console.error('MCP HTTP shutdown failed'); process.exitCode = 1; });
  });
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main().catch(error => { console.error(`MCP HTTP startup failed: ${error.code || error.message}`); process.exitCode = 1; });
}
