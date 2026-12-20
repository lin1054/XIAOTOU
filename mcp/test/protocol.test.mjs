import assert from 'node:assert/strict';
import path from 'node:path';
import test from 'node:test';
import { fileURLToPath } from 'node:url';
import { Client } from '@modelcontextprotocol/client';
import { StdioClientTransport } from '@modelcontextprotocol/client/stdio';
import { DEFAULT_PROJECT } from '../project.mjs';

const serviceDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const expectedTools = ['project_status', 'check_paths', 'build_map', 'launch_game', 'list_tests', 'run_tests', 'run_production', 'read_runtime_log', 'read_project_doc'].sort();
const expectedResources = ['index', 'operations', 'gameplay'].map(name => `xiaotou://project/${name}`).sort();

function payload(result) {
  assert.notEqual(result.isError, true, JSON.stringify(result.content));
  const text = result.content.filter(block => block.type === 'text').map(block => block.text).join('');
  return JSON.parse(text);
}

for (const mode of ['auto', 'legacy']) {
  test(`real stdio ${mode}: tools, documents, resources, validation and clean stdout`, { timeout: 45_000 }, async t => {
    // Deliberately omit versionNegotiation for the default legacy-host case.
    const client = new Client({ name: 'xiaotou-protocol-test', version: '1.0.0' }, mode === 'auto' ? { versionNegotiation: { mode: 'auto' } } : undefined);
    const transport = new StdioClientTransport({
      command: process.execPath, args: [path.join(serviceDir, 'server.mjs')], cwd: serviceDir,
      env: { XIAOTOU_PROJECT_ROOT: mode === 'auto' ? '' : DEFAULT_PROJECT }, stderr: 'pipe',
    });
    let stderr = '';
    transport.stderr?.on('data', chunk => { stderr = (stderr + chunk.toString()).slice(-4096); });
    const protocolErrors = [];
    // Invalid/non-JSON stdout lines are surfaced here even if a later reply
    // completes a request successfully. Do not silently ignore those errors.
    client.onerror = error => protocolErrors.push(error.message);
    try {
      await client.connect(transport, { timeout: 10_000 });
      assert.equal(client.getProtocolEra(), mode === 'auto' ? 'modern' : 'legacy');
      const version = client.getNegotiatedProtocolVersion();
      if (mode === 'auto') assert.equal(version, '2026-07-28');
      else assert.match(version, /^2025-/);

      const { tools } = await client.listTools({}, { timeout: 10_000 });
      assert.deepEqual(tools.map(tool => tool.name).sort(), expectedTools);
      const byName = new Map(tools.map(tool => [tool.name, tool]));
      assert.equal(byName.get('read_project_doc').annotations.readOnlyHint, true);
      assert.equal(byName.get('build_map').annotations.readOnlyHint, false);
      assert.equal(byName.get('launch_game').annotations.readOnlyHint, false);
      assert.equal(byName.get('run_production').annotations.readOnlyHint, false);
      assert.equal(byName.get('run_production').annotations.destructiveHint, true);

      // Only read-only document/resource operations are called on the happy
      // path. Listing build/launch tools never invokes either operation.
      const index = payload(await client.callTool({ name: 'read_project_doc', arguments: { document: 'index' } }, { timeout: 10_000 }));
      assert.equal(index.document, 'index');
      assert.match(index.text, /项目模块内容索引/);
      const { resources } = await client.listResources({}, { timeout: 10_000 });
      assert.deepEqual(resources.map(resource => resource.uri).sort(), expectedResources);
      const read = await client.readResource({ uri: 'xiaotou://project/index' }, { timeout: 10_000 });
      assert.equal(read.contents.length, 1);
      assert.equal(read.contents[0].uri, 'xiaotou://project/index');
      assert.equal(read.contents[0].mimeType, 'text/markdown');
      assert.equal(read.contents[0].text, index.text);
      const gameplay = await client.readResource({ uri: 'xiaotou://project/gameplay' }, { timeout: 10_000 });
      assert.match(gameplay.contents[0].text, /合作防守 RPG/);
      for (let chapter = 0; chapter <= 14; chapter++) {
        const prefix = String(chapter).padStart(2, '0');
        const document = chapter ? `handbook-${prefix}` : 'handbook';
        const page = payload(await client.callTool({ name: 'read_project_doc', arguments: { document } }, { timeout: 10_000 }));
        assert.equal(page.document, document);
        assert.equal(path.basename(path.dirname(page.path)), 'war3lua知识库');
        assert.ok(chapter ? path.basename(page.path).startsWith(prefix + '-') : path.basename(page.path) === 'README.md');
        assert.ok(page.text.length > 100 && !page.truncated);
      }

      async function rejected(name, args) {
        let result;
        try {
          result = await client.callTool({ name, arguments: args }, { timeout: 10_000 });
        } catch (error) {
          // Both protocol-level invalid-params and isError tool results are
          // legitimate refusals; transport failure/timeouts are never accepted.
          assert.equal(error.code, -32602, `Unexpected rejection: ${error.message}`);
          return;
        }
        assert.equal(result.isError, true, `Unsafe arguments were accepted for ${name}`);
        assert.ok(result.content.some(block => block.type === 'text' && block.text.length));
      }
      await rejected('read_project_doc', { document: 'index', unexpected: true });
      await rejected('read_project_doc', { document: '../../tools/local-tools.json' });
      await rejected('read_project_doc', { document: 'handbook-15' });
      await rejected('read_project_doc', { document: 'handbook-01/../README.md' });
      await rejected('run_tests', { tests: ['shop-empty-button; Write-Output MCP_INJECTION'] });
      await rejected('run_production', { action: 'Quick', lockToken: 'override' });
      await rejected('run_production', { action: 'Verify', scope: 'ui' });
      await rejected('run_production', { action: 'Quick', scope: 'gear; exit' });

      // A refused request must not break subsequent protocol requests.
      assert.equal(payload(await client.callTool({ name: 'read_project_doc', arguments: {} }, { timeout: 10_000 })).document, 'index');
      assert.deepEqual(protocolErrors, [], `Protocol/stdout errors; stderr tail: ${stderr}`);
      t.diagnostic(`protocol=${version}; tools=${tools.length}; resources=${resources.length}; no build or launch calls`);
    } finally {
      await client.close();
    }
    assert.deepEqual(protocolErrors, [], `Protocol/stdout errors during teardown; stderr tail: ${stderr}`);
  });
}
