// scripts/seed_settings.mjs
// Khởi tạo 3 document cấu hình bổ sung trong collection `settings`:
//   - settings/chatbot     (Cấu hình Trợ lý AI Gemini & RAG)
//   - settings/vouchers    (Danh sách Mã giảm giá & Flash Sale)
//   - settings/operations  (Tham số Vận hành Kho, Thanh toán & Hoá đơn VAT)

import fs from 'node:fs';
import { initializeApp, cert, applicationDefault } from 'firebase-admin/app';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';

const serviceAccountPath =
  process.env.GOOGLE_APPLICATION_CREDENTIALS ||
  'C:/code/đồ án/hddshop-bea07-firebase-adminsdk-fbsvc-8e1d7bedfb.json';

const credential = fs.existsSync(serviceAccountPath)
  ? cert(JSON.parse(fs.readFileSync(serviceAccountPath, 'utf8')))
  : applicationDefault();

const app = initializeApp({
  credential,
  projectId: 'hddshop-bea07',
});

const db = getFirestore(app);

async function main() {
  const batch = db.batch();

  // 1. settings/chatbot
  const chatbotRef = db.collection('settings').doc('chatbot');
  batch.set(
    chatbotRef,
    {
      enabled: true,
      model: 'gemini-2.0-flash',
      temperature: 0.3,
      rag_top_k: 5,
      welcome_message:
        'Xin chào 👋 Mình là trợ lý mua sắm DHHShop. Bạn cần tư vấn sản phẩm, so sánh cấu hình hay hỏi chính sách bảo hành, giao hàng?',
      suggestions: [
        'Tư vấn laptop gaming dưới 25 triệu',
        'Chính sách bảo hành & đổi trả 7 ngày',
        'Hướng dẫn thanh toán VietQR / COD',
        'Kiểm tra tình trạng đơn hàng',
      ],
      system_prompt:
        'Bạn là nhân viên tư vấn bán hàng đồ điện tử của DHHShop. Trả lời lịch sự, ngắn gọn bằng tiếng Việt. Chỉ tư vấn dựa trên danh sách sản phẩm, giá bán và tồn kho thực tế trong ngữ cảnh được cung cấp; tuyệt đối không tự bịa giá, thông số kỹ thuật hoặc tình trạng còn hàng.',
      updated_at: FieldValue.serverTimestamp(),
    },
    { merge: true },
  );

  // 2. settings/vouchers
  const vouchersRef = db.collection('settings').doc('vouchers');
  batch.set(
    vouchersRef,
    {
      enabled: true,
      default_voucher_code: 'DHHFLASH2026',
      items: [
        {
          code: 'DHHFLASH2026',
          title: 'Giảm 100.000₫',
          subtitle: 'Áp dụng cho mọi đơn hàng linh kiện & thiết bị',
          badge: 'Flash Sale',
          discount_amount: 100000,
          min_order_amount: 0,
          is_active: true,
        },
        {
          code: 'DHHTECH250K',
          title: 'Giảm 250.000₫',
          subtitle: 'Đơn hàng tối thiểu từ 10.000.000₫',
          badge: 'Đơn từ 10Tr',
          discount_amount: 250000,
          min_order_amount: 10000000,
          is_active: true,
        },
        {
          code: 'DHHPRO500K',
          title: 'Giảm 500.000₫',
          subtitle: 'Đơn hàng tối thiểu từ 25.000.000₫',
          badge: 'Đơn từ 25Tr',
          discount_amount: 500000,
          min_order_amount: 25000000,
          is_active: true,
        },
        {
          code: 'DHHVIP1TR',
          title: 'Giảm 1.000.000₫',
          subtitle: 'Đơn hàng tối thiểu từ 50.000.000₫',
          badge: 'Siêu ưu đãi',
          discount_amount: 1000000,
          min_order_amount: 50000000,
          is_active: true,
        },
      ],
      updated_at: FieldValue.serverTimestamp(),
    },
    { merge: true },
  );

  // 3. settings/operations
  const operationsRef = db.collection('settings').doc('operations');
  batch.set(
    operationsRef,
    {
      low_stock_threshold: 5,
      allow_cod: true,
      allow_bank_transfer: true,
      enable_vat_invoice: true,
      vat_rate_percent: 10,
      auto_cancel_unpaid_hours: 24,
      max_cart_quantity_per_item: 10,
      updated_at: FieldValue.serverTimestamp(),
    },
    { merge: true },
  );

  await batch.commit();

  const snap = await db.collection('settings').get();
  console.log(
    'settings documents in Firestore:',
    snap.docs.map((d) => d.id),
  );
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});

