// scripts/seed.mjs
// Khởi tạo dữ liệu mẫu cho DHHShop qua Firebase Admin SDK.
//
// CÁCH CHẠY:
//   npm run seed                                  # lên emulator (không cần credentials)
//   npm run seed -- --project hddshop-bea07       # lên project thật
//   npm run seed -- --reset                       # xoá sạch collection trước khi seed
//   npm run seed -- --project hddshop-bea07 --reset
//
// `createUser` của Admin SDK bypass Security Rules, nên tài khoản demo
// được tạo ở đây thay vì đi luồng đăng ký UI.
//
// Thứ tự seed có chủ đích: danh mục → sản phẩm → spec → tồn kho → cài đặt.
// Admin SDK bypass Rules nên thứ tự thực ra không bắt buộc, nhưng giữ
// thứ tự này để khi chuyển sang client SDK (phải tuân Rules) vẫn đúng.
//
// Idempotent: chạy lại nhiều lần không sinh doc trùng (docID cố định).

import { initializeApp, applicationDefault } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';

import {
  CATEGORIES,
  PRODUCTS,
  INVENTORY,
  STORE_SETTINGS,
  DELIVERY_ZONES,
  DEMO_USERS,
} from './seed-data.mjs';

const PROJECT_ID = process.argv.includes('--project')
  ? process.argv[process.argv.indexOf('--project') + 1]
  : null;
const RESET = process.argv.includes('--reset');

const isEmulator = !!process.env.FIRESTORE_EMULATOR_HOST;
const resolvedProjectId = PROJECT_ID
  ? PROJECT_ID
  : isEmulator
    ? process.env.GCLOUD_PROJECT || 'hddshop-bea07'
    : undefined;

const app = initializeApp(
  isEmulator
    ? resolvedProjectId
      ? { projectId: resolvedProjectId }
      : {}
    : PROJECT_ID
      ? { credential: applicationDefault(), projectId: PROJECT_ID }
      : { credential: applicationDefault() },
);
const auth = getAuth(app);
const db = getFirestore(app);

// ─── Tiện ích ────────────────────────────────────────────────────────────────

const now = () => FieldValue.serverTimestamp();

function log(message) {
  console.log(`  ${message}`);
}

function warn(message) {
  console.warn(`  ! ${message}`);
}

/// Xoá toàn bộ doc trong collection theo từng lô (Firestore giới hạn
/// 500 doc mỗi batch). Chỉ dùng với cờ `--reset`.
async function clearCollection(db, name) {
  const snapshot = await db.collection(name).get();
  let removed = 0;
  // Gom mọi batch về một mảng rồi xoá lần lượt — với số doc nhỏ của dữ
  // liệu mẫu thì không cần lô 500.
  for (const doc of snapshot.docs) {
    await doc.ref.delete();
    removed += 1;
  }
  return removed;
}

async function seedCollection(db, name, docs, toDoc) {
  const batch = db.batch();
  for (const item of docs) {
    batch.set(db.collection(name).doc(item.id), toDoc(item));
  }
  await batch.commit();
  return docs.length;
}

// ─── Các bước seed ───────────────────────────────────────────────────────────

async function seedCategories() {
  if (RESET) {
    const removed = await clearCollection(db, 'categories');
    if (removed) log(`xoá ${removed} categories cũ`);
  }
  const n = await seedCollection(db, 'categories', CATEGORIES, (c) => ({
    name: c.name,
    sort_order: c.sort_order,
  }));
  log(`categories: ${n}`);
}

async function seedProducts() {
  if (RESET) {
    const removed = await clearCollection(db, 'products');
    if (removed) log(`xoá ${removed} products cũ`);
  }
  const n = await seedCollection(db, 'products', PRODUCTS, (p) => ({
    name: p.name,
    sku: p.sku,
    price: p.price,
    category_id: p.category_id,
    is_available: p.is_available,
    description: p.description,
  }));
  log(`products: ${n}`);
}

