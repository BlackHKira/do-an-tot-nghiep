/**
 * Cloudflare Worker: Gửi email đặt lại mật khẩu DHHShop (trỏ thẳng về /auth/action)
 *
 * Copy toàn bộ file này dán vào Cloudflare Dashboard -> Workers & Pages -> Create Worker.
 * Sau đó vào Settings -> Variables and Secrets của Worker và thêm:
 *   1. FIREBASE_SERVICE_ACCOUNT (Secret): dán toàn bộ JSON Service Account của project hddshop-bea07
 *   2. Một trong hai nhà cung cấp email miễn phí:
 *      - Brevo (Khuyên dùng - gửi được tới mọi Gmail miễn phí 300 mail/ngày):
 *          BREVO_API_KEY   (Secret): xkeysib-...
 *          MAIL_FROM_EMAIL (Text)  : email đã xác thực trong Brevo (vd: hoangdang021204@gmail.com)
 *          MAIL_FROM_NAME  (Text)  : DHHShop
 *      - Hoặc Resend:
 *          RESEND_API_KEY  (Secret): re_...
 *          MAIL_FROM       (Text)  : DHHShop <noreply@yourdomain.com>
 *   3. APP_BASE_URL (Text, tuỳ chọn): https://hddshop-bea07.web.app
 */

const DEFAULT_BASE_URL = 'https://hddshop-bea07.web.app';
const TOKEN_URL = 'https://oauth2.googleapis.com/token';
const IDENTITY_TOOLKIT_SCOPE = 'https://www.googleapis.com/auth/identitytoolkit';

const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type, Authorization',
  'Access-Control-Max-Age': '86400',
};

const RATE_LIMIT_WINDOW_SEC = 600; // 10 phút
const RATE_LIMIT_MAX_PER_EMAIL = 3;
const RATE_LIMIT_MAX_PER_IP = 10;

async function checkRateLimit(bucketKey, limit, windowSec = RATE_LIMIT_WINDOW_SEC) {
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
    // Không chặn người dùng thật nếu Cache API tạm lỗi
    return { allowed: true, retryAfter: 0 };
  }
}

function jsonResponse(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      'Content-Type': 'application/json; charset=utf-8',
      ...CORS_HEADERS,
    },
  });
}

function isValidEmail(email) {
  return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);
}

function resolveAllowedOrigin(rawOrigin, fallbackUrl) {
  const fallback = (fallbackUrl || DEFAULT_BASE_URL).replace(/\/+$/, '');
  if (!rawOrigin || typeof rawOrigin !== 'string') return fallback;

  try {
    const parsed = new URL(rawOrigin);
    const origin = parsed.origin;
    const host = parsed.hostname.toLowerCase();
    const isHttps = parsed.protocol === 'https:';
    const isHttpLocal =
      parsed.protocol === 'http:' &&
      (host === 'localhost' || host === '127.0.0.1');

    if (
      isHttpLocal ||
      (isHttps &&
        (host === 'hddshop-bea07.web.app' ||
          host === 'hddshop-bea07.firebaseapp.com' ||
          /^hddshop-bea07--staging-[a-z0-9-]+\.web\.app$/.test(host)))
    ) {
      return origin;
    }
  } catch (_) {
    // URL không hợp lệ -> fallback về production URL
  }
  return fallback;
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

// Cache OAuth2 access token trong bộ nhớ isolate của Worker để tránh gọi lại
// oauth2.googleapis.com/token ở mọi request (giảm ~200-400ms độ trễ).
let cachedOAuthToken = {
  clientEmail: '',
  token: '',
  expiresAt: 0,
};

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
      scope: IDENTITY_TOOLKIT_SCOPE,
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

async function generateResetOobCode(serviceAccount, email) {
  const accessToken = await getGoogleAccessToken(serviceAccount);
  const projectId = serviceAccount.project_id;
  const endpoint = `https://identitytoolkit.googleapis.com/v1/projects/${projectId}/accounts:sendOobCode`;

  const resp = await fetch(endpoint, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${accessToken}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      requestType: 'PASSWORD_RESET',
      email,
      returnOobLink: true,
    }),
  });

  const data = await resp.json();
  if (!resp.ok) {
    const errMsg = data?.error?.message || 'SEND_OOB_CODE_FAILED';
    if (errMsg.includes('EMAIL_NOT_FOUND')) {
      return { emailNotFound: true, oobCode: null };
    }
    throw new Error(errMsg);
  }

  const oobLink = data.oobLink;
  if (!oobLink) {
    throw new Error('Firebase không trả về oobLink');
  }
  const oobCode = new URL(oobLink).searchParams.get('oobCode');
  if (!oobCode) {
    throw new Error('Không tách được oobCode từ oobLink');
  }
  return { emailNotFound: false, oobCode };
}

