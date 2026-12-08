// tests/firestore.rules.test.mjs
// Kiểm chứng Security Rules trên Firestore Local Emulator.
//
// Chạy: npm run test:rules:emulator
//
// MỘT environment duy nhất cho toàn bộ suite để tránh lỗi settings
// khi initializeTestEnvironment nhiều lần (Node 24).
//
// Đ (chú ý): `@firebase/rules-unit-testing`'s assertSucceeds/assertFails
// gặp conflict settings trên Node 24 -> ở đây dùng try/catch thủ công để
// đọc đúng code 'permission-denied' từ Firestore client.

import { before, beforeEach, after, describe, it } from 'node:test';
import { initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';

const __dirname = dirname(fileURLToPath(import.meta.url));
const rules = readFileSync(join(__dirname, '../firestore.rules'), 'utf-8');

const PROJECT_ID = 'hddshop-rules-test';

const CUSTOMER = { uid: 'customer-001', email: 'customer@test.dev' };
const SELLER = { uid: 'seller-001', email: 'seller@test.dev' };
const ADMIN = { uid: 'admin-001', email: 'admin@test.dev' };

const CATEGORY = { name: 'PC Gaming', sort_order: 1 };
const PRODUCT = {
  name: 'PC Gaming Test',
  sku: 'PC-TEST-001',
  price: 15000000,
  category_id: 'pc-gaming',
  is_available: true,
  description: 'Mô tả test',
};
const PRODUCT_WITH_STOCK = { ...PRODUCT, stock_on_hand: 10 };
const INVENTORY = { stock_on_hand: 10, stock_reserved: 2, stock_available: 8 };

const ORDER = {
  user_id: CUSTOMER.uid,
  status: 'pending',
  payment_method: 'cod',
  payment_status: 'unpaid',
  subtotal: 10000000,
  delivery_fee: 20000,
  total: 10020000,
  receiver_name: 'Nguyễn Văn A',
  phone: '0901234567',
  address_line: '123 Lê Lợi',
  district: 'Quận 7',
  city: 'TP. Hồ Chí Minh',
};

let env;

before(async () => {
  env = await initializeTestEnvironment({ projectId: PROJECT_ID, firestore: { rules } });
});

beforeEach(async () => {
  await env.clearFirestore();
  await seedRoles();
});

after(async () => {
  await env.cleanup();
});

async function seedRoles() {
  const host = process.env.FIRESTORE_EMULATOR_HOST;
  for (const [uid, role] of [
    [CUSTOMER.uid, 'customer'],
    [SELLER.uid, 'seller'],
    [ADMIN.uid, 'admin'],
  ]) {
    const url =
      'http://' + host +
      '/v1/projects/' + PROJECT_ID +
      '/databases/(default)/documents/users/' + uid +
      '?updateMask.fieldPaths=role&updateMask.fieldPaths=is_active&updateMask.fieldPaths=is_super_admin';
    const body = JSON.stringify({
      fields: {
        role: { stringValue: role },
        is_active: { booleanValue: true },
        ...(role === 'admin' ? { is_super_admin: { booleanValue: true } } : {}),
      },
    });
    const res = await fetch(url, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', 'Authorization': 'Bearer owner' },
      body,
    });
    if (!res.ok) throw new Error('seedRoles failed: ' + (await res.text()));
  }
}

function roleUid(key) {
  if (key === 'customer') return CUSTOMER.uid;
  if (key === 'seller') return SELLER.uid;
  if (key === 'admin') return ADMIN.uid;
  return null;
}

function C(key) {
  if (key === 'anon') return env.unauthenticatedContext();
  return env.authenticatedContext(roleUid(key));
}

async function expectSucceeds(promise) {
  try {
    await promise;
  } catch (e) {
    throw new Error('Expected request to succeed, but it failed: ' + (e.code || e.message));
  }
}

async function expectFails(promise) {
  try {
    await promise;
    throw new Error('Expected request to fail, but it succeeded');
  } catch (e) {
    const code = e.code || '';
    if (code !== 'permission-denied' && !code.endsWith('permission-denied')) throw e;
  }
}

// ─── users/{uid} ─────────────────────────────────────────────

