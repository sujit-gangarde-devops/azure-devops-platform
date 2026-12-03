const express = require('express');
const client = require('prom-client');

const app = express();
client.collectDefaultMetrics();

const httpRequests = new client.Counter({
  name: 'http_requests_total',
  help: 'Total number of HTTP requests',
  labelNames: ['method', 'route', 'status'],
});

app.use((req, res, next) => {
  res.on('finish', () => {
    const route = req.route ? req.route.path : 'unknown';
    httpRequests.inc({ method: req.method, route, status: res.statusCode });
  });
  next();
});

app.get('/', (req, res) => {
  res.json({ message: 'Hello from Jenkins CI/CD on Azure AKS', version: process.env.APP_VERSION || 'dev' });
});

app.get('/health', (req, res) => res.json({ status: 'ok' }));

app.get('/metrics', async (req, res) => {
  res.set('Content-Type', client.register.contentType);
  res.end(await client.register.metrics());
});

module.exports = app;

if (require.main === module) {
  const port = process.env.PORT || 3000;
  app.listen(port, () => console.log(`devops-app listening on port ${port}`));
}
