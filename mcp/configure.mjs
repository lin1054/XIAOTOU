import * as fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const directory = path.dirname(fileURLToPath(import.meta.url));
const config = { mcpServers: { 'xiaotou-project': { command: process.execPath, args: [path.join(directory, 'server.mjs')] } } };
const output = path.join(directory, 'client-config.json');
await fs.writeFile(output, `${JSON.stringify(config, null, 2)}\n`);
console.log(`Generated ${output}`);