describe('users/{uid}', () => {
  it('customer đọc được doc chính mình', async () => {
    await expectSucceeds(C('customer').firestore().doc('users/' + CUSTOMER.uid).get());
  });
  it('customer không đọc doc người khác', async () => {
    await expectFails(C('customer').firestore().doc('users/' + SELLER.uid).get());
  });
  it('guest không đọc users/{uid}', async () => {
    await expectFails(C('anon').firestore().doc('users/' + CUSTOMER.uid).get());
  });
  it('customer không đổi role', async () => {
    await expectFails(C('customer').firestore().doc('users/' + CUSTOMER.uid).update({ role: 'admin' }));
  });
  it('seller đọc doc chính mình', async () => {
    await expectSucceeds(C('seller').firestore().doc('users/' + SELLER.uid).get());
  });
  it('sub-admin không được khóa hoặc hạ quyền super-admin gốc', async () => {
    // Root Admin nâng customer-001 lên làm sub-admin (is_super_admin không có)
    await expectSucceeds(C('admin').firestore().doc('users/' + CUSTOMER.uid).update({ role: 'admin' }));
    // Sub-admin (CUSTOMER.uid nay có role='admin') thử khóa hoặc hạ quyền Root Admin -> phải bị chặn
    await expectFails(C('customer').firestore().doc('users/' + ADMIN.uid).update({ role: 'customer' }));
    await expectFails(C('customer').firestore().doc('users/' + ADMIN.uid).update({ is_active: false }));
    await expectFails(C('customer').firestore().doc('users/' + ADMIN.uid).delete());
    // Trong khi Root Admin vẫn có quyền thu hồi quyền của sub-admin về customer
    await expectSucceeds(C('admin').firestore().doc('users/' + CUSTOMER.uid).update({ role: 'customer' }));
  });
});

// ─── products ────────────────────────────────────────────────

describe('products', () => {
  it('guest không tạo được', async () => {
    await expectFails(C('anon').firestore().doc('products/x').set(PRODUCT));
  });
  it('customer không tạo được', async () => {
    await expectFails(C('customer').firestore().doc('products/x').set(PRODUCT));
  });
  it('seller tạo được sản phẩm hợp lệ', async () => {
    await expectSucceeds(C('seller').firestore().doc('products/x').set(PRODUCT));
  });
  it('products không chứa field tồn kho', async () => {
    await expectFails(C('seller').firestore().doc('products/xstock').set(PRODUCT_WITH_STOCK));
  });
  it('products phải đủ field', async () => {
    await expectFails(C('seller').firestore().doc('products/xmissing').set({ name: 'Thiếu' }));
  });
  it('ai cũng đọc được', async () => {
    await C('seller').firestore().doc('products/xread').set(PRODUCT);
    await expectSucceeds(C('anon').firestore().doc('products/xread').get());
  });
  it('seller và admin xoá được sản phẩm, customer/guest bị chặn', async () => {
    // Seller xoá được sản phẩm
    await C('seller').firestore().doc('products/xdel-seller').set(PRODUCT);
    await expectFails(C('anon').firestore().doc('products/xdel-seller').delete());
    await expectFails(C('customer').firestore().doc('products/xdel-seller').delete());
    await expectSucceeds(C('seller').firestore().doc('products/xdel-seller').delete());

    // Admin xoá được sản phẩm
    await C('seller').firestore().doc('products/xdel-admin').set(PRODUCT);
    await expectSucceeds(C('admin').firestore().doc('products/xdel-admin').delete());
  });
});

// ─── inventory ───────────────────────────────────────────────

