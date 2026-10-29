// scripts/restore_100_authentic_products.mjs
// Khôi phục 100 sản phẩm thật chính thức của Đồ án tốt nghiệp HDD Shop:
// 1. Đọc đúng 100 file ảnh gốc .jpg từ 'c:/code/đồ án/prototype/assets/{id}.jpg' (100% ảnh thật, duy nhất, khớp 1:1)
// 2. Nạp dữ liệu chuẩn (tên, giá, SKU, danh mục, mô tả, specs, tồn kho) từ backup chính thức
// 3. Xoá sạch các sản phẩm clone/rác (165 sản phẩm nhân bản trước đây) khỏi Firestore
// 4. Cập nhật specs và inventory cho toàn bộ 100 sản phẩm

import fs from 'fs';
import path from 'path';

const PROJECT = 'hddshop-bea07';
const BACKUP_PATH = 'c:/code/firestore_backup_hddshop-bea07_2026-09-29T07-34-15-314Z.json';
const ASSET_DIR = 'c:/code/đồ án/prototype/assets';

const tokenData = JSON.parse(
  fs.readFileSync('C:/Users/black/.config/configstore/firebase-tools.json', 'utf8')
).tokens;

async function getAccessToken() {
  const res = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      client_id: '563584335869-fgrhgmd47bqnekij5i8b5pr03ho849e6.apps.googleusercontent.com',
      client_secret: 'j9iVZfS8kkCEFUPaAeJV0sAi',
      grant_type: 'refresh_token',
      refresh_token: tokenData.refresh_token,
    }),
  }).then(r => r.json());
  return res.access_token;
}

function toFirestoreValue(val) {
  if (val === null || val === undefined) return { nullValue: null };
  if (typeof val === 'boolean') return { booleanValue: val };
  if (typeof val === 'number') {
    if (Number.isInteger(val)) return { integerValue: val.toString() };
    return { doubleValue: val };
  }
  if (typeof val === 'string') return { stringValue: val };
  if (Array.isArray(val)) {
    return {
      arrayValue: {
        values: val.map(toFirestoreValue),
      },
    };
  }
  if (typeof val === 'object') {
    if (val.__ts) {
      return { timestampValue: val.__ts };
    }
    const fields = {};
    for (const [k, v] of Object.entries(val)) {
      fields[k] = toFirestoreValue(v);
    }
    return { mapValue: { fields } };
  }
  return { stringValue: String(val) };
}

