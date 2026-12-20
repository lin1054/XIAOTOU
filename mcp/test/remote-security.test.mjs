import test from 'node:test';
import { randomBytes } from 'node:crypto';
import assert from 'node:assert/strict';
import { startHttpServer, validateBindAddress } from '../http-server.mjs';
import { runProcess } from '../project.mjs';

// Test-only credentials. No test reads the real .secrets directory or token file.
const FAKE_TOKEN = randomBytes(32).toString('base64url');

test('bind validation permits explicit loopback, RFC1918 and VPN CGNAT IPv4 addresses', () => {
  for (const host of [
    '127.0.0.1',
    '10.0.0.1', '10.255.255.254',
    '172.16.0.1', '172.31.255.254',
    '192.168.0.1', '192.168.255.254',
    '100.64.0.1', '100.127.255.254',
  ]) assert.equal(validateBindAddress(host), host);
});

test('bind validation rejects wildcard, public, link-local and adjacent IPv4 ranges', () => {
  for (const host of [
    '0.0.0.0', '8.8.8.8', '1.1.1.1', '169.254.1.1', '255.255.255.255',
    '100.63.255.254', '100.128.0.1',
    '172.15.255.254', '172.32.0.1',
    '192.167.255.254', '192.169.0.1',
    '127.0.0.2',
  ]) assert.throws(() => validateBindAddress(host), /private|loopback|VPN/i);
});

test('bind validation rejects DNS names, IPv6 and noncanonical or malformed addresses', () => {
  for (const host of [
    'localhost', 'vpn.example.test', '::', '::1', 'fc00::1', '::ffff:127.0.0.1',
    '[::1]', '127.1', '0x7f000001', '010.0.0.1', '10.0.0.256',
    '127.0.0.1:8765', 'http://127.0.0.1', ' 10.0.0.1', '10.0.0.1 ',
    '', undefined, null, 123, ['10.0.0.1'],
  ]) assert.throws(() => validateBindAddress(host), /explicit.*IPv4/i);
});

async function rejectStartupToken(token) {
  // Invalid configurations must reject before listening. If a regression accepts one,
  // close its temporary loopback listener before failing the assertion.
  await assert.rejects(async () => {
    const instance = await startHttpServer({ host: '127.0.0.1', port: 0, token, project: {} });
    await instance.close();
  }, /token|URL-safe/i);
}

test('HTTP startup rejects missing, empty, nonstring and short tokens', async () => {
  for (const token of [undefined, null, '', 123, false, [], {}, 'a', 'a'.repeat(31)]) {
    await rejectStartupToken(token);
  }
});

test('HTTP startup rejects malformed, injected and oversized tokens', async () => {
  for (const token of [
    'a'.repeat(129),
    `${FAKE_TOKEN} `, ` ${FAKE_TOKEN}`, `${FAKE_TOKEN}\n`,
    `${FAKE_TOKEN}\r\nX-Injected: true`, `${FAKE_TOKEN}\0`,
    `${FAKE_TOKEN}/`, `${FAKE_TOKEN}+`, `${FAKE_TOKEN}=`, `${FAKE_TOKEN}汉`,
    `Bearer ${FAKE_TOKEN}`,
  ]) await rejectStartupToken(token);
});

async function withFakeToken(key, action) {
  const credentialKeys = Object.keys(process.env).filter(name => name.toUpperCase() === 'XIAOTOU_MCP_TOKEN');
  const previous = credentialKeys.map(name => [name, process.env[name]]);
  const markerName = 'XIAOTOU_MCP_REMOTE_SECURITY_TEST_MARKER';
  const previousMarker = process.env[markerName];
  try {
    for (const name of credentialKeys) delete process.env[name];
    process.env[key] = FAKE_TOKEN;
    process.env[markerName] = 'fixture-preserved';
    await action();
  } finally {
    for (const name of Object.keys(process.env)) {
      if (name.toUpperCase() === 'XIAOTOU_MCP_TOKEN') delete process.env[name];
    }
    for (const [name, value] of previous) process.env[name] = value;
    if (previousMarker === undefined) delete process.env[markerName];
    else process.env[markerName] = previousMarker;
  }
}

async function assertWorkerCredentialAbsent() {
  // Output only booleans, never any credential or environment values. This child is
  // a controlled Node process; no PowerShell, project build or game is involved.
  const source = `process.stdout.write(JSON.stringify({
    credentialPresent: Object.keys(process.env).some(key => key.toUpperCase() === 'XIAOTOU_MCP_TOKEN'),
    markerPresent: process.env.XIAOTOU_MCP_REMOTE_SECURITY_TEST_MARKER === 'fixture-preserved'
  }))`;
  const result = await runProcess(process.execPath, ['-e', source], { timeoutMs: 5_000, killTree: false });
  assert.equal(result.exitCode, 0);
  assert.equal(result.timedOut, false);
  assert.equal(result.stderr, '');
  assert.deepEqual(JSON.parse(result.stdout), { credentialPresent: false, markerPresent: true });
  assert.equal(process.env.XIAOTOU_MCP_TOKEN ?? process.env.xiaotou_mcp_token, FAKE_TOKEN);
}

test('runProcess removes the HTTP bearer token while preserving ordinary worker environment', async () => {
  await withFakeToken('XIAOTOU_MCP_TOKEN', assertWorkerCredentialAbsent);
});

test('runProcess removes case-insensitive Windows spellings of the HTTP bearer environment key', { skip: process.platform !== 'win32' }, async () => {
  await withFakeToken('xiaotou_mcp_token', assertWorkerCredentialAbsent);
});