describe('inventory', () => {
  it('customer không ghi được', async () => {
    await expectFails(C('customer').firestore().doc('inventory/x').set({ ...INVENTORY, updated_at: (await import('firebase/firestore')).serverTimestamp() }));
  });
  it('seller ghi được khi delta đúng', async () => {
    const { serverTimestamp } = await import('firebase/firestore');
    await expectSucceeds(C('seller').firestore().doc('inventory/x').set({ ...INVENTORY, updated_at: serverTimestamp() }));
  });
  it('seller bị chặn mismatch', async () => {
    const { serverTimestamp } = await import('firebase/firestore');
    await C('seller').firestore().doc('inventory/xbad').set({ ...INVENTORY, updated_at: serverTimestamp() });
    await expectFails(C('seller').firestore().doc('inventory/xbad').update({
      stock_on_hand: 12,
      stock_reserved: 2,
      stock_available: 8,
      updated_at: serverTimestamp(),
    }));
  });
  it('ai cũng đọc được', async () => {
    const { serverTimestamp } = await import('firebase/firestore');
    await C('seller').firestore().doc('inventory/xread').set({ ...INVENTORY, updated_at: serverTimestamp() });
    await expectSucceeds(C('anon').firestore().doc('inventory/xread').get());
  });
  it('seller và admin xoá được tồn kho, customer/guest bị chặn', async () => {
    const { serverTimestamp } = await import('firebase/firestore');
    await C('seller').firestore().doc('inventory/xdel-inv').set({ ...INVENTORY, updated_at: serverTimestamp() });
    await expectFails(C('anon').firestore().doc('inventory/xdel-inv').delete());
    await expectFails(C('customer').firestore().doc('inventory/xdel-inv').delete());
    await expectSucceeds(C('seller').firestore().doc('inventory/xdel-inv').delete());

    await C('seller').firestore().doc('inventory/xdel-inv2').set({ ...INVENTORY, updated_at: serverTimestamp() });
    await expectSucceeds(C('admin').firestore().doc('inventory/xdel-inv2').delete());
  });
});

// ─── categories ──────────────────────────────────────────────

describe('categories', () => {
  it('ai cũng đọc được', async () => {
    await C('seller').firestore().doc('categories/cat1').set(CATEGORY);
    await expectSucceeds(C('anon').firestore().doc('categories/cat1').get());
  });
  it('customer không ghi được', async () => {
    await expectFails(C('customer').firestore().doc('categories/cat2').set(CATEGORY));
  });
});

// ─── orders ──────────────────────────────────────────────────