async function seedProductSpecs() {
  if (RESET) {
    // `clearCollection` chỉ đọc collection gốc; spec là subcollection nên phải
    // duyệt từng sản phẩm rồi xoá collection con.
    for (const p of PRODUCTS) {
      const specs = await db.collection('products').doc(p.id).collection('specs').get();
      for (const s of specs.docs) await s.ref.delete();
    }
    log('xoá specs cũ');
  }

  let total = 0;
  for (const p of PRODUCTS) {
    const batch = db.batch();
    const col = db.collection('products').doc(p.id).collection('specs');
    for (const [key, value] of Object.entries(p.specs)) {
      // docID = key, giống luồng client (firestore.rules: specs/{specKey})
      batch.set(col.doc(key), { value });
    }
    await batch.commit();
    total += Object.keys(p.specs).length;
  }
  log(`specs: ${total} (qua ${PRODUCTS.length} sản phẩm)`);
}

async function seedInventory() {
  if (RESET) {
    const removed = await clearCollection(db, 'inventory');
    if (removed) log(`xoá ${removed} inventory cũ`);
  }
  const n = await seedCollection(db, 'inventory', INVENTORY, (inv) => ({
    stock_on_hand: inv.stock_on_hand,
    // `stock_available` phải bằng `stock_on_hand - stock_reserved` khi tạo —
    // kiểm bằng `availableFollowsDelta` trong firestore.rules.
    stock_available: inv.stock_on_hand - inv.stock_reserved,
    stock_reserved: inv.stock_reserved,
    updated_at: now(),
  }));
  log(`inventory: ${n}`);
}

async function seedSettings() {
  if (RESET) {
    const removed = await clearCollection(db, 'settings');
    if (removed) log(`xoá settings cũ`);
  }
  await db.doc('settings/store').set(STORE_SETTINGS);
  log('settings/store: 1');
}

async function seedDeliveryZones() {
  if (RESET) {
    const removed = await clearCollection(db, 'delivery_zones');
    if (removed) log(`xoá ${removed} delivery_zones cũ`);
  }
  const n = await seedCollection(db, 'delivery_zones', DELIVERY_ZONES, (z) => ({
    city: z.city,
    district: z.district,
    fee: z.fee,
  }));
  log(`delivery_zones: ${n}`);
}

async function seedDemoUsers() {
  if (RESET) {
    // Xoá cả Auth user và users/{uid} của bản seed trước.
    for (const u of DEMO_USERS) {
      try {
        await auth.deleteUser(u.uid);
        log(`xoá auth user ${u.uid}`);
      } catch {
        // user chưa tồn tại — bỏ qua
      }
      await db.doc(`users/${u.uid}`).delete();
    }
  }

  let created = 0;
  let existing = 0;
  for (const u of DEMO_USERS) {
    // Tạo Auth user. Bỏ qua nếu email/uid đã tồn tại để script idempotent.
    try {
      await auth.createUser({ uid: u.uid, email: u.email, password: u.password });
      created += 1;
    } catch (error) {
      const code = error?.code || '';
      if (code.endsWith('already-exists') || code.endsWith('uid-already-exists')) {
        existing += 1;
        log(`auth user ${u.email} đã tồn tại, bỏ qua`);
      } else {
        throw error;
      }
    }

    // Doc `users/{uid}` theo schema rules (`validRole`, `is_active`).
    await db.doc(`users/${u.uid}`).set({
      display_name: u.display_name,
      phone: u.phone,
      email: u.email.toLowerCase(),
      gender: u.gender,
      role: u.role,
      is_active: true,
      ...(u.role === 'admin' ? { is_super_admin: true } : {}),
      created_at: now(),
      updated_at: now(),
    });
  }
  log(`users: ${created} mới + ${existing} đã có`);
}

// ─── Main ────────────────────────────────────────────────────────────────────

const startedAt = Date.now();

try {
  console.log(`Seed dữ liệu mẫu DHHShop${PROJECT_ID ? ` → ${PROJECT_ID}` : ' → emulator'}`);
  if (RESET) console.log('(--reset: xoá dữ liệu cũ trước khi seed)');

  await seedCategories();
  await seedProducts();
  await seedProductSpecs();
  await seedInventory();
  await seedSettings();
  await seedDeliveryZones();
  await seedDemoUsers();

  const elapsed = ((Date.now() - startedAt) / 1000).toFixed(1);
  console.log(`\nXong trong ${elapsed}s.`);
  console.log('Tài khoản demo (mật khẩu Demo@123456):');
  for (const u of DEMO_USERS) {
    console.log(`  ${u.role.padEnd(9)} ${u.email}`);
  }
} catch (error) {
  console.error(`\nSeed thất bại: ${error.message}`);
  if (error.code) console.error(`  code: ${error.code}`);
  process.exitCode = 1;
} finally {
  await app.delete();
}
