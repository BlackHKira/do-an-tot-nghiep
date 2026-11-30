// scripts/sepay_proxy.mjs
// Proxy CORS nhẹ (không cần cài package ngoài) giúp Flutter Web gọi SePAY API v2
// mà không bị trình duyệt chặn CORS, đồng thời hỗ trợ:
// 1. Giữ SEPAY_API_KEY hoàn toàn ở phía máy chủ (process.env.SEPAY_API_KEY)
// 2. Chế độ E2E Mock Mode (SEPAY_MOCK_MODE=unpaid|underpaid|exact|overpaid hoặc ?mock=...)
// Chạy: node scripts/sepay_proxy.mjs

import http from 'node:http';
import https from 'node:https';
import fs from 'node:fs';
import { URL } from 'node:url';

const PORT = Number(process.env.PORT || 8787);
const SEPAY_BASE = 'https://my.sepay.vn/userapi/transactions/list';
const MOCK_MODES = new Set(['unpaid', 'underpaid', 'exact', 'overpaid']);
const SA_CANDIDATES = [
  process.env.FIREBASE_SERVICE_ACCOUNT_PATH || '',
  process.env.GOOGLE_APPLICATION_CREDENTIALS || '',
].filter(Boolean);

function setCorsHeaders(res) {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Authorization, Content-Type');
  res.setHeader('Access-Control-Allow-Private-Network', 'true');
  res.setHeader('Access-Control-Max-Age', '86400');
}

function fetchJsonHttps(targetUrl, authHeader) {
  return new Promise((resolve, reject) => {
    const req = https.request(
      targetUrl,
      {
        method: 'GET',
        family: 4,
        headers: {
          Authorization: authHeader,
          'Content-Type': 'application/json',
        },
      },
      (res) => {
        const chunks = [];
        res.on('data', (c) => chunks.push(c));
        res.on('end', () => {
          try {
            const raw = Buffer.concat(chunks).toString('utf8');
            resolve({ status: res.statusCode || 502, data: JSON.parse(raw) });
          } catch (e) {
            reject(e);
          }
        });
      },
    );
    req.on('error', reject);
    req.end();
  });
}

async function startFirestoreFeedSync() {
  const saPath = SA_CANDIDATES.find((p) => fs.existsSync(p));
  if (!saPath) return;
  try {
    const admin = (await import('firebase-admin')).default;
    const sa = JSON.parse(fs.readFileSync(saPath, 'utf8'));
    if (!admin.apps.length) {
      admin.initializeApp({ credential: admin.credential.cert(sa) });
    }
    const db = admin.firestore();
    const maskSecret = (val) => {
      const s = String(val || '').trim();
      if (s.length <= 4) return s ? '****' : '';
      return `${'*'.repeat(s.length - 4)}${s.slice(-4)}`;
    };
    const extractOrderCode = (content) => {
      const m = String(content || '').toUpperCase().match(/\bDHH[A-Z0-9]{4,}\b/);
      return m ? m[0] : '';
    };
    let lastHash = '';
    const syncOnce = async () => {
      try {
        const secretsDoc = await db.doc('secrets/integrations').get();
        const key = (
          process.env.SEPAY_API_KEY ||
          (secretsDoc.data() || {}).sepay_api_key ||
          ''
        ).trim();
        if (!key) return;
        const { status, data } = await fetchJsonHttps(
          `${SEPAY_BASE}?limit=30`,
          `Bearer ${key}`,
        );
        if (status !== 200) return;
        const txList = (data.transactions || data.data || [])
          .filter((t) => Number(t.amount_in || 0) > 0)
          .map((t) => {
            const orderCode = extractOrderCode(t.transaction_content);
            if (!orderCode) return null;
            return {
              id: t.id,
              bank_brand_name: t.bank_brand_name || '',
              account_number: maskSecret(t.account_number),
              transaction_date: t.transaction_date || '',
              amount_in: t.amount_in || 0,
              transaction_content: orderCode,
              reference_number: maskSecret(t.reference_number),
            };
          })
          .filter(Boolean)
          .slice(0, 30);
        const hash = JSON.stringify(txList.map((t) => `${t.id}:${t.amount_in}`));
        if (hash !== lastHash) {
          lastHash = hash;
          await db.doc('settings/sepay_feed').set({
            transactions: txList,
            updated_at: admin.firestore.FieldValue.serverTimestamp(),
          });
          console.log(
            `[${new Date().toISOString()}] Synced ${txList.length} incoming SePay tx(s) -> settings/sepay_feed`,
          );
        }
      } catch (err) {
        console.error(`[${new Date().toISOString()}] Sync error:`, err.message);
      }
    };
    await syncOnce();
    setInterval(syncOnce, 5000);
  } catch (err) {
    console.warn('Firestore feed sync disabled:', err.message);
  }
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
  startFirestoreFeedSync();
});