describe('orders', () => {
  it('customer tạo pending+unpaid', async () => {
    const { serverTimestamp } = await import('firebase/firestore');
    await expectSucceeds(C('customer').firestore().doc('orders/o1').set({ ...ORDER, created_at: serverTimestamp() }));
  });
  it('customer status confirmed denied', async () => {
    const { serverTimestamp } = await import('firebase/firestore');
    await expectFails(C('customer').firestore().doc('orders/o2').set({ ...ORDER, status: 'confirmed', created_at: serverTimestamp() }));
  });
  it('customer không đổi status shipped', async () => {
    const { serverTimestamp } = await import('firebase/firestore');
    await C('customer').firestore().doc('orders/o3').set({ ...ORDER, created_at: serverTimestamp() });
    await expectFails(C('customer').firestore().doc('orders/o3').update({ status: 'shipped' }));
  });
  it('seller status pending→confirmed', async () => {
    const { serverTimestamp } = await import('firebase/firestore');
    await C('customer').firestore().doc('orders/o4').set({ ...ORDER, created_at: serverTimestamp() });
    await expectSucceeds(C('seller').firestore().doc('orders/o4').update({ status: 'confirmed' }));
  });
  it('seller không ghi đè created_at', async () => {
    const { serverTimestamp } = await import('firebase/firestore');
    await C('customer').firestore().doc('orders/o4b').set({ ...ORDER, created_at: serverTimestamp() });
    await expectFails(C('seller').firestore().doc('orders/o4b').update({ status: 'confirmed', created_at: serverTimestamp() }));
  });
  it('seller không status confirmed→pending', async () => {
    const { serverTimestamp } = await import('firebase/firestore');
    await C('customer').firestore().doc('orders/o5').set({ ...ORDER, created_at: serverTimestamp() });
    await C('seller').firestore().doc('orders/o5').update({ status: 'confirmed' });
    await expectFails(C('seller').firestore().doc('orders/o5').update({ status: 'pending' }));
  });
  it('customer ghi đơn + items + history + xoá giỏ trong một batch', async () => {
    const { serverTimestamp } = await import('firebase/firestore');
    const db = C('customer').firestore();
    await db.doc(`users/${CUSTOMER.uid}/carts/active/items/p1`).set({ quantity: 1, created_at: serverTimestamp() });
    const batch = db.batch();
    batch.set(db.doc('orders/o6'), { ...ORDER, created_at: serverTimestamp() });
    batch.set(db.doc('orders/o6/items/p1'), { product_name: 'PC', unit_price: 10000000, quantity: 1 });
    batch.set(db.doc('orders/o6/history/h1'), { from_status: '', to_status: 'pending', actor_id: CUSTOMER.uid, created_at: serverTimestamp() });
    batch.delete(db.doc(`users/${CUSTOMER.uid}/carts/active/items/p1`));
    await expectSucceeds(batch.commit());
  });
  it('seller không chèn item vào đơn của khách', async () => {
    const { serverTimestamp } = await import('firebase/firestore');
    await C('customer').firestore().doc('orders/o7').set({ ...ORDER, created_at: serverTimestamp() });
    await expectFails(C('seller').firestore().doc('orders/o7/items/p1').set({ product_name: 'PC', unit_price: 1, quantity: 1 }));
  });
  it('customer list được đơn của mình khi lọc user_id', async () => {
    const { serverTimestamp, collection, query, where, getDocs } = await import('firebase/firestore');
    const db = C('customer').firestore();
    await db.doc('orders/o8').set({ ...ORDER, created_at: serverTimestamp() });
    await expectSucceeds(getDocs(query(collection(db, 'orders'), where('user_id', '==', CUSTOMER.uid))));
  });
  it('customer không list toàn bộ orders', async () => {
    const { collection, getDocs } = await import('firebase/firestore');
    await expectFails(getDocs(collection(C('customer').firestore(), 'orders')));
  });
  it('customer huỷ đơn pending có lý do', async () => {
    const { serverTimestamp } = await import('firebase/firestore');
    const db = C('customer').firestore();
    await db.doc('orders/o9').set({ ...ORDER, created_at: serverTimestamp() });
    await expectSucceeds(db.doc('orders/o9').update({ status: 'canceled', cancel_reason: 'Đổi ý', canceled_by: CUSTOMER.uid }));
  });
  it('customer không huỷ đơn thiếu lý do', async () => {
    const { serverTimestamp } = await import('firebase/firestore');
    const db = C('customer').firestore();
    await db.doc('orders/o10').set({ ...ORDER, created_at: serverTimestamp() });
    await expectFails(db.doc('orders/o10').update({ status: 'canceled' }));
  });
});

// ─── audit_logs ──────────────────────────────────────────────

describe('audit_logs', () => {
  it('admin ghi được', async () => {
    const { serverTimestamp } = await import('firebase/firestore');
    await expectSucceeds(C('admin').firestore().doc('audit_logs/l1').set({
      user_id: ADMIN.uid,
      action: 'login',
      target_type: 'session',
      target_id: 'sess-1',
      created_at: serverTimestamp(),
    }));
  });
  it('customer không sửa được', async () => {
    const { serverTimestamp } = await import('firebase/firestore');
    await C('admin').firestore().doc('audit_logs/l2').set({
      user_id: ADMIN.uid,
      action: 'login',
      target_type: 'session',
      target_id: 'sess-1',
      created_at: serverTimestamp(),
    });
    await expectFails(C('customer').firestore().doc('audit_logs/l2').update({ action: 'hacked' }));
  });
  it('seller không xoá được', async () => {
    const { serverTimestamp } = await import('firebase/firestore');
    await C('admin').firestore().doc('audit_logs/l3').set({
      user_id: ADMIN.uid,
      action: 'login',
      target_type: 'session',
      target_id: 'sess-1',
      created_at: serverTimestamp(),
    });
    await expectFails(C('seller').firestore().doc('audit_logs/l3').delete());
  });
});

// ─── settings/store ──────────────────────────────────────────