function escapeHtml(value) {
  return String(value)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}

function buildResetEmailHtml({ email, resetUrl }) {
  const safeEmail = escapeHtml(email);
  const safeUrl = escapeHtml(resetUrl);
  return `<!DOCTYPE html>
<html lang="vi">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>Đặt lại mật khẩu DHHShop</title>
</head>
<body style="margin:0;padding:0;background:#F4F6FB;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Arial,sans-serif;color:#111827;">
  <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="padding:28px 16px;">
    <tr>
      <td align="center">
        <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="max-width:560px;background:#FFFFFF;border-radius:16px;overflow:hidden;border:1px solid #E5E7EB;box-shadow:0 8px 24px rgba(11,31,75,0.08);">
          <tr>
            <td style="background:linear-gradient(135deg,#0B1F4B 0%,#1E3A8A 100%);padding:24px 28px;color:#FFFFFF;">
              <div style="font-size:20px;font-weight:800;letter-spacing:-0.3px;">DHHShop</div>
              <div style="font-size:11px;font-weight:700;letter-spacing:1px;opacity:0.85;margin-top:2px;">SMART ELECTRONICS · KHÔI PHỤC TÀI KHOẢN</div>
            </td>
          </tr>
          <tr>
            <td style="padding:28px;">
              <h1 style="margin:0 0 12px;font-size:21px;font-weight:800;color:#0B1F4B;">Đặt lại mật khẩu của bạn</h1>
              <p style="margin:0 0 14px;font-size:14.5px;line-height:1.6;color:#374151;">
                Chúng tôi nhận được yêu cầu đặt lại mật khẩu cho tài khoản <strong>${safeEmail}</strong> trên hệ thống DHHShop.
              </p>
              <p style="margin:0 0 22px;font-size:14.5px;line-height:1.6;color:#374151;">
                Nhấn nút bên dưới để mở trang đặt mật khẩu mới. Liên kết chỉ dùng được <strong>1 lần</strong> và hết hạn sau <strong>60 phút</strong>.
              </p>
              <div style="text-align:center;margin:26px 0;">
                <a href="${safeUrl}" style="display:inline-block;background:#0B1F4B;color:#FFFFFF;text-decoration:none;font-size:15px;font-weight:700;padding:13px 28px;border-radius:10px;">
                  Đặt lại mật khẩu ngay
                </a>
              </div>
              <p style="margin:18px 0 8px;font-size:12.5px;color:#6B7280;">
                Nếu nút không hoạt động, hãy sao chép và dán đường dẫn sau vào trình duyệt:
              </p>
              <p style="margin:0 0 18px;font-size:12px;line-height:1.5;word-break:break-all;background:#F9FAFB;border:1px solid #E5E7EB;border-radius:8px;padding:10px;color:#1D4ED8;">
                <a href="${safeUrl}" style="color:#1D4ED8;text-decoration:none;">${safeUrl}</a>
              </p>
              <p style="margin:0;font-size:12.5px;line-height:1.5;color:#6B7280;">
                Nếu bạn không yêu cầu đặt lại mật khẩu, hãy bỏ qua email này — tài khoản của bạn vẫn an toàn.
              </p>
            </td>
          </tr>
          <tr>
            <td style="background:#F9FAFB;padding:16px 28px;border-top:1px solid #E5E7EB;font-size:12px;color:#6B7280;text-align:center;">
              DHHShop Smart Electronics · Hỗ trợ 24/7: 0918433866
            </td>
          </tr>
        </table>
      </td>
    </tr>
  </table>
</body>
</html>`;
}

async function sendViaBrevo(env, { toEmail, subject, html }) {
  const fromEmail = env.MAIL_FROM_EMAIL;
  if (!fromEmail) {
    throw new Error('Thiếu MAIL_FROM_EMAIL khi dùng Brevo');
  }
  const resp = await fetch('https://api.brevo.com/v3/smtp/email', {
    method: 'POST',
    headers: {
      'api-key': env.BREVO_API_KEY,
      'Content-Type': 'application/json',
      Accept: 'application/json',
    },
    body: JSON.stringify({
      sender: {
        name: env.MAIL_FROM_NAME || 'DHHShop',
        email: fromEmail,
      },
      to: [{ email: toEmail }],
      subject,
      htmlContent: html,
    }),
  });
  if (!resp.ok) {
    const errText = await resp.text();
    throw new Error(`Brevo lỗi (${resp.status}): ${errText}`);
  }
}

async function sendViaResend(env, { toEmail, subject, html }) {
  const resp = await fetch('https://api.resend.com/emails', {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${env.RESEND_API_KEY}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      from: env.MAIL_FROM || 'DHHShop <onboarding@resend.dev>',
      to: [toEmail],
      subject,
      html,
    }),
  });
  if (!resp.ok) {
    const errText = await resp.text();
    throw new Error(`Resend lỗi (${resp.status}): ${errText}`);
  }
}

