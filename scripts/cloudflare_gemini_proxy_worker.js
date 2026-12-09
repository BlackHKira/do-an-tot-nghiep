/**
 * Cloudflare Worker: Gemini API Proxy cho DHHShop (đọc key từ Firestore secrets/integrations)
 *
 * Copy toàn bộ file này dán vào Cloudflare Dashboard -> Workers & Pages -> Create Worker
 * (đặt tên: dhhshop-gemini-proxy).
 * Sau đó vào Settings -> Variables and Secrets của Worker và thêm:
 *   1. FIREBASE_SERVICE_ACCOUNT (Secret): dán toàn bộ JSON Service Account của project hddshop-bea07
 *   2. GEMINI_API_KEY (Secret, tuỳ chọn fallback): dùng khi secrets/integrations trên Firestore chưa có key
 */

const TOKEN_URL = 'https://oauth2.googleapis.com/token';
const WORKER_SCOPES = [
  'https://www.googleapis.com/auth/datastore',
  'https://www.googleapis.com/auth/identitytoolkit',
].join(' ');

const KEY_CACHE_TTL_SEC = 300; // Cache key từ Firestore trong RAM Worker 5 phút
const CHAT_RATE_LIMIT_WINDOW_SEC = 60; // 1 phút
const CHAT_RATE_LIMIT_MAX_PER_IP = 30;
const ADMIN_RATE_LIMIT_WINDOW_SEC = 600; // 10 phút
const ADMIN_RATE_LIMIT_MAX_PER_IP = 20;

const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type, Authorization',
  'Access-Control-Max-Age': '86400',
};

let cachedOAuthToken = {
  clientEmail: '',
  token: '',
  expiresAt: 0,
};

let cachedGeminiKey = {
  key: '',
  source: 'none',
  expiresAt: 0,
};

let cachedQuotaState = {
  dateId: '',
  limit: 0,
  used: 0,
  expiresAt: 0,
};

function getVietnamDateId() {
  const vnNow = new Date(Date.now() + 7 * 60 * 60 * 1000);
  return vnNow.toISOString().slice(0, 10);
}

function jsonResponse(data, status = 200, extraHeaders = {}) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      'Content-Type': 'application/json; charset=utf-8',
      ...CORS_HEADERS,
      ...extraHeaders,
    },
  });
}

async function checkRateLimit(bucketKey, limit, windowSec) {
  if (typeof caches === 'undefined' || !caches.default) {
    return { allowed: true, retryAfter: 0 };
  }
  try {
    const cache = caches.default;
    const cacheReq = new Request(
      `https://rate-limit.dhhshop.local/${encodeURIComponent(bucketKey)}`,
    );
    const nowSec = Math.floor(Date.now() / 1000);
    let count = 0;
    let resetAt = nowSec + windowSec;

    const existing = await cache.match(cacheReq);
    if (existing) {
      const parsed = await existing.json();
      if (parsed && typeof parsed.resetAt === 'number' && parsed.resetAt > nowSec) {
        count = Number(parsed.count) || 0;
        resetAt = parsed.resetAt;
      }
    }

    if (count >= limit) {
      return { allowed: false, retryAfter: Math.max(1, resetAt - nowSec) };
    }

    const ttl = Math.max(1, resetAt - nowSec);
    await cache.put(
      cacheReq,
      new Response(JSON.stringify({ count: count + 1, resetAt }), {
        headers: {
          'Content-Type': 'application/json',
          'Cache-Control': `max-age=${ttl}`,
        },
      }),
    );
    return { allowed: true, retryAfter: 0 };
  } catch (_) {
    return { allowed: true, retryAfter: 0 };
  }
}

