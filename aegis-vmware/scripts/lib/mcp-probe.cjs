// Minimal MCP stdio probe: initialize -> tools/list -> JSON result.
// Usage: node mcp-probe.cjs <command> [args...]
// Env: MCP_PROBE_TIMEOUT_MS (default 60000)
'use strict';

const { spawn } = require('node:child_process');

const command = process.argv[2];
const args = process.argv.slice(3);
if (!command) {
  process.stdout.write(JSON.stringify({ ok: false, error: 'No command supplied' }) + '\n');
  process.exit(2);
}

const timeoutMs = Number(process.env.MCP_PROBE_TIMEOUT_MS || 60000);
const child = spawn(command, args, {
  stdio: ['pipe', 'pipe', 'pipe'],
  env: process.env,
  windowsHide: true,
});

let buffer = '';
let stderr = '';
let finished = false;
let nextId = 1;
const pending = new Map();

function finish(result, code) {
  if (finished) return;
  finished = true;
  try { child.kill(); } catch { /* ignore */ }
  process.stdout.write(JSON.stringify(result) + '\n');
  setTimeout(() => process.exit(code), 25);
}

function send(method, params, id) {
  const message = { jsonrpc: '2.0', method, params };
  if (id !== undefined) message.id = id;
  child.stdin.write(JSON.stringify(message) + '\n');
}

function request(method, params) {
  const id = nextId++;
  const promise = new Promise((resolve, reject) => {
    pending.set(id, { resolve, reject });
  });
  send(method, params, id);
  return promise;
}

child.stdout.on('data', (chunk) => {
  buffer += chunk.toString();
  let index;
  while ((index = buffer.indexOf('\n')) >= 0) {
    const line = buffer.slice(0, index).trim();
    buffer = buffer.slice(index + 1);
    if (!line) continue;
    let message;
    try { message = JSON.parse(line); } catch { continue; }

    if (message.id !== undefined && pending.has(message.id)) {
      const { resolve, reject } = pending.get(message.id);
      pending.delete(message.id);
      if (message.error) reject(new Error(JSON.stringify(message.error)));
      else resolve(message.result);
    }
  }
});

child.stderr.on('data', (chunk) => {
  stderr += chunk.toString();
  if (stderr.length > 8000) stderr = stderr.slice(-8000);
});

child.on('error', (error) => {
  finish({ ok: false, error: error.message, stderr: stderr.slice(-2000) }, 1);
});

child.on('exit', (code, signal) => {
  if (finished) return;
  finish({
    ok: false,
    error: `process exited before tools/list (code=${code}, signal=${signal})`,
    stderr: stderr.slice(-2000),
  }, 1);
});

const timer = setTimeout(() => {
  finish({ ok: false, error: `timeout after ${timeoutMs}ms`, stderr: stderr.slice(-2000) }, 1);
}, Math.max(1000, timeoutMs));
timer.unref();

(async () => {
  try {
    const init = await request('initialize', {
      protocolVersion: '2025-06-18',
      capabilities: {},
      clientInfo: { name: 'aegis-vmware-probe', version: '1.0.0' },
    });

    send('notifications/initialized', {});

    const list = await request('tools/list', {});
    const tools = Array.isArray(list?.tools) ? list.tools : [];
    finish({
      ok: true,
      count: tools.length,
      tools: tools.map((tool) => tool.name).filter(Boolean),
      server: init?.serverInfo || null,
    }, 0);
  } catch (error) {
    finish({ ok: false, error: error.message, stderr: stderr.slice(-2000) }, 1);
  }
})();