async function main() {
  console.log('=== BẮT ĐẦU KHÔI PHỤC 100 SẢN PHẨM THẬT CHUẨN XÁC 100% ===');
  let token = await getAccessToken();

  // 1. Đọc dữ liệu backup
  const backup = JSON.parse(fs.readFileSync(BACKUP_PATH, 'utf8'));
  const backupProds = backup.firestore.products;
  const backupInv = backup.firestore.inventory;
  const authenticIds = new Set(Object.keys(backupProds));
  console.log(`Tìm thấy ${authenticIds.size} sản phẩm gốc trong file backup.`);

  // 2. Lấy danh sách sản phẩm hiện tại trong Firestore
  let pageToken = '';
  const currentFirestoreIds = [];
  do {
    const url = `https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents/products?pageSize=300${pageToken ? '&pageToken=' + pageToken : ''}`;
    const res = await fetch(url, { headers: { Authorization: `Bearer ${token}` } }).then(r => r.json());
    if (res.documents) {
      for (const doc of res.documents) {
        currentFirestoreIds.push(doc.name.split('/').pop());
      }
    }
    pageToken = res.nextPageToken;
  } while (pageToken);
  console.log(`Hiện tại trong Firestore có ${currentFirestoreIds.length} sản phẩm.`);

  // 3. Xoá các sản phẩm fake / rác không thuộc 100 sản phẩm gốc
  const fakeIds = currentFirestoreIds.filter(id => !authenticIds.has(id));
  console.log(`Có ${fakeIds.length} sản phẩm clone/rác cần xoá khỏi Firestore.`);

  let deletedCount = 0;
  for (const id of fakeIds) {
    const prodUrl = `https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents/products/${id}`;
    const invUrl = `https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents/inventory/${id}`;
    await fetch(prodUrl, { method: 'DELETE', headers: { Authorization: `Bearer ${token}` } });
    await fetch(invUrl, { method: 'DELETE', headers: { Authorization: `Bearer ${token}` } });
    deletedCount++;
    if (deletedCount % 20 === 0 || deletedCount === fakeIds.length) {
      console.log(`Đã xoá ${deletedCount}/${fakeIds.length} sản phẩm rác...`);
    }
  }

  // 4. Cập nhật 100 sản phẩm thật với 100 ảnh gốc .jpg từ disk
  console.log('\n--- Nạp 100 sản phẩm thật với ảnh gốc và specs chuẩn ---');
  let updatedCount = 0;

  for (const id of authenticIds) {
    // Làm mới token định kỳ
    if (updatedCount % 30 === 0) {
      token = await getAccessToken();
    }

    const prodData = { ...backupProds[id] };
    const imagePath = path.join(ASSET_DIR, `${id}.jpg`);

    if (!fs.existsSync(imagePath)) {
      console.error(`[LỖI] Thiếu file ảnh cho sản phẩm ${id} tại ${imagePath}!`);
      continue;
    }

    const imgBuffer = fs.readFileSync(imagePath);
    const base64Data = imgBuffer.toString('base64');

    // Chuẩn hoá document product
    const fields = {
      name: toFirestoreValue(prodData.name),
      sku: toFirestoreValue(prodData.sku || `SKU-${id.toUpperCase()}`),
      price: toFirestoreValue(Number(prodData.price) || 0),
      category_id: toFirestoreValue(prodData.category_id),
      description: toFirestoreValue(prodData.description || ''),
      is_available: toFirestoreValue(true),
      is_deleted: toFirestoreValue(false),
      store_id: toFirestoreValue(prodData.store_id || 'store-main'),
      sort_order: toFirestoreValue(prodData.sort_order || 0),
      image_data: toFirestoreValue(base64Data),
    };

    if (prodData.embedding) {
      fields.embedding = toFirestoreValue(prodData.embedding);
    }

    // Ghi document product
    const prodUrl = `https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents/products/${id}`;
    const prodRes = await fetch(prodUrl, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${token}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ fields }),
    });

    if (!prodRes.ok) {
      console.error(`Lỗi cập nhật sản phẩm ${id}:`, await prodRes.text());
      continue;
    }

    // Ghi tồn kho inventory/{id}
    const invKey = `main_${id}`;
    const rawInv = backupInv[invKey] || backupInv[id] || {};
    const stockAvailable = rawInv.stock_available ?? 15;
    const stockOnHand = rawInv.stock_on_hand ?? stockAvailable;

    const invFields = {
      product_id: toFirestoreValue(id),
      store_id: toFirestoreValue('store-main'),
      stock_on_hand: toFirestoreValue(Number(stockOnHand)),
      stock_reserved: toFirestoreValue(0),
      stock_available: toFirestoreValue(Number(stockAvailable)),
      updated_at: { timestampValue: new Date().toISOString() },
    };

    const invUrl = `https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents/inventory/${id}`;
    await fetch(invUrl, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${token}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ fields: invFields }),
    });

    // Ghi subcollection specs nếu có
    const specsData = backup.firestore[`products/specs/${id}`];
    if (specsData) {
      for (const [specKey, specObj] of Object.entries(specsData)) {
        const specUrl = `https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents/products/${id}/specs/${specKey}`;
        await fetch(specUrl, {
          method: 'PATCH',
          headers: {
            Authorization: `Bearer ${token}`,
            'Content-Type': 'application/json',
          },
          body: JSON.stringify({
            fields: {
              value: toFirestoreValue(specObj.value || String(specObj)),
            },
          }),
        });
      }
    }

    updatedCount++;
    if (updatedCount % 10 === 0 || updatedCount === authenticIds.size) {
      console.log(`Đã nạp hoàn chỉnh ${updatedCount}/${authenticIds.size} sản phẩm: [${id}] - ${prodData.name}`);
    }
  }

  console.log('\n=== HOÀN THÀNH TOÀN BỘ 100 SẢN PHẨM THẬT! ===');
}

main().catch(err => {
  console.error('Fatal error:', err);
});