function base64UrlEncode(input) {
  const bytes =
    typeof input === 'string' ? new TextEncoder().encode(input) : input;
  let binary = '';
  for (let i = 0; i < bytes.length; i++) {
    binary += String.fromCharCode(bytes[i]);
  }
  return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

function pemToArrayBuffer(pem) {
  const cleaned = pem
    .replace(/-----BEGIN PRIVATE KEY-----/g, '')
    .replace(/-----END PRIVATE KEY-----/g, '')
    .replace(/\s+/g, '');
  const binary = atob(cleaned);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }
  return bytes.buffer;
}

function parseServiceAccount(env) {
  if (!env.FIREBASE_SERVICE_ACCOUNT) return null;
  try {
    return typeof env.FIREBASE_SERVICE_ACCOUNT === 'string'
      ? JSON.parse(env.FIREBASE_SERVICE_ACCOUNT)
      : env.FIREBASE_SERVICE_ACCOUNT;
  } catch (_) {
    return null;
  }
}

async function getGoogleAccessToken(serviceAccount) {
  const now = Math.floor(Date.now() / 1000);
  if (
    cachedOAuthToken.token &&
    cachedOAuthToken.clientEmail === serviceAccount.client_email &&
    now < cachedOAuthToken.expiresAt - 60
  ) {
    return cachedOAuthToken.token;
  }

  const header = base64UrlEncode(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
  const claim = base64UrlEncode(
    JSON.stringify({
      iss: serviceAccount.client_email,
      scope: WORKER_SCOPES,
      aud: TOKEN_URL,
      iat: now,
      exp: now + 3600,
    }),
  );
  const unsignedJwt = `${header}.${claim}`;

  const cryptoKey = await crypto.subtle.importKey(
    'pkcs8',
    pemToArrayBuffer(serviceAccount.private_key),
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const signature = await crypto.subtle.sign(
    'RSASSA-PKCS1-v1_5',
    cryptoKey,
    new TextEncoder().encode(unsignedJwt),
  );
  const signedJwt = `${unsignedJwt}.${base64UrlEncode(new Uint8Array(signature))}`;

  const tokenResp = await fetch(TOKEN_URL, {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: signedJwt,
    }),
  });
  const tokenJson = await tokenResp.json();
  if (!tokenResp.ok || !tokenJson.access_token) {
    throw new Error(
      tokenJson.error_description ||
        tokenJson.error ||
        'Không lấy được Google OAuth2 access token',
    );
  }
  cachedOAuthToken = {
    clientEmail: serviceAccount.client_email || '',
    token: tokenJson.access_token,
    expiresAt: now + (Number(tokenJson.expires_in) || 3600),
  };
  return tokenJson.access_token;
}

async function fetchFirestoreDocument(serviceAccount, docPath) {
  const accessToken = await getGoogleAccessToken(serviceAccount);
  const projectId = serviceAccount.project_id;
  const endpoint = `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/${docPath}`;
  const resp = await fetch(endpoint, {
    method: 'GET',
    headers: {
      Authorization: `Bearer ${accessToken}`,
    },
  });
  if (resp.status === 404) return null;
  if (!resp.ok) {
    const text = await resp.text();
    throw new Error(`Firestore REST ${resp.status}: ${text}`);
  }
  return resp.json();
}

async function getGeminiApiKey(env, { forceRefresh = false } = {}) {
  const now = Math.floor(Date.now() / 1000);
  if (!forceRefresh && cachedGeminiKey.key && now < cachedGeminiKey.expiresAt) {
    return { key: cachedGeminiKey.key, source: cachedGeminiKey.source, cached: true };
  }

  let resolvedKey = '';
  let source = 'none';

  const serviceAccount = parseServiceAccount(env);
  if (serviceAccount && serviceAccount.project_id && serviceAccount.private_key) {
    try {
      const doc = await fetchFirestoreDocument(serviceAccount, 'secrets/integrations');
      const firestoreKey = doc?.fields?.gemini_api_key?.stringValue?.trim() || '';
      if (firestoreKey) {
        resolvedKey = firestoreKey;
        source = 'firestore';
      }
    } catch (_) {
      // Nếu Firestore tạm lỗi thì thử fallback về env.GEMINI_API_KEY
    }
  }

  if (!resolvedKey && typeof env.GEMINI_API_KEY === 'string' && env.GEMINI_API_KEY.trim()) {
    resolvedKey = env.GEMINI_API_KEY.trim();
    source = 'env';
  }

  if (resolvedKey) {
    cachedGeminiKey = {
      key: resolvedKey,
      source,
      expiresAt: now + KEY_CACHE_TTL_SEC,
    };
  } else {
    cachedGeminiKey = { key: '', source: 'none', expiresAt: 0 };
  }

  return { key: resolvedKey, source, cached: false };
}