export default {
  async fetch(request, env) {
    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: CORS_HEADERS });
    }

    const url = new URL(request.url);
    const provider = env.BREVO_API_KEY
      ? 'brevo'
      : env.RESEND_API_KEY
        ? 'resend'
        : 'none';

    if (request.method === 'GET' && url.pathname === '/') {
      return jsonResponse({
        ok: true,
        service: 'dhhshop-auth-reset-worker',
        emailProvider: provider,
        hasFirebaseServiceAccount: Boolean(env.FIREBASE_SERVICE_ACCOUNT),
      });
    }

    if (request.method !== 'POST' || url.pathname !== '/reset-password') {
      return jsonResponse({ ok: false, error: 'Not found' }, 404);
    }

    if (provider === 'none') {
      return jsonResponse(
        {
          ok: false,
          code: 'config-error',
          error: 'Email provider chưa được cấu hình trên Worker.',
        },
        500,
      );
    }

    if (!env.FIREBASE_SERVICE_ACCOUNT) {
      return jsonResponse(
        {
          ok: false,
          code: 'config-error',
          error: 'Thiếu FIREBASE_SERVICE_ACCOUNT trên Worker.',
        },
        500,
      );
    }

    let body;
    try {
      body = await request.json();
    } catch (_) {
      return jsonResponse(
        { ok: false, code: 'invalid-payload', error: 'JSON không hợp lệ.' },
        400,
      );
    }

    const email = typeof body?.email === 'string' ? body.email.trim() : '';
    if (!email || !isValidEmail(email)) {
      return jsonResponse(
        { ok: false, code: 'invalid-email', error: 'Địa chỉ email không hợp lệ.' },
        400,
      );
    }

    const clientIp =
      request.headers.get('CF-Connecting-IP') ||
      request.headers.get('X-Forwarded-For') ||
      'unknown';
    const ipLimit = await checkRateLimit(`ip:${clientIp}`, RATE_LIMIT_MAX_PER_IP);
    const emailLimit = ipLimit.allowed
      ? await checkRateLimit(`email:${email.toLowerCase()}`, RATE_LIMIT_MAX_PER_EMAIL)
      : ipLimit;

    if (!emailLimit.allowed) {
      return new Response(
        JSON.stringify({
          ok: false,
          code: 'too-many-requests',
          error:
            'Bạn đã gửi quá nhiều yêu cầu đặt lại mật khẩu. Vui lòng thử lại sau ít phút.',
        }),
        {
          status: 429,
          headers: {
            'Content-Type': 'application/json; charset=utf-8',
            'Retry-After': String(emailLimit.retryAfter),
            ...CORS_HEADERS,
          },
        },
      );
    }

    let serviceAccount;
    try {
      serviceAccount = JSON.parse(env.FIREBASE_SERVICE_ACCOUNT);
    } catch (_) {
      return jsonResponse(
        {
          ok: false,
          code: 'config-error',
          error: 'FIREBASE_SERVICE_ACCOUNT không phải JSON hợp lệ.',
        },
        500,
      );
    }

    try {
      const { emailNotFound, oobCode } = await generateResetOobCode(
        serviceAccount,
        email,
      );

      // Không tiết lộ email có tồn tại trong hệ thống hay không
      if (emailNotFound || !oobCode) {
        return jsonResponse({ ok: true });
      }

      const baseOrigin = resolveAllowedOrigin(body?.origin, env.APP_BASE_URL);
      const resetUrl =
        `${baseOrigin}/#/reset-password?oobCode=${encodeURIComponent(oobCode)}`;
      const html = buildResetEmailHtml({ email, resetUrl });
      const subject = 'Đặt lại mật khẩu tài khoản DHHShop';

      if (provider === 'brevo') {
        await sendViaBrevo(env, { toEmail: email, subject, html });
      } else {
        await sendViaResend(env, { toEmail: email, subject, html });
      }

      return jsonResponse({ ok: true });
    } catch (err) {
      const msg = err?.message || 'Lỗi không xác định';
      if (msg.includes('TOO_MANY_ATTEMPTS_TRY_LATER')) {
        return jsonResponse(
          {
            ok: false,
            code: 'too-many-requests',
            error: 'Quá nhiều lần thử. Vui lòng thử lại sau.',
          },
          429,
        );
      }
      return jsonResponse(
        {
          ok: false,
          code: 'send-failed',
          error: 'Không gửi được email đặt lại mật khẩu. Vui lòng thử lại sau.',
          detail: msg,
        },
        500,
      );
    }
  },
};
