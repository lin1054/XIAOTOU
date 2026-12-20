import test from 'node:test';
import assert from 'node:assert/strict';
import { randomBytes } from 'node:crypto';
import { EventEmitter } from 'node:events';
import { extractTunnelUrl, tunnelEnvironment, shareConfig, observeTunnel, waitForTunnelUrl } from '../quick-share.mjs';

// Pure-function fixtures only. Never read .secrets or start HTTP/cloudflared.
const BASE = 'https://gentle-river-123.trycloudflare.com';
const TOKEN = randomBytes(32).toString('base64url');
const userInfo = `user:${TOKEN}@`;

function assertNoTunnelUrl(text) {
  let result;
  try { result = extractTunnelUrl(text); } catch { return; }
  assert.ok(result === undefined || result === null, 'unsafe input must not yield a tunnel URL');
}

const UNSAFE_URLS = [
  'http://gentle-river-123.trycloudflare.com',
  'https://trycloudflare.com',
  'https://nested.gentle-river-123.trycloudflare.com',
  `${BASE}.evil.example`,
  `${BASE}:443`,
  `${BASE}:8443`,
  `${BASE}/`,
  `${BASE}/mcp`,
  `${BASE}/../mcp`,
  `${BASE}?token=fake`,
  `${BASE}#fragment`,
  `${BASE}@evil.example`,
  `${BASE}%2Fevil`,
  `${BASE}%40evil.example`,
  `${BASE}\\evil`,
  'https://user@gentle-river-123.trycloudflare.com',
  `https://${userInfo}gentle-river-123.trycloudflare.com`,
  'https://gentle_river.trycloudflare.com',
  'https://gentle-river-123.trycloudflare.com.',
  'https://-invalid.trycloudflare.com',
  'https://invalid-.trycloudflare.com',
  'https://.trycloudflare.com',
];

test('extracts an exact HTTPS Quick Tunnel base URL and ordinary multiline log text', () => {
  assert.equal(extractTunnelUrl(BASE), BASE);
  assert.equal(extractTunnelUrl(`2026-11-03T00:10:00Z INF Quick Tunnel created\n| ${BASE} |\nwaiting for connections`), BASE);
  assert.equal(extractTunnelUrl(`Visit (${BASE}) to connect.`), BASE);
  assert.equal(extractTunnelUrl(`before\r\n\t${BASE}\r\nafter`), BASE);
  assert.equal(extractTunnelUrl('https://a.trycloudflare.com'), 'https://a.trycloudflare.com');
});

test('does not truncate malicious URLs to an apparently valid Quick Tunnel prefix', () => {
  for (const value of UNSAFE_URLS) {
    assertNoTunnelUrl(value);
    assertNoTunnelUrl(`INFO tunnel URL ${value}\n`);
  }
});

test('does not extract a valid-looking URL embedded inside a different URL or word', () => {
  for (const value of [
    `prefix${BASE}`,
    `https://evil.example/?redirect=${BASE}`,
    `https://evil.example/#${BASE}`,
    `https://${'a'.repeat(64)}.trycloudflare.com`,
    '', 'No Quick Tunnel URL in this log',
  ]) assertNoTunnelUrl(value);
});