function invalidateGeminiKeyCache() {
  cachedGeminiKey = { key: '', source: 'none', expiresAt: 0 };
}

async function verifyAdminIdToken(serviceAccount, idToken) {
  if (!serviceAccount || !idToken) return false;
  const accessToken = await getGoogleAccessToken(serviceAccount);
  const projectId = serviceAccount.project_id;
  const lookupUrl = `https://identitytoolkit.googleapis.com/v1/projects/${projectId}/accounts:lookup`;

  const lookupResp = await fetch(lookupUrl, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${accessToken}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ idToken }),
  });
  if (!lookupResp.ok) return false;
  const lookupJson = await lookupResp.json();
  const user = lookupJson?.users?.[0];
  const uid = user?.localId;
  if (!uid) return false;

  if (user.customAttributes) {
    try {
      const claims = JSON.parse(user.customAttributes);
      if (claims?.admin === true || claims?.role === 'admin') return true;
    } catch (_) {}
  }

  const userDoc = await fetchFirestoreDocument(serviceAccount, `users/${uid}`);
  const role = userDoc?.fields?.role?.stringValue?.trim()?.toLowerCase() || '';
  return role === 'admin';
}

function sanitizeModelName(rawModel) {
  const cleaned = String(rawModel || '')
    .replace(/^models\//, '')
    .trim();
  if (/^[a-zA-Z0-9._-]+$/.test(cleaned) && cleaned.length <= 64) {
    return cleaned;
  }
  return 'gemini-3.8-flash';
}

function clampNumber(value, min, max, fallback) {
  const n = Number(value);
  if (!Number.isFinite(n)) return fallback;
  return Math.min(max, Math.max(min, n));
}

async function fetchFirestoreIntField(doc, fieldName) {
  const val = doc?.fields?.[fieldName]?.integerValue ?? doc?.fields?.[fieldName]?.doubleValue;
  const parsed = Number(val);
  return Number.isFinite(parsed) && parsed > 0 ? Math.floor(parsed) : 0;
}

async function checkDailyTokenQuota(env) {
  const serviceAccount = parseServiceAccount(env);
  if (!serviceAccount?.project_id || !serviceAccount?.private_key) {
    return { allowed: true, limit: 0, used: 0 };
  }
  const dateId = getVietnamDateId();
  const nowSec = Math.floor(Date.now() / 1000);
  if (cachedQuotaState.dateId === dateId && nowSec < cachedQuotaState.expiresAt) {
    if (cachedQuotaState.limit > 0 && cachedQuotaState.used >= cachedQuotaState.limit) {
      return { allowed: false, limit: cachedQuotaState.limit, used: cachedQuotaState.used };
    }
    return { allowed: true, limit: cachedQuotaState.limit, used: cachedQuotaState.used };
  }

  try {
    const [settingsDoc, usageDoc] = await Promise.all([
      fetchFirestoreDocument(serviceAccount, 'settings/chatbot'),
      fetchFirestoreDocument(serviceAccount, `chat_usage/${dateId}`),
    ]);
    const limit = await fetchFirestoreIntField(settingsDoc, 'daily_token_limit');
    const used = await fetchFirestoreIntField(usageDoc, 'total_tokens');
    cachedQuotaState = { dateId, limit, used, expiresAt: nowSec + 30 };
    if (limit > 0 && used >= limit) {
      return { allowed: false, limit, used };
    }
    return { allowed: true, limit, used };
  } catch (_) {
    return { allowed: true, limit: 0, used: 0 };
  }
}

async function recordTokenUsage(env, usageMetadata) {
  if (!usageMetadata) return;
  const promptTokens = Math.max(0, Math.floor(Number(usageMetadata.promptTokenCount) || 0));
  const candidatesTokens = Math.max(
    0,
    Math.floor(Number(usageMetadata.candidatesTokenCount) || 0),
  );
  const totalTokens = Math.max(
    promptTokens + candidatesTokens,
    Math.floor(Number(usageMetadata.totalTokenCount) || 0),
  );
  if (totalTokens <= 0) return;

  const serviceAccount = parseServiceAccount(env);
  if (!serviceAccount?.project_id || !serviceAccount?.private_key) return;

  const dateId = getVietnamDateId();
  if (cachedQuotaState.dateId === dateId) {
    cachedQuotaState.used += totalTokens;
  }

  try {
    const accessToken = await getGoogleAccessToken(serviceAccount);
    const projectId = serviceAccount.project_id;
    const docName = `projects/${projectId}/databases/(default)/documents/chat_usage/${dateId}`;
    const commitUrl = `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents:commit`;
    await fetch(commitUrl, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${accessToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        writes: [
          {
            update: {
              name: docName,
              fields: {
                date: { stringValue: dateId },
              },
            },
            updateMask: { fieldPaths: ['date'] },
          },
          {
            transform: {
              document: docName,
              fieldTransforms: [
                { fieldPath: 'prompt_tokens', increment: { integerValue: String(promptTokens) } },
                {
                  fieldPath: 'candidates_tokens',
                  increment: { integerValue: String(candidatesTokens) },
                },
                { fieldPath: 'total_tokens', increment: { integerValue: String(totalTokens) } },
                { fieldPath: 'request_count', increment: { integerValue: '1' } },
                { fieldPath: 'updated_at', setToServerValue: 'REQUEST_TIME' },
              ],
            },
          },
        ],
      }),
    });
  } catch (_) {
    // Không làm gián đoạn câu trả lời cho khách nếu ghi log token tạm lỗi
  }
}