describe('settings/store', () => {
  it('admin ghi được', async () => {
    await expectSucceeds(C('admin').firestore().doc('settings/store').set({ store_name: 'DHHShop' }));
  });
  it('customer không ghi được', async () => {
    await expectFails(C('customer').firestore().doc('settings/store').set({ store_name: 'Hacked' }));
  });
  it('seller không ghi được', async () => {
    await expectFails(C('seller').firestore().doc('settings/store').set({ store_name: 'Hacked' }));
  });
  it('ai cũng đọc được settings/store', async () => {
    await C('admin').firestore().doc('settings/store').set({ store_name: 'DHHShop' });
    await expectSucceeds(C('anon').firestore().doc('settings/store').get());
  });
  it('guest (anon) không đọc được settings/sepay_feed', async () => {
    await C('admin').firestore().doc('settings/sepay_feed').set({ transactions: [] });
    await expectFails(C('anon').firestore().doc('settings/sepay_feed').get());
  });
  it('user đã đăng nhập đọc được settings/sepay_feed', async () => {
    await C('admin').firestore().doc('settings/sepay_feed').set({ transactions: [] });
    await expectSucceeds(C('customer').firestore().doc('settings/sepay_feed').get());
  });
  it('admin không được ghi sepay_api_key vào settings/store', async () => {
    await expectFails(C('admin').firestore().doc('settings/store').set({
      store_name: 'DHHShop',
      sepay_api_key: 'secret-sepay-key',
    }));
  });
  it('admin không được ghi api_key hoặc gemini_api_key vào settings/chatbot', async () => {
    await expectFails(C('admin').firestore().doc('settings/chatbot').set({
      enabled: true,
      api_key: 'secret-api-key',
    }));
    await expectFails(C('admin').firestore().doc('settings/chatbot').set({
      enabled: true,
      gemini_api_key: 'secret-gemini-key',
    }));
  });
});

// ─── secrets/integrations ─────────────────────────────────────

describe('secrets/integrations', () => {
  it('admin đọc và ghi được secrets/integrations', async () => {
    await expectSucceeds(C('admin').firestore().doc('secrets/integrations').set({
      sepay_api_key: 'sepay-secret-123',
      gemini_api_key: 'gemini-secret-456',
    }));
    await expectSucceeds(C('admin').firestore().doc('secrets/integrations').get());
  });
  it('customer không đọc hoặc ghi được secrets/integrations', async () => {
    await C('admin').firestore().doc('secrets/integrations').set({ sepay_api_key: 'secret' });
    await expectFails(C('customer').firestore().doc('secrets/integrations').get());
    await expectFails(C('customer').firestore().doc('secrets/integrations').set({ sepay_api_key: 'hack' }));
  });
  it('seller không đọc hoặc ghi được secrets/integrations', async () => {
    await C('admin').firestore().doc('secrets/integrations').set({ sepay_api_key: 'secret' });
    await expectFails(C('seller').firestore().doc('secrets/integrations').get());
    await expectFails(C('seller').firestore().doc('secrets/integrations').set({ sepay_api_key: 'hack' }));
  });
  it('guest (anon) không đọc hoặc ghi được secrets/integrations', async () => {
    await C('admin').firestore().doc('secrets/integrations').set({ sepay_api_key: 'secret' });
    await expectFails(C('anon').firestore().doc('secrets/integrations').get());
    await expectFails(C('anon').firestore().doc('secrets/integrations').set({ sepay_api_key: 'hack' }));
  });
});

// ─── chat_conversations ───────────────────────────────────────

describe('chat_conversations', () => {
  it('customer tạo hội thoại chính mình', async () => {
    await expectSucceeds(C('customer').firestore().doc('chat_conversations/conv1').set({
      user_id: CUSTOMER.uid,
      status: 'active',
    }));
  });
  it('customer không tạo hội thoại người khác', async () => {
    await expectFails(C('customer').firestore().doc('chat_conversations/conv2').set({
      user_id: SELLER.uid,
      status: 'active',
    }));
  });
});

// ─── chat_usage/{dateId} ──────────────────────────────────────