test('share config contains the complete Codex URL and static Authorization header', () => {
  const config = shareConfig(BASE, TOKEN);
  assert.equal(typeof config, 'string');
  assert.match(config, /^\[mcp_servers\.xiaotou_share\]\s*$/m);
  assert.ok(config.includes(`${BASE}/mcp`));
  assert.match(config, /^url\s*=\s*["']https:\/\/gentle-river-123\.trycloudflare\.com\/mcp["']\s*$/m);
  assert.match(config, /http_headers/);
  assert.ok(config.includes(`Bearer ${TOKEN}`));
  assert.match(config, /Authorization\s*=\s*["']Bearer [A-Za-z0-9_-]+["']/);
  assert.doesNotMatch(config, /bearer_token_env_var|env_http_headers|\$\{|process\.env/);
});

test('share config rejects non-base URLs and URL/TOML injection', () => {
  for (const value of [
    ...UNSAFE_URLS,
    ` ${BASE}`, `${BASE} `,
    `${BASE}"\n[mcp_servers.injected]\ncommand="evil"`,
    `${BASE}'\r\ncommand='evil'`,
    `${BASE}\0`, undefined, null, 123,
  ]) assert.throws(() => shareConfig(value, TOKEN));
});

test('share config validates token length/type and rejects TOML/header injection', () => {
  for (const value of [
    undefined, null, 123, false, '', 'a'.repeat(31), 'a'.repeat(129),
    `${TOKEN} `, ` ${TOKEN}`, `${TOKEN}=`, `${TOKEN}/`, `${TOKEN}+`,
    `${TOKEN}\n`, `${TOKEN}\r\nX-Injected: true`, `${TOKEN}\0`,
    `${TOKEN}"\ncommand="evil"`, `${TOKEN}'\ncommand='evil'`, `${TOKEN}汉`,
  ]) assert.throws(() => shareConfig(BASE, value));
  for (const valid of ['a'.repeat(32), 'a'.repeat(128), TOKEN]) {
    assert.ok(shareConfig(BASE, valid).includes(`Bearer ${valid}`));
  }
});

test('tunnel environment preserves required Windows variables independently of key case', () => {
  const source = Object.freeze({
    sYsTeMrOoT: 'fixture-windows', wInDiR: 'fixture-windows',
    pAtH: 'fixture-system32', tEmP: 'fixture-temp', tMp: 'fixture-tmp',
    uSeRpRoFiLe: 'fixture-profile', aPpDaTa: 'fixture-roaming',
    lOcAlApPdAtA: 'fixture-local', pRoGrAmDaTa: 'fixture-programdata',
  });
  const actual = tunnelEnvironment(source);
  const normalized = Object.fromEntries(Object.entries(actual).map(([key, value]) => [key.toUpperCase(), value]));
  for (const [key, value] of Object.entries(source)) assert.equal(normalized[key.toUpperCase()], value);
  assert.notEqual(actual, source);
});

test('tunnel environment uses a positive allowlist and never forwards credentials or proxy settings', () => {
  const secrets = {
    proxy_token: TOKEN, PROXY_TOKEN: TOKEN, PrOxY_ToKeN: TOKEN,
    XIAOTOU_MCP_TOKEN: TOKEN, xiaotou_mcp_token: TOKEN,
    TUNNEL_TOKEN: TOKEN, CF_API_TOKEN: TOKEN,
    OPENAI_API_KEY: TOKEN, AWS_SECRET_ACCESS_KEY: TOKEN,
    HTTP_PROXY: `http://${userInfo}proxy.invalid:8080`,
    https_proxy: `http://${userInfo}proxy.invalid:8080`,
    ALL_PROXY: `socks5://${userInfo}proxy.invalid:8080`,
    NODE_OPTIONS: '--import=untrusted-fixture',
    TUNNEL_URL: 'https://untrusted-fixture.invalid',
    UNKNOWN_FUTURE_VARIABLE: 'not-an-allowed-operating-system-variable',
  };
  const source = Object.freeze({ SystemRoot: 'fixture-windows', TEMP: 'fixture-temp', ...secrets });
  const before = JSON.stringify(source);
  const actual = tunnelEnvironment(source);
  const names = new Set(Object.keys(actual).map(key => key.toUpperCase()));
  for (const key of Object.keys(secrets)) assert.equal(names.has(key.toUpperCase()), false, `must not forward ${key}`);
  for (const value of Object.values(secrets)) assert.ok(!Object.values(actual).includes(value));
  assert.equal(JSON.stringify(source), before, 'caller environment must remain unchanged');
  assert.ok(Object.values(actual).includes('fixture-windows'));
});

function simulatedTunnel() {
  const child = new EventEmitter();
  child.stdout = new EventEmitter();
  child.stderr = new EventEmitter();
  child.exitCode = null;
  child.signalCode = null;
  return child;
}

async function settlesPromptly(promise) {
  let timer;
  try {
    return await Promise.race([
      promise,
      new Promise((_, reject) => { timer = setTimeout(() => reject(new Error('simulated wait did not settle promptly')), 250); }),
    ]);
  } finally { clearTimeout(timer); }
}

test('aborting URL discovery promptly rejects without waiting for its timeout', async () => {
  const child = simulatedTunnel();
  const state = observeTunnel(child);
  const controller = new AbortController();
  const reason = new Error('fixture cancellation');
  const pending = waitForTunnelUrl(child, state, controller.signal, 1_000);
  const rejected = assert.rejects(pending, error => error === reason);
  try {
    controller.abort(reason);
    await settlesPromptly(rejected);
  } finally { child.emit('close'); }
});

test('a tunnel closing before emitting its URL promptly rejects discovery', async () => {
  const child = simulatedTunnel();
  const state = observeTunnel(child);
  const controller = new AbortController();
  const pending = waitForTunnelUrl(child, state, controller.signal, 1_000);
  const rejected = assert.rejects(pending, /隧道|tunnel/i);
  try {
    child.exitCode = 1;
    child.emit('close', 1, null);
    await settlesPromptly(rejected);
  } finally { controller.abort(); }
});

test('observing an already signal-exited tunnel immediately resolves without a new close event', async () => {
  const child = simulatedTunnel();
  child.signalCode = 'SIGTERM';
  const state = observeTunnel(child);
  assert.equal(state.ended(), true);
  await settlesPromptly(state.done);
});
