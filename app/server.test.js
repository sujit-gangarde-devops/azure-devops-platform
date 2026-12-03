const test = require('node:test');
const assert = require('node:assert');
const app = require('./server');

async function get(path) {
  const server = app.listen(0);
  const { port } = server.address();
  try {
    return await fetch(`http://127.0.0.1:${port}${path}`);
  } finally {
    server.close();
  }
}

test('GET /health returns ok', async () => {
  const res = await get('/health');
  assert.strictEqual(res.status, 200);
  assert.deepStrictEqual(await res.json(), { status: 'ok' });
});

test('GET /metrics exposes Prometheus metrics', async () => {
  const res = await get('/metrics');
  assert.strictEqual(res.status, 200);
  assert.match(await res.text(), /process_cpu_user_seconds_total/);
});