export default {
  async fetch(request, env, ctx) {
    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: CORS_HEADERS });
    }

    const url = new URL(request.url);
    const clientIp =
      request.headers.get('CF-Connecting-IP') ||
      request.headers.get('X-Forwarded-For')?.split(',')[0]?.trim() ||
      'unknown';

    if (request.method === 'GET' && url.pathname === '/health') {
      const info = await getGeminiApiKey(env);
      return jsonResponse({
        ok: true,
        service: 'dhhshop-gemini-proxy',
        hasKey: Boolean(info.key),
        keySource: info.source,
        cached: info.cached,
      });
    }

    if (request.method === 'POST' && url.pathname === '/admin/refresh-key') {
      const rate = await checkRateLimit(
        `gemini-admin-refresh:${clientIp}`,
        ADMIN_RATE_LIMIT_MAX_PER_IP,
        ADMIN_RATE_LIMIT_WINDOW_SEC,
      );
      if (!rate.allowed) {
        return jsonResponse(
          { error: { message: 'Quá nhiều yêu cầu làm mới key, vui lòng thử lại sau.' } },
          429,
          { 'Retry-After': String(rate.retryAfter) },
        );
      }

      const authHeader = request.headers.get('Authorization') || '';
      const idToken = authHeader.startsWith('Bearer ') ? authHeader.slice(7).trim() : '';
      const serviceAccount = parseServiceAccount(env);
      if (!idToken || !serviceAccount) {
        return jsonResponse({ error: { message: 'Thiếu xác thực Admin' } }, 401);
      }

      try {
        const isAdmin = await verifyAdminIdToken(serviceAccount, idToken);
        if (!isAdmin) {
          return jsonResponse({ error: { message: 'Không có quyền Admin' } }, 403);
        }
        invalidateGeminiKeyCache();
        const refreshed = await getGeminiApiKey(env, { forceRefresh: true });
        return jsonResponse({
          ok: true,
          refreshed: true,
          hasKey: Boolean(refreshed.key),
          keySource: refreshed.source,
        });
      } catch (err) {
        return jsonResponse(
          { error: { message: err?.message || 'Lỗi xác thực Admin' } },
          500,
        );
      }
    }

    if (request.method !== 'POST' || (url.pathname !== '/' && url.pathname !== '/v1/chat')) {
      return jsonResponse({ error: { message: 'Method or path not allowed' } }, 405);
    }

    const rate = await checkRateLimit(
      `gemini-chat-ip:${clientIp}`,
      CHAT_RATE_LIMIT_MAX_PER_IP,
      CHAT_RATE_LIMIT_WINDOW_SEC,
    );
    if (!rate.allowed) {
      return jsonResponse(
        {
          error: {
            message: 'Bạn thao tác hơi nhanh, vui lòng chờ vài giây rồi thử lại nhé.',
          },
        },
        429,
        { 'Retry-After': String(rate.retryAfter) },
      );
    }

    let body;
    try {
      body = await request.json();
    } catch (_) {
      return jsonResponse({ error: { message: 'Invalid JSON body' } }, 400);
    }

    if (!Array.isArray(body?.contents) || body.contents.length === 0) {
      return jsonResponse({ error: { message: 'contents must be a non-empty array' } }, 400);
    }
    if (body.contents.length > 30) {
      return jsonResponse({ error: { message: 'contents exceeds maximum 30 turns' } }, 400);
    }

    const model = sanitizeModelName(body.model);
    const generationConfig = {
      temperature: clampNumber(body?.generationConfig?.temperature, 0.0, 1.0, 0.7),
      maxOutputTokens: Math.round(
        clampNumber(body?.generationConfig?.maxOutputTokens, 128, 8192, 2048),
      ),
    };

    const payload = {
      ...(body.systemInstruction ? { systemInstruction: body.systemInstruction } : {}),
      contents: body.contents,
      generationConfig,
    };

    try {
      const quota = await checkDailyTokenQuota(env);
      if (!quota.allowed) {
        return jsonResponse(
          {
            error: {
              code: 'DAILY_TOKEN_LIMIT_REACHED',
              message: `Hạn mức ${quota.limit} token/ngày của Trợ lý AI đã đạt giới hạn.`,
            },
          },
          429,
        );
      }

      const keyInfo = await getGeminiApiKey(env);
      if (!keyInfo.key) {
        return jsonResponse(
          { error: { message: 'GEMINI_API_KEY_NOT_CONFIGURED' } },
          503,
        );
      }

      const upstreamUrl = `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${encodeURIComponent(keyInfo.key)}`;
      const upstreamResp = await fetch(upstreamUrl, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload),
      });

      const respText = await upstreamResp.text();
      if (upstreamResp.ok) {
        try {
          const parsed = JSON.parse(respText);
          if (parsed?.usageMetadata) {
            const trackPromise = recordTokenUsage(env, parsed.usageMetadata);
            if (ctx && typeof ctx.waitUntil === 'function') {
              ctx.waitUntil(trackPromise);
            } else {
              await trackPromise;
            }
          }
        } catch (_) {}
      } else if (
        (upstreamResp.status === 400 || upstreamResp.status === 403) &&
        respText.includes('API_KEY_INVALID')
      ) {
        invalidateGeminiKeyCache();
      }

      return new Response(respText, {
        status: upstreamResp.status,
        headers: {
          'Content-Type':
            upstreamResp.headers.get('Content-Type') || 'application/json; charset=utf-8',
          ...CORS_HEADERS,
        },
      });
    } catch (err) {
      return jsonResponse(
        { error: { message: err?.message || 'Lỗi kết nối Gemini Proxy' } },
        502,
      );
    }
  },
};
