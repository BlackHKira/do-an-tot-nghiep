// scripts/sepay_proxy.mjs
// Proxy CORS nhẹ (không cần cài package ngoài) giúp Flutter Web gọi SePAY API v2
// mà không bị trình duyệt chặn CORS.
// Chạy: node scripts/sepay_proxy.mjs

import http from 'node:http';
import https from 'node:https';
import { URL } from 'node:url';

const PORT = Number(process.env.PORT || 8787);
const SEPAY_BASE = 'https://userapi.sepay.vn/v2/transactions';

function setCorsHeaders(res) {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Authorization, Content-Type');
  res.setHeader('Access-Control-Max-Age', '86400');
}

const server = http.createServer((req, res) => {
  setCorsHeaders(res);

  if (req.method === 'OPTIONS') {
    res.writeHead(204);
    res.end();
    return;
  }

  const reqUrl = new URL(req.url || '/', `http://127.0.0.1:${PORT}`);
  if (req.method !== 'GET' || !reqUrl.pathname.startsWith('/transactions')) {
    res.writeHead(404, { 'Content-Type': 'application/json; charset=utf-8' });
    res.end(JSON.stringify({ status: 'error', message: 'Use GET /transactions' }));
    return;
  }

  const authHeader =
    req.headers['authorization'] ||
    (process.env.SEPAY_API_KEY ? `Bearer ${process.env.SEPAY_API_KEY.trim()}` : '');

  if (!authHeader) {
    res.writeHead(401, { 'Content-Type': 'application/json; charset=utf-8' });
    res.end(JSON.stringify({ status: 'error', message: 'Missing Authorization header' }));
    return;
  }

  const limit = reqUrl.searchParams.get('limit') || '20';
  const targetUrl = `${SEPAY_BASE}?limit=${encodeURIComponent(limit)}`;

  const proxyReq = https.request(
    targetUrl,
    {
      method: 'GET',
      family: 4,
      headers: {
        Authorization: authHeader,
        'Content-Type': 'application/json',
      },
    },
    (proxyRes) => {
      const chunks = [];
      proxyRes.on('data', (chunk) => chunks.push(chunk));
      proxyRes.on('end', () => {
        const body = Buffer.concat(chunks);
        console.log(`[${new Date().toISOString()}] ${req.method} ${req.url} -> ${proxyRes.statusCode} (${body.length}B)`);
        res.writeHead(proxyRes.statusCode || 502, {
          'Content-Type': 'application/json; charset=utf-8',
        });
        res.end(body);
      });
    },
  );

  proxyReq.on('error', (err) => {
    console.error(`[${new Date().toISOString()}] ERROR:`, err.message);
    res.writeHead(502, { 'Content-Type': 'application/json; charset=utf-8' });
    res.end(JSON.stringify({ status: 'error', message: err.message }));
  });

  proxyReq.end();
});

server.listen(PORT, '0.0.0.0', () => {
  console.log(`SePAY CORS Proxy dang chay tai http://localhost:${PORT}/transactions`);
});
