import * as fs from 'node:fs/promises';
import { randomBytes } from 'node:crypto';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const directory = path.dirname(fileURLToPath(import.meta.url));
const secrets = path.join(directory, '.secrets');
await fs.mkdir(secrets, { recursive: true, mode: 0o700 });
const tokenFile = path.join(secrets, 'remote-token.txt');
try {
  await fs.writeFile(tokenFile, `${randomBytes(32).toString('base64url')}\n`, { flag: 'wx', mode: 0o600 });
} catch (error) { if (error.code !== 'EEXIST') throw error; }
const settingsFile = path.join(directory, 'remote-settings.json');
try {
  await fs.writeFile(settingsFile, `${JSON.stringify({ host: '127.0.0.1', port: 8765, allowedOrigins: [] }, null, 2)}\n`, { flag: 'wx' });
} catch (error) { if (error.code !== 'EEXIST') throw error; }
console.log(`Remote settings prepared: ${settingsFile}`);
console.log(`Credential saved locally (not printed): ${tokenFile}`);
console.log('No HTTP listener, VPN, firewall rule or client registration was started.');
