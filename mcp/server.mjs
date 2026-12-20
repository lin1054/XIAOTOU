import { serveStdio } from '@modelcontextprotocol/server/stdio';
import { createServer } from './factory.mjs';
import { createStdioProject } from './project.mjs';

const project = await createStdioProject();
// Stdout belongs exclusively to MCP JSON-RPC. HTTP is a separate entry point.
serveStdio(() => createServer(project, { localStdio: true }));
