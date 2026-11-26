// scripts/sepay_proxy.mjs
// Proxy CORS nhẹ (không cần cài package ngoài) giúp Flutter Web gọi SePAY API v2
// mà không bị trình duyệt chặn CORS, đồng thời hỗ trợ:
// 1. Giữ SEPAY_API_KEY hoàn toàn ở phía máy chủ (process.env.SEPAY_API_KEY)
// 2. Chế độ E2E Mock Mode (SEPAY_MOCK_MODE=unpaid|underpaid|exact|overpaid hoặc ?mock=...)
// Chạy: node scripts/sepay_proxy.mjs

import http from 'node:http';
import https from 'node:https';
import { URL } from 'node:url';

const PORT = Number(process.env.PORT || 8787);
const SEPAY_BASE = 'https://userapi.sepay.vn/v2/transactions';
const MOCK_MODES = new Set(['unpaid', 'underpaid', 'exact', 'overpaid']);

function setCorsHeaders(res) {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Authorization, Content-Type');
  res.setHeader('Access-Control-Max-Age', '86400');
}

function buildMockResponse(mode, orderCode, expected) {
  const safeExpected = Number.isFinite(expected) && expected > 0 ? Math.round(expected) : 100000;
  const nowIso = new Date().toISOString().replace('T', ' ').slice(0, 19);
  let transactions = [];
  if (mode === 'underpaid') {
    transactions = [
      {
        id: 900001,
        bank_brand_name: 'MBBank',
        account_number: process.env.SEPAY_MOCK_ACCOUNT || '',
        transaction_date: nowIso,
        amount_in: Math.max(1000, Math.round(safeExpected * 0.4)),
        transaction_content: `CK thanh toan ${orderCode}`,
        reference_number: `MOCK-UNDER-${Date.now()}`,
      },
    ];
  } else if (mode === 'exact') {
    transactions = [
      {
        id: 900002,
        bank_brand_name: 'MBBank',
        account_number: process.env.SEPAY_MOCK_ACCOUNT || '',
        transaction_date: nowIso,
        amount_in: safeExpected,
        transaction_content: `CK thanh toan ${orderCode}`,
        reference_number: `MOCK-EXACT-${Date.now()}`,
      },
    ];
  } else if (mode === 'overpaid') {
    transactions = [
      {
        id: 900003,
        bank_brand_name: 'MBBank',
        account_number: process.env.SEPAY_MOCK_ACCOUNT || '',
        transaction_date: nowIso,
        amount_in: safeExpected + 50000,
        transaction_content: `CK thanh toan ${orderCode}`,
        reference_number: `MOCK-OVER-${Date.now()}`,
      },
    ];
  }
  return { status: 200, mock_mode: mode, transactions };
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

  const mockMode = (reqUrl.searchParams.get('mock') || process.env.SEPAY_MOCK_MODE || '').trim().toLowerCase();
  if (MOCK_MODES.has(mockMode)) {
    const orderCode = (reqUrl.searchParams.get('orderCode') || 'DH-MOCK').trim();
    const expected = Number(reqUrl.searchParams.get('expected') || 100000);
    const payload = buildMockResponse(mockMode, orderCode, expected);
    console.log(`[${new Date().toISOString()}] MOCK(${mockMode}) ${orderCode} expected=${expected}`);
    res.writeHead(200, { 'Content-Type': 'application/json; charset=utf-8' });
    res.end(JSON.stringify(payload));
    return;
  }

  const serverKey = (process.env.SEPAY_API_KEY || '').trim();
  const authHeader = serverKey
    ? `Bearer ${serverKey}`
    : (req.headers['authorization'] || '');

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
