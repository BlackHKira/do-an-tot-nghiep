// scripts/seed_careers.mjs
// Khởi tạo 2 bài đăng tuyển dụng mẫu vào Firestore collection 'careers' nếu đang trống.

import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';

const app = initializeApp({
  projectId: 'hddshop-bea07',
});

const db = getFirestore(app);

async function main() {
  const snap = await db.collection('careers').get();
  console.log(`Current careers count in Firestore: ${snap.size}`);

  if (snap.size === 0) {
    console.log('Seeding 2 initial jobs into careers collection...');

    const batch = db.batch();

    const job1Ref = db.collection('careers').doc('job-nv-ban-hang');
    batch.set(job1Ref, {
      title: 'Nhân viên bán hàng',
      pay: '4 – 5 triệu/tháng',
      description: 'Tư vấn khách tại quầy, gói hàng, hướng dẫn khách kiểm tra hàng khi nhận.',
      requirements: [
        'Trên 18 tuổi, có xe máy đi lại',
        'Nói chuyện rõ ràng, chịu được ca tối'
      ],
      status: 'active',
      created_at: FieldValue.serverTimestamp(),
      updated_at: FieldValue.serverTimestamp(),
    });

    const job2Ref = db.collection('careers').doc('job-nv-kho');
    batch.set(job2Ref, {
      title: 'Nhân viên kho',
      pay: '4 – 5,5 triệu/tháng',
      description: 'Kiểm kho hằng ngày, ghi biến động tồn, giữ tem bảo hành cho từng món.',
      requirements: [
        'Cẩn thận với số liệu',
        'Biết dùng máy tính cơ bản'
      ],
      status: 'active',
      created_at: FieldValue.serverTimestamp(),
      updated_at: FieldValue.serverTimestamp(),
    });

    await batch.commit();
    console.log('Seeded successfully!');
  } else {
    console.log('Careers collection already contains documents, skipping seed.');
  }
}

main().catch((err) => {
  console.error('Error seeding careers:', err.message);
});
