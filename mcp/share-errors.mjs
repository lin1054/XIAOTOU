// A cloudflared error may include a URL, proxy credentials, or an entire response.
// Return only fixed text and validated numeric codes. Do not attach the raw error.
function httpHint(status) {
  if (status === 429) return 'HTTP 429，请求过于频繁，请稍后再试。';
  if (status === 403) return 'HTTP 403，访问被拒绝，请检查网络访问限制及转发的 Host 设置。';
  if (status === 401) return 'HTTP 401，认证未通过，请重新开启分享并使用新配置。';
  if (status >= 500 && status <= 599) return 'HTTP ' + status + '，中转服务或上游暂时不可用，请稍后重试。';
  return 'HTTP ' + status + '，未收到预期的服务响应，请检查转发配置。';
}

function networkHint(text) {
  if (/no such host|server misbehaving|getaddrinfo|ENOTFOUND|EAI_AGAIN|lookup\s|DNS (?:query|resolution|lookup|error|failed)/i.test(text)) {
    return 'DNS 解析失败，请检查本机 DNS 和网络连接。';
  }
  if (/timeout|timed out|ETIMEDOUT|deadline exceeded|context canceled|AbortError/i.test(text)) {
    return '连接超时，请检查网络连接后重试。';
  }
  if (/x509|certificate|cert_|_cert\b|TLS|SSL|self.signed|unable_to_verify/i.test(text)) {
    return 'TLS 证书或握手校验失败，请检查系统时间和网络证书。';
  }
  if (/ECONNRESET|ECONNREFUSED|EHOSTUNREACH|ENETUNREACH|connection (?:refused|reset|aborted)|forcibly closed|actively refused|network is unreachable|unexpected EOF/i.test(text)) {
    return '网络连接被拒绝或中断，请检查网络访问限制后重试。';
  }
}

export function tunnelFailure(logText, exitCode) {
  const text = typeof logText === 'string' ? logText : '';
  const status = text.match(/(?:HTTP(?:\/[\d.]+)?|(?:response\s+)?status(?:[\s_-]*code)?|response[\s_-]*code|error[\s_-]*code)["' :=\\]+([45]\d{2})\b/i)
    || text.match(/\b(429|403|5\d{2})\s+(?:Too Many Requests|Forbidden|Bad Gateway|Service Unavailable|Internal Server Error|Gateway Timeout)\b/i);
  let hint;
  if (status) hint = httpHint(Number(status[1]));
  else if (/too many requests|rate limit/i.test(text)) hint = httpHint(429);
  else if (/\bforbidden\b/i.test(text)) hint = httpHint(403);
  else if (/flag provided but not defined|incorrect usage|unknown (?:flag|option|command)|invalid (?:flag|value|config)|error parsing|yaml:|(?:read|load|parse|open).*config(?:uration)? file/i.test(text)) {
    hint = '分享组件的参数或配置文件有误，请检查 cloudflared 版本及隧道配置。';
  } else if (/:7844\b|port\s+7844\b/i.test(text)) {
    hint = '连接 Cloudflare 边缘节点失败，请检查当前网络是否允许出站访问 7844 端口。';
  } else if (/EACCES|EPERM|access (?:is )?denied|permission denied/i.test(text)) {
    hint = '分享组件权限不足，请检查可执行文件及配置文件的访问权限。';
  } else if (/ENOENT|cannot find the file/i.test(text)) {
    hint = '找不到分享组件或配置文件，请检查 cloudflared 安装。';
  } else {
    hint = networkHint(text) || '分享组件未返回可用地址，请检查网络及组件版本后重试。';
  }
  const exit = Number.isInteger(exitCode) && exitCode >= 0 && exitCode <= 0xffffffff ? '（退出码 ' + exitCode + '）' : '';
  return new Error('无法建立临时隧道' + exit + '。' + hint);
}

export function handshakeFailure(reason) {
  const hint = Number.isInteger(reason) && reason >= 400 && reason <= 599
    ? httpHint(reason)
    : networkHint(typeof reason === 'string' ? reason : '');
  return new Error('隧道已获得地址，但外网 MCP 握手失败。' +
    (hint || '未收到有效的初始化响应，请确认网络连接后重试。') + '尚未生成可用配置。');
}
