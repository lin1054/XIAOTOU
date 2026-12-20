import test from 'node:test';
import assert from 'node:assert/strict';
import { tunnelFailure, handshakeFailure } from '../share-errors.mjs';

test('tunnel failures classify common cloudflared diagnostics', () => {
  for (const [raw, expected] of [
    ['unexpected status code: 429', /429/],
    ['HTTP/2 403 Forbidden', /403/],
    ['HTTP status=503', /503/],
    ['response code: 502', /502/],
    ['lookup api.example: i/o timeout', /DNS/],
    ['dial tcp: context deadline exceeded', /超时/],
    ['net/http: TLS handshake timeout', /超时/],
    ['x509: certificate has expired', /TLS/],
    ['connectex: No connection could be made because the target machine actively refused it.', /连接/],
    ['Error parsing YAML in config file', /参数或配置/],
    ['flag provided but not defined: -protocol', /参数或配置/],
    ['dial tcp 192.0.2.1:7844: i/o timeout', /出站.*7844/],
    ['spawn failed EACCES', /权限/],
    ['ENOENT', /找不到/],
    [undefined, /未返回可用地址/],
  ]) {
    const error = tunnelFailure(raw, 1);
    assert.ok(error instanceof Error);
    assert.match(error.message, /隧道.*退出码 1/);
    assert.match(error.message, expected);
  }
});

test('handshake distinguishes HTTP statuses and transport codes', () => {
  for (const [reason, expected] of [
    [401, /401/], [403, /403/], [429, /429/], [502, /502/], [404, /404/],
    ['ENOTFOUND', /DNS/], ['EAI_AGAIN', /DNS/], ['UND_ERR_CONNECT_TIMEOUT', /超时/],
    ['ETIMEDOUT', /超时/], ['CERT_HAS_EXPIRED', /TLS/], ['SELF_SIGNED_CERT_IN_CHAIN', /TLS/],
    ['ECONNRESET', /中断/], [undefined, /初始化响应/],
  ]) {
    const error = handshakeFailure(reason);
    assert.ok(error instanceof Error);
    assert.match(error.message, /隧道.*握手失败/);
    assert.match(error.message, expected);
  }
});

test('never includes untrusted log, hosts, headers, or invalid diagnostic values', () => {
  const secret = 'https://private-name.trycloudflare.com/mcp Authorization: Bearer NEVER_PRINT_ME';
  for (const error of [tunnelFailure(secret, secret), tunnelFailure('HTTP 502 ' + secret, 1),
    handshakeFailure('DNS lookup ' + secret), handshakeFailure({ message: secret })]) {
    assert.doesNotMatch(error.message, /private-name|https:|Authorization|Bearer|NEVER_PRINT_ME/);
    assert.equal(error.cause, undefined);
  }
});