describe('chat_usage/{dateId}', () => {
  const DATE_ID = '2026-12-08';

  it('guest, customer và seller không đọc được chat_usage', async () => {
    const { serverTimestamp } = await import('firebase/firestore');
    await C('customer').firestore().doc(`chat_usage/${DATE_ID}`).set({
      date: DATE_ID,
      prompt_tokens: 100,
      candidates_tokens: 50,
      total_tokens: 150,
      request_count: 1,
      updated_at: serverTimestamp(),
    });
    await expectFails(C('anon').firestore().doc(`chat_usage/${DATE_ID}`).get());
    await expectFails(C('customer').firestore().doc(`chat_usage/${DATE_ID}`).get());
    await expectFails(C('seller').firestore().doc(`chat_usage/${DATE_ID}`).get());
  });

  it('admin đọc được chat_usage', async () => {
    const { serverTimestamp } = await import('firebase/firestore');
    await C('customer').firestore().doc(`chat_usage/${DATE_ID}`).set({
      date: DATE_ID,
      prompt_tokens: 100,
      candidates_tokens: 50,
      total_tokens: 150,
      request_count: 1,
      updated_at: serverTimestamp(),
    });
    await expectSucceeds(C('admin').firestore().doc(`chat_usage/${DATE_ID}`).get());
  });

  it('guest không tạo được, user đã đăng nhập tạo và cộng dồn hợp lệ được', async () => {
    const { serverTimestamp } = await import('firebase/firestore');
    await expectFails(C('anon').firestore().doc(`chat_usage/${DATE_ID}`).set({
      date: DATE_ID,
      prompt_tokens: 100,
      candidates_tokens: 50,
      total_tokens: 150,
      request_count: 1,
      updated_at: serverTimestamp(),
    }));

    const docRef = C('customer').firestore().doc(`chat_usage/${DATE_ID}`);
    await expectSucceeds(docRef.set({
      date: DATE_ID,
      prompt_tokens: 100,
      candidates_tokens: 50,
      total_tokens: 150,
      request_count: 1,
      updated_at: serverTimestamp(),
    }));

    await expectSucceeds(docRef.update({
      prompt_tokens: 220,
      candidates_tokens: 110,
      total_tokens: 330,
      request_count: 2,
      updated_at: serverTimestamp(),
    }));
  });

  it('user không được giảm token/số lượt hoặc tăng request_count quá +1', async () => {
    const { serverTimestamp } = await import('firebase/firestore');
    const docRef = C('customer').firestore().doc(`chat_usage/${DATE_ID}`);
    await docRef.set({
      date: DATE_ID,
      prompt_tokens: 100,
      candidates_tokens: 50,
      total_tokens: 150,
      request_count: 2,
      updated_at: serverTimestamp(),
    });

    // Giảm prompt_tokens
    await expectFails(docRef.update({
      prompt_tokens: 90,
      candidates_tokens: 60,
      total_tokens: 150,
      request_count: 3,
      updated_at: serverTimestamp(),
    }));

    // Giảm request_count
    await expectFails(docRef.update({
      prompt_tokens: 120,
      candidates_tokens: 60,
      total_tokens: 180,
      request_count: 1,
      updated_at: serverTimestamp(),
    }));

    // Tăng request_count quá +1
    await expectFails(docRef.update({
      prompt_tokens: 120,
      candidates_tokens: 60,
      total_tokens: 180,
      request_count: 4,
      updated_at: serverTimestamp(),
    }));
  });

  it('chặn dateId sai định dạng, field lạ và chặn xoá kể cả admin', async () => {
    const { serverTimestamp } = await import('firebase/firestore');
    await expectFails(C('customer').firestore().doc('chat_usage/2026-12').set({
      date: '2026-12',
      prompt_tokens: 10,
      candidates_tokens: 5,
      total_tokens: 15,
      request_count: 1,
      updated_at: serverTimestamp(),
    }));

    await expectFails(C('customer').firestore().doc(`chat_usage/${DATE_ID}`).set({
      date: DATE_ID,
      prompt_tokens: 10,
      candidates_tokens: 5,
      total_tokens: 15,
      request_count: 1,
      updated_at: serverTimestamp(),
      extra_field: 'hack',
    }));

    await C('customer').firestore().doc(`chat_usage/${DATE_ID}`).set({
      date: DATE_ID,
      prompt_tokens: 10,
      candidates_tokens: 5,
      total_tokens: 15,
      request_count: 1,
      updated_at: serverTimestamp(),
    });
    await expectFails(C('admin').firestore().doc(`chat_usage/${DATE_ID}`).delete());
  });
});
